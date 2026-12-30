import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import 'package:monivo/features/loans/data/services/loan_set_aside_keeper.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/domain/services/loan_budgets.dart';
import 'package:monivo/features/loans/domain/services/loan_form_values.dart';
import 'package:monivo/features/loans/domain/usecases/manage_loan_usecase.dart';

import '../loans_harness.dart';

/// Which budget keeps borrowed money aside, as days pass, budgets change
/// and new ones begin.
void main() {
  late LoansHarness h;
  setUp(() async => h = await LoansHarness.open());
  tearDown(() => h.close());

  Future<String?> holder([String id = 'l1']) async =>
      (await h.loans.getLoan(id))!.loan.setAsideBudgetId;

  Future<void> dates(String budget, DateTime start, DateTime end) =>
      (h.db.update(h.db.budgets)..where((b) => b.id.equals(budget))).write(
        BudgetsCompanion(startDate: Value(start), endDate: Value(end)),
      );

  Future<LoanBudgets> budgets() async => LoanBudgets(
    today: h.now,
    loans: await h.getLoans(),
    budgets: await h.budgets.getAllBudgets(),
    running: const {},
    activeId: 'aug',
  );

  Future<void> borrowUnkept(String id, {bool off = false}) => h.ok(
    h.manage.create(
      LoanDraft(
        id: id,
        direction: LoanDirection.borrowed,
        amount: 1500,
        currency: 'INR',
        date: h.now,
        budgetId: 'aug',
        personName: 'Meera',
        dueDate: DateTime(2026, 9, 20),
        wantsSetAside: !off,
      ),
    ),
  );

  group('a period planned ahead', () {
    setUp(() => h.borrow(500, due: DateTime(2026, 8, 20), setAside: 'aug'));

    test('leaves it with the running budget, then takes over', () async {
      expect(await h.carry.settle(), isFalse);
      expect(await holder(), 'aug');

      h.now = DateTime(2026, 9, 2, 9);
      // The figure is right even before the change is saved.
      expect((await h.figures('sep')).loansSetAside, 500);
      expect(await h.carry.settle(), isTrue);
      expect(await holder(), 'sep');
      expect((await h.figures('sep')).loansSetAside, 500);
      expect(await h.carry.settle(), isFalse);
    });

    test('nothing follows yet: the ended budget stays named', () async {
      await (h.db.delete(h.db.budgets)..where((b) => b.id.equals('sep'))).go();
      h.now = DateTime(2026, 9, 2, 9);
      expect(await h.carry.settle(), isFalse);
      expect(await holder(), 'aug');
      // Editing something else keeps the link for the budget to come.
      final v = LoanFormValues.of((await h.getLoans()).single, await budgets());
      expect(v.asideBudget(await budgets()), isNull);
      expect(v.asideId(await budgets()), 'aug');
      await h.ok(h.manage.update(v.draft(await budgets())));
      expect(await holder(), 'aug');
    });

    test('the keeper hands it on once a budget changes, and stops', () async {
      h.now = DateTime(2026, 9, 2, 9);
      var told = 0;
      final loans = RefreshBuses.loans.changes.listen((_) => told++);
      final keeper = LoanSetAsideKeeper(carry: h.carry)..start();
      RefreshBuses.budgets.notifyChanged();
      await pumpEventQueue(times: 200);
      expect(await holder(), 'sep');
      expect(told, 1);
      await keeper.dispose();
      await loans.cancel();
    });
  });

  group('a new budget', () {
    test('beside the one the money went into takes nothing', () async {
      await h.borrow(15000, due: DateTime(2026, 8, 20));
      await h.addBudget(
        'trip',
        name: 'Weekend trip',
        amount: 5000,
        start: DateTime(2026, 8, 18),
        end: DateTime(2026, 8, 22),
      );
      final trip = (await h.budgets.getBudgetById('trip'))!;
      expect((await h.carry(trip, after: null)).isEmpty, isTrue);
      expect((await h.figures('trip')).loansSetAside, 0);
    });

    test('never takes one that was turned off', () async {
      await borrowUnkept('off', off: true);
      await borrowUnkept('on');
      final aug = (await h.budgets.getBudgetById('aug'))!;
      final sep = (await h.budgets.getBudgetById('sep'))!;
      final carried = await h.carry(sep, after: aug);
      expect([for (final l in carried.setAside) l.id], ['on']);
      expect(await holder('off'), isNull);
      expect(await holder('on'), 'sep');
      expect(await h.carry.settle(), isFalse);
    });

    test(
      'of another line leaves it for the one that follows its own',
      () async {
        await h.addBudget('house', name: 'Household');
        await h.addBudget(
          'house2',
          name: 'Household 2',
          start: DateTime(2026, 9, 1),
          end: DateTime(2026, 9, 30),
        );
        await borrowUnkept('l1');
        final carried = await h.carry(
          (await h.budgets.getBudgetById('house2'))!,
          after: await h.budgets.getBudgetById('house'),
        );
        // September follows August, which the money went into.
        expect(carried.isEmpty, isTrue);
      },
    );
  });

  group('a budget cut short', () {
    setUp(() async {
      await h.borrow(500, due: DateTime(2026, 8, 28), setAside: 'aug');
      await dates('aug', DateTime(2026, 8, 1), DateTime(2026, 8, 25));
    });

    test('no longer blocks editing the loan', () async {
      final v = LoanFormValues.of(
        (await h.getLoans()).single,
        await budgets(),
      ).change(await budgets(), note: 'for the deposit');
      final saved = await h.ok(h.manage.update(v.draft(await budgets())));
      expect(saved.loan.note, 'for the deposit');
      expect(saved.loan.setAsideBudgetId, isNull);
      expect(saved.loan.wantsSetAside, isTrue);
    });

    test('lets go of it, and takes it back when it covers it again', () async {
      expect(await h.carry.settle(), isTrue);
      expect(await holder(), isNull);
      await dates('aug', DateTime(2026, 8, 1), DateTime(2026, 8, 31));
      expect(await h.carry.settle(), isTrue);
      expect(await holder(), 'aug');
    });
  });

  group('a new due date', () {
    test('sets it aside as soon as a budget covers it', () async {
      await h.borrow(500, due: DateTime(2026, 11, 5));
      await h.ok(h.manage.changeDueDate('l1', DateTime(2026, 8, 25)));
      expect(await holder(), 'aug');
    });

    test('keeps it off once turned off', () async {
      await borrowUnkept('l1', off: true);
      await h.ok(h.manage.changeDueDate('l1', DateTime(2026, 8, 25)));
      expect(await holder(), isNull);
    });
  });

  group('lending after spending today', () {
    test('lowers today, never says over today', () async {
      await h.addExpense('e3', 400, h.now);
      final before = await h.figures();
      expect(before.overToday, 0);
      expect(before.todayDiscretionary, 700);

      await h.lend(10000);
      final after = await h.figures();
      expect(after.dailySafeToSpend, lessThan(700));
      expect(after.overToday, 0);
      expect(after.remainingToday, 0);
      expect(after.status, isNot(SafeToSpendStatus.overDailyAllowance));
      final today = (await h.dayTargets('aug'))[DateTime(2026, 8, 10)]!;
      expect(today.target, after.dailySafeToSpend);
      expect(today.result, 0);
    });

    test('spending past the amount before it still does', () async {
      await h.addExpense('e3', 1000, h.now);
      final before = await h.figures();
      expect(before.overToday, greaterThan(0));
      await h.lend(1000);
      final after = await h.figures();
      expect(after.status, SafeToSpendStatus.overDailyAllowance);
      expect(after.overToday, closeTo(before.overToday, 1e-9));
      final today = (await h.dayTargets('aug'))[DateTime(2026, 8, 10)]!;
      expect(today.result, closeTo(-after.overToday, 1e-9));
    });
  });
}
