import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/domain/entities/loan_entry.dart';
import 'package:monivo/features/loans/domain/entities/loan_failure.dart';
import 'package:monivo/features/loans/domain/services/loan_ledger.dart';

import '../loans_harness.dart';

void main() {
  late LoansHarness h;
  setUp(() async => h = await LoansHarness.open());
  tearDown(() => h.close());

  final due20 = DateTime(2026, 8, 20);

  group('what a movement does to its budget', () {
    Future<void> expectFigures(double free, double daily) async {
      final f = await h.figures();
      expect(f.freeToSpend, free);
      expect((f.dailySafeToSpend * 100).floor() / 100, daily);
      expect(f.periodSpent, 5700, reason: 'never spending');
      // The stored remaining amount follows in the same transaction.
      expect(await h.remaining(), f.availableBalance);
    }

    test('the worked example, end to end', () async {
      await expectFigures(18800, 868.18);
      await h.lend(10000);
      await expectFigures(8800, 413.63);
      await h.pay(3000);
      await expectFigures(11800, 550);
    });

    test('borrowing, set aside or not', () async {
      await h.borrow(15000, id: 'free', due: DateTime(2026, 10, 1));
      await expectFigures(33800, 1550);
      await h.ok(h.manage.delete('free'));
      await h.borrow(15000, due: due20, setAside: 'aug');
      await expectFigures(18800, 868.18);
      await h.pay(5000);
      await expectFigures(18800, 868.18);
    });

    test('a budget with loans and no expenses', () async {
      h.now = DateTime(2026, 9, 2);
      await h.ok(h.manage.create(h.draft(budgetId: 'sep')));
      expect(await h.remaining('sep'), 20000);
      expect((await h.figures('sep')).availableBalance, 20000);
    });

    test('not from a budget changes no budget', () async {
      await h.ok(h.manage.create(h.draft(budgetId: null)));
      await expectFigures(18800, 868.18);
    });

    test('letting the rest go moves no money', () async {
      await h.lend(10000);
      final l = await h.ok(h.repay.letGo(entryId: 'w', loanId: 'l1'));
      expect(l.status, LoanStatus.settled);
      expect(l.writtenOff, 10000);
      await expectFigures(8800, 413.63);
    });

    test('letting borrowed money go releases what was set aside', () async {
      await h.borrow(15000, due: due20, setAside: 'aug');
      await h.ok(h.repay.letGo(entryId: 'w', loanId: 'l1'));
      await expectFigures(33800, 1550);
    });

    test('repaid into another budget: each keeps its own movement', () async {
      await h.lend(10000);
      h.now = DateTime(2026, 9, 2);
      await h.pay(10000, budgetId: 'sep');
      expect(await h.remaining(), 30000 - 5700 - 10000);
      expect(await h.remaining('sep'), 40000);
    });

    test(
      'cancelling takes every movement out, restoring puts it back',
      () async {
        await h.lend(10000);
        await h.pay(3000);
        final cancelled = await h.ok(h.manage.cancel('l1'));
        expect(cancelled.status, LoanStatus.cancelled);
        expect(cancelled.entries, hasLength(2));
        await expectFigures(18800, 868.18);
        await h.ok(h.manage.restore('l1'));
        await expectFigures(11800, 550);
      },
    );
  });

  test('a loan today never changes how an earlier day went', () async {
    final before = await h.dayTargets('aug');
    await h.lend(10000);
    final after = await h.dayTargets('aug');
    for (var d = 1; d < 10; d++) {
      final day = DateTime(2026, 8, d);
      expect(after[day], before[day], reason: '$d August');
    }
    expect(
      after[DateTime(2026, 8, 10)]!.target,
      (await h.figures()).dailySafeToSpend,
    );
  });

  group('status', () {
    test('active, overdue after the due day, settled when repaid', () async {
      final l = await h.lend(500, due: due20);
      expect(l.status, LoanStatus.active);
      expect(l.daysUntilDue, 10);
      h.now = DateTime(2026, 8, 20, 23, 59);
      expect((await h.getLoans()).single.status, LoanStatus.active);
      h.now = DateTime(2026, 8, 21);
      expect((await h.getLoans()).single.status, LoanStatus.overdue);
      expect((await h.pay(500)).status, LoanStatus.settled);
    });

    test('0.1 + 0.2 repaid settles 0.3', () async {
      await h.lend(0.3);
      await h.pay(0.1);
      final l = await h.pay(0.2, entry: 'r2');
      expect(l.outstanding, 0);
      expect(l.status, LoanStatus.settled);
    });

    for (final (currency, amount, part, left) in [
      ('JPY', 1000.0, 1.0, 999.0),
      ('INR', 100.0, 33.33, 66.67),
      ('OMR', 1.0, 0.333, 0.667),
    ]) {
      test('$currency keeps its own decimals', () async {
        await h.ok(
          h.manage.create(
            h.draft(currency: currency, amount: amount, budgetId: null),
          ),
        );
        expect((await h.pay(part, budgetId: null)).outstanding, left);
      });
    }
  });

  group('repayments', () {
    test(
      'more than is owed is refused, naming it, and writes nothing',
      () async {
        await h.lend(1000);
        final f = await h.refused(
          h.repay.record(
            entryId: 'r',
            loanId: 'l1',
            amount: 1000.01,
            date: h.now,
            budgetId: 'aug',
          ),
        );
        expect(f.type, LoanErrorType.tooMuch);
        expect(f.message, contains('1,000'));
        expect((await h.getLoans()).single.repaid, 0);
      },
    );

    test('two at once can not both pass the check', () async {
      await h.lend(1000);
      final results = await Future.wait([
        for (final id in ['a', 'b'])
          h.repay.record(
            entryId: id,
            loanId: 'l1',
            amount: 700,
            date: h.now,
            budgetId: 'aug',
          ),
      ]);
      expect(results.whereType<LoanSuccess<LoanLedger>>(), hasLength(1));
      expect((await h.getLoans()).single.outstanding, 300);
    });

    test('a double tap records once', () async {
      await h.lend(1000);
      await h.pay(400);
      expect((await h.pay(400)).repaid, 400);
      await h.lend(1000);
      expect(await h.getLoans(), hasLength(1));
      expect(await h.remaining(), 30000 - 5700 - 600);
    });

    test('with the rest let go, both rows go back out together', () async {
      await h.lend(1000);
      final l = await h.pay(400, letRestGo: true);
      expect((l.repaid, l.writtenOff), (400, 600));
      expect(l.status, LoanStatus.settled);
      final removed = l.repayments;
      final back = await h.ok(h.repay.remove([for (final e in removed) e.id]));
      expect(back.outstanding, 1000);
      expect(await h.remaining(), 30000 - 5700 - 1000);
      final again = await h.ok(h.repay.putBack(removed));
      expect((again.repaid, again.writtenOff), (400, 600));
      expect(await h.remaining(), 30000 - 5700 - 600);
    });

    test('edited up to what is owed plus its own amount', () async {
      await h.lend(1000);
      await h.pay(400);
      await h.pay(100, entry: 'r2');
      Future<LoanResult<LoanLedger>> to(double amount) => h.repay.update(
        entryId: 'r1',
        amount: amount,
        date: h.now,
        budgetId: 'aug',
      );
      expect((await h.refused(to(900.01))).type, LoanErrorType.tooMuch);
      expect((await h.ok(to(900))).outstanding, 0);
      expect(await h.remaining(), 30000 - 5700);
    });

    test('dates: not before the loan, not after today', () async {
      await h.lend(1000);
      for (final date in [DateTime(2026, 8, 9), DateTime(2026, 8, 11)]) {
        final f = await h.refused(
          h.repay.record(entryId: 'r', loanId: 'l1', amount: 1, date: date),
        );
        expect(f.type, LoanErrorType.invalidInput);
      }
    });

    test(
      'a budget outside its dates or in another currency is refused',
      () async {
        await h.lend(1000);
        for (final budget in ['sep', 'usd', 'gone']) {
          final f = await h.refused(
            h.repay.record(
              entryId: 'r',
              loanId: 'l1',
              amount: 1,
              date: h.now,
              budgetId: budget,
            ),
          );
          expect(f.type, LoanErrorType.budgetRefused, reason: budget);
        }
        expect((await h.getLoans()).single.repaid, 0);
      },
    );

    test('the original amount can not be removed as a repayment', () async {
      final l = await h.lend(1000);
      final f = await h.refused(h.repay.remove([l.principal.id]));
      expect(f.type, LoanErrorType.notFound);
    });

    test('a cancelled or settled loan takes none', () async {
      await h.lend(1000);
      await h.ok(h.manage.cancel('l1'));
      Future<LoanResult<LoanLedger>> pay() =>
          h.repay.record(entryId: 'r9', loanId: 'l1', amount: 1, date: h.now);
      expect((await h.refused(pay())).type, LoanErrorType.invalidInput);
      await h.ok(h.manage.restore('l1'));
      await h.pay(1000);
      expect((await h.refused(pay())).type, LoanErrorType.tooMuch);
    });
  });

  group('editing', () {
    test('the amount can not go below what was repaid and let go', () async {
      await h.lend(1000);
      await h.pay(400);
      final f = await h.refused(
        h.manage.update(h.draft(amount: 399.99, budgetId: 'aug')),
      );
      expect(f.type, LoanErrorType.tooMuch);
      final l = await h.ok(h.manage.update(h.draft(amount: 400)));
      expect(l.status, LoanStatus.settled);
      expect(await h.remaining(), 30000 - 5700);
    });

    test(
      'direction and currency are fixed once something was repaid',
      () async {
        await h.lend(1000);
        final turned = await h.ok(
          h.manage.update(
            h.draft(amount: 1000, direction: LoanDirection.borrowed),
          ),
        );
        expect(turned.loan.isLent, isFalse);
        expect(await h.remaining(), 30000 - 5700 + 1000);
        await h.pay(400);
        for (final d in [
          h.draft(amount: 1000),
          h.draft(
            amount: 1000,
            direction: LoanDirection.borrowed,
            currency: 'USD',
            budgetId: 'usd',
          ),
        ]) {
          final f = await h.refused(h.manage.update(d));
          expect(f.type, LoanErrorType.hasRepayments);
        }
      },
    );

    test(
      'moving it to no budget gives the money back to the old one',
      () async {
        await h.lend(1000);
        await h.ok(h.manage.update(h.draft(amount: 1000, budgetId: null)));
        expect(await h.remaining(), 30000 - 5700);
      },
    );

    test(
      'due before the loan, and a loan in the future, are refused',
      () async {
        for (final d in [
          h.draft(due: DateTime(2026, 8, 9)),
          h.draft(date: DateTime(2026, 8, 11)),
          h.draft(amount: 0),
          h.draft(amount: 0.001),
          h.draft(amount: 1e12),
          h.draft(person: '   '),
          h.draft(person: 'x' * 101),
        ]) {
          final f = await h.refused(h.manage.create(d));
          expect(f.type, LoanErrorType.invalidInput);
        }
        expect(await h.getLoans(), isEmpty);
        expect(await h.getLoans.people(), isEmpty);
      },
    );

    test('more time moves what is set aside, or lets it go', () async {
      await h.borrow(1000, due: due20, setAside: 'aug');
      final sep = await h.ok(
        h.manage.changeDueDate('l1', DateTime(2026, 9, 5)),
      );
      expect(sep.loan.setAsideBudgetId, 'sep');
      expect((await h.figures()).loansSetAside, 0);
      expect((await h.figures('sep')).loansSetAside, 1000);
      final oct = await h.ok(
        h.manage.changeDueDate('l1', DateTime(2026, 10, 5)),
      );
      expect(oct.loan.setAsideBudgetId, isNull);
    });

    test('lent money is never set aside', () async {
      final f = await h.refused(
        h.manage.create(h.draft(due: due20, setAside: 'aug')),
      );
      expect(f.type, LoanErrorType.budgetRefused);
    });
  });

  group('people', () {
    test('the same name is the same person, whatever its case', () async {
      await h.lend(100);
      await h.ok(
        h.manage.create(h.draft(id: 'l2', person: ' rahul ', contact: '98')),
      );
      final people = await h.getLoans.people();
      expect(people.single.name, 'Rahul');
      expect(people.single.contact, '98');
    });

    test('renaming an only loan renames the person', () async {
      final l = await h.lend(100);
      await h.ok(h.manage.update(h.draft(amount: 100, person: 'Rahul K')));
      final people = await h.getLoans.people();
      expect(people.single.name, 'Rahul K');
      expect(people.single.id, l.loan.person.id);
    });

    test(
      'renaming one of two loans leaves the other with its person',
      () async {
        await h.lend(100);
        await h.lend(100, id: 'l2');
        await h.ok(h.manage.update(h.draft(amount: 100, person: 'Priya')));
        final names = {
          for (final l in await h.getLoans()) l.loan.id: l.loan.person.name,
        };
        expect(names, {'l1': 'Priya', 'l2': 'Rahul'});
      },
    );
  });

  group('deleting', () {
    test('without repayments: gone, and Undo puts it back', () async {
      await h.lend(1000, due: due20);
      final deleted = await h.ok(h.manage.delete('l1'));
      expect(await h.getLoans(), isEmpty);
      expect(await h.getLoans.people(), isEmpty);
      expect(await h.remaining(), 30000 - 5700);
      final back = await h.ok(h.manage.undoDelete(deleted));
      expect(back, deleted);
      expect(await h.remaining(), 30000 - 5700 - 1000);
    });

    test('with repayments: refused, history kept', () async {
      await h.lend(1000);
      await h.pay(1);
      final f = await h.refused(h.manage.delete('l1'));
      expect(f.type, LoanErrorType.hasRepayments);
      expect((await h.getLoans()).single.entries, hasLength(2));
    });
  });

  group('budgets', () {
    test('a deleted budget leaves the loan, not from a budget', () async {
      await h.borrow(1000, due: due20, setAside: 'aug');
      await h.pay(200);
      final held = await h.getLoans.inBudget('aug');
      expect((held.movements, held.setAside), (2, 1));
      await h.budgets.deleteBudget('aug');
      final l = (await h.getLoans()).single;
      expect(l.outstanding, 800);
      expect(l.budgetIds, isEmpty);
    });

    test('Undo of a delete survives its budget going', () async {
      await h.lend(1000);
      final deleted = await h.ok(h.manage.delete('l1'));
      await h.budgets.deleteBudget('aug');
      final back = await h.ok(h.manage.undoDelete(deleted));
      expect(back.budgetIds, isEmpty);
    });

    test('a new period takes over and gives back on Undo', () async {
      await h.lend(1000);
      await h.borrow(500, id: 'old', due: due20, setAside: 'aug');
      final aug = (await h.budgets.getBudgetById('aug'))!;
      await h.budgets.updateBudget(aug.copyWith(endDate: DateTime(2026, 8, 9)));
      await h.addBudget('new', name: 'New', start: DateTime(2026, 8, 10));
      final period = (await h.budgets.getBudgetById('new'))!;
      final carried = await h.carry(
        period,
        after: (await h.budgets.getBudgetById('aug'))!,
        movementsFrom: DateTime(2026, 8, 10),
      );
      expect(carried.entries, hasLength(2));
      expect(await h.remaining('new'), 30000 - 1000 + 500);
      expect((await h.figures('new')).loansSetAside, 500);

      // Added to the new period before Undo.
      await h.ok(h.manage.create(h.draft(id: 'late', budgetId: 'new')));
      await h.budgets.updateBudget(aug);
      await h.carry.undo(carried, periodId: 'new', back: aug);
      final loans = await h.getLoans();
      for (final l in loans) {
        expect(l.principal.budgetId, 'aug');
      }
      expect((await h.figures()).loansSetAside, 500);
    });

    test('a budget still running keeps what it sets aside when the next one '
        'is planned ahead', () async {
      await h.borrow(500, due: due20, setAside: 'aug');
      final carried = await h.carry(
        (await h.budgets.getBudgetById('sep'))!,
        after: (await h.budgets.getBudgetById('aug'))!,
      );
      expect(carried.isEmpty, isTrue);
      expect((await h.figures()).loansSetAside, 500);
    });

    group('the balance reads', () {
      test('as before without loans', () async {
        final e = await h.figures();
        expect(e.balanceReading, BalanceReading.under);
        expect(e.balanceAmount, e.availableBalance);
      });

      test('left, never under, once money was lent', () async {
        await h.lend(1000);
        final e = await h.figures();
        expect(e.balanceReading, BalanceReading.left);
        expect(e.balanceAmount, 30000 - 5700 - 1000);
      });

      test('short, never over, when lending took more than was left', () async {
        await h.lend(25000);
        final e = await h.figures();
        expect(e.balanceReading, BalanceReading.short);
        expect(e.balanceAmount, 700);
      });

      test('left when borrowed money covers an overspend', () async {
        await h.addExpense('big', 26000, DateTime(2026, 8, 6));
        await h.borrow(5000);
        final e = await h.figures();
        expect(e.balanceReading, BalanceReading.left);
        expect(e.balanceAmount, 3300);
      });

      test('over by the overspend alone, whatever was borrowed', () async {
        await h.addExpense('big', 26000, DateTime(2026, 8, 6));
        await h.borrow(1000);
        final e = await h.figures();
        expect(e.balanceReading, BalanceReading.over);
        expect(e.balanceAmount, 1700);
      });
    });
  });

  test('entries read oldest first, and what was left after each', () async {
    await h.lend(1000);
    await h.pay(300);
    await h.pay(200, entry: 'r2');
    final l = (await h.getLoans()).single;
    expect(l.entries.first.kind, LoanEntryKind.principal);
    expect(
      [for (final e in l.entries) l.outstandingAfter(e)],
      [1000, 700, 500],
    );
  });
}
