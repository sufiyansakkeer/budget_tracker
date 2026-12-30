import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/domain/services/loan_budgets.dart';
import 'package:monivo/features/loans/domain/services/loan_form_values.dart';
import 'package:monivo/features/loans/domain/services/loan_ledger.dart';
import 'package:monivo/features/loans/domain/services/loan_reminders.dart';
import 'package:monivo/features/loans/domain/services/loans_overview.dart';
import 'package:monivo/features/loans/domain/services/repayment_draft.dart';
import 'package:monivo/features/loans/domain/usecases/get_loan_budgets_usecase.dart';

import '../../../helpers/pay_later_fakes.dart';
import '../loans_harness.dart';

void main() {
  late LoansHarness h;
  setUp(() async {
    h = await LoansHarness.open();
    await h.budgets.setActiveBudgetId('aug');
  });
  tearDown(() => h.close());

  Future<LoanBudgets> budgets() => GetLoanBudgetsUseCase(
    loans: h.getLoans,
    budgets: ManageBudgetUseCase(
      repository: h.budgets,
      reconcileTabs: FakeReconcileTabUseCase(),
      loans: h.loans,
    ),
    safeToSpend: h.safeToSpend,
    clock: () => h.now,
  )();

  Future<LoanLedger> make(
    String id, {
    LoanDirection direction = LoanDirection.lent,
    double amount = 1000,
    String currency = 'INR',
    String person = 'Rahul',
    DateTime? date,
    DateTime? due,
    String? setAside,
    bool reminder = false,
  }) => h.ok(
    h.manage.create(
      h.draft(
        id: id,
        direction: direction,
        amount: amount,
        currency: currency,
        budgetId: currency == 'USD' ? 'usd' : 'aug',
        person: person,
        date: date ?? DateTime(2026, 8, 3),
        due: due,
        setAside: setAside,
        reminder: reminder,
      ),
    ),
  );

  Future<List<LoanLedger>> all() => h.getLoans(referenceDate: h.now);

  group('the overview', () {
    test(
      'adds each currency on its own and leaves cancelled loans out',
      () async {
        await make('a', amount: 1000, due: DateTime(2026, 8, 6));
        await make('b', amount: 500);
        await h.pay(200, loan: 'b');
        await make('c', amount: 40, currency: 'USD');
        await make('d', amount: 9000);
        await h.ok(h.manage.cancel('d'));
        await make('e', amount: 700, direction: LoanDirection.borrowed);

        expect(LoansOverview.totals(await all(), LoanDirection.lent), [
          (
            currency: 'INR',
            original: 1500.0,
            outstanding: 1300.0,
            overdue: 1000.0,
          ),
          (currency: 'USD', original: 40.0, outstanding: 40.0, overdue: 0.0),
        ]);
        expect(
          LoansOverview.totals(
            await all(),
            LoanDirection.borrowed,
          ).single.outstanding,
          700,
        );
      },
    );

    test(
      'what comes next is the soonest date still ahead, within 30 days',
      () async {
        await make('late', due: DateTime(2026, 8, 6));
        await make('far', due: DateTime(2026, 9, 10));
        expect(LoansOverview.nextDue(await all(), LoanDirection.lent), isNull);
        await make('near', due: DateTime(2026, 9, 9));
        expect(
          LoansOverview.nextDue(await all(), LoanDirection.lent),
          DateTime(2026, 9, 9),
        );
      },
    );

    test(
      'lists overdue first, no date last, then settled and cancelled',
      () async {
        await make('gone');
        await h.ok(h.manage.cancel('gone'));
        await make('done');
        await h.pay(1000, loan: 'done');
        await make('someday');
        await make('soon', due: DateTime(2026, 8, 20), person: 'Ahmed');
        await make('late', due: DateTime(2026, 8, 6));

        List<String> ids(List<LoanLedger> l) => [for (final x in l) x.loan.id];
        final loans = await all();
        expect(ids(LoansOverview.shown(loans)), [
          'late',
          'soon',
          'someday',
          'done',
          'gone',
        ]);
        expect(ids(LoansOverview.shown(loans, filter: LoanFilter.active)), [
          'soon',
          'someday',
        ]);
        expect(ids(LoansOverview.shown(loans, filter: LoanFilter.overdue)), [
          'late',
        ]);
        expect(ids(LoansOverview.shown(loans, filter: LoanFilter.settled)), [
          'done',
          'gone',
        ]);
        expect(ids(LoansOverview.shown(loans, query: '  aHM ')), ['soon']);
        expect(
          LoansOverview.shown(loans, direction: LoanDirection.borrowed),
          isEmpty,
        );
      },
    );
  });

  group('reminders', () {
    test('the day before, the day itself and once the day after', () async {
      final l = await make('a', due: DateTime(2026, 8, 20), reminder: true);
      final all = LoanReminders.of(l);
      expect(
        [for (final r in all) r.at],
        [
          DateTime(2026, 8, 19, 9),
          DateTime(2026, 8, 20, 9),
          DateTime(2026, 8, 21, 9),
        ],
      );
      expect(all.length, LoanReminders.max);
      // One sent at this very minute isn't the next one.
      expect(
        LoanReminders.next(all, DateTime(2026, 8, 19, 9)),
        DateTime(2026, 8, 20, 9),
      );
      expect(LoanReminders.next(all, DateTime(2026, 8, 22)), isNull);
    });

    test('keep 9 o’clock across a clock change', () {
      // New York puts its clocks back on 1 November 2026.
      final all = LoanReminders.onDays(DateTime(2026, 11, 1));
      expect({for (final r in all) r.at.hour}, {9});
      expect([for (final r in all) r.at.day], [31, 1, 2]);
    });

    test('none when off, undated, settled or cancelled', () async {
      final due = DateTime(2026, 8, 20);
      expect(LoanReminders.of(await make('off', due: due)), isEmpty);
      expect(LoanReminders.of(await make('undated', reminder: true)), isEmpty);
      await make('paid', due: due, reminder: true);
      expect(LoanReminders.of(await h.pay(1000, loan: 'paid')), isEmpty);
      await make('gone', due: due, reminder: true);
      expect(LoanReminders.of(await h.ok(h.manage.cancel('gone'))), isEmpty);
    });
  });

  group('a repayment being entered', () {
    test('owed − repaid = left, whichever of the two is typed', () async {
      final l = await make('a', amount: 1000);
      final draft = RepaymentDraft(
        ledger: l,
        amount: 400,
        date: h.now,
        budgetId: 'aug',
      );
      expect((draft.owed, draft.left, draft.over), (1000, 600, 0));
      expect(draft.repaidFor(600), 400);
      // More left than is owed: nothing was repaid.
      expect(draft.repaidFor(1200), 0);
      expect(draft.after.outstanding, 600);
    });

    test('says how much is too much, and shows no change for it', () async {
      final l = await make('a', amount: 1000);
      final draft = RepaymentDraft(ledger: l, amount: 1000.01, date: h.now);
      expect((draft.over, draft.left), (0.01, 0));
      expect(draft.after.outstanding, 1000);
    });

    test('letting the rest go settles it', () async {
      final l = await make('a', amount: 1000);
      final draft = RepaymentDraft(
        ledger: l,
        amount: 400,
        letRestGo: true,
        date: h.now,
        budgetId: 'aug',
      );
      expect((draft.letGo, draft.left), (600, 0));
      expect(draft.after.status, LoanStatus.settled);
      expect(draft.after.writtenOff, 600);
    });

    test('changing one counts its own amount as still owed', () async {
      await make('a', amount: 1000);
      final l = await h.pay(300, loan: 'a');
      final draft = RepaymentDraft(
        ledger: l,
        editing: l.repayments.single,
        amount: 1000,
        date: h.now,
      );
      expect((draft.owed, draft.over), (1000, 0));
      expect(draft.after.entries, hasLength(2));
    });

    test('starts on the budget keeping it aside, then the last used', () async {
      final set = await make(
        'set',
        direction: LoanDirection.borrowed,
        due: DateTime(2026, 8, 20),
        setAside: 'aug',
      );
      expect(
        RepaymentDraft.budgetFor(set, await budgets(), date: h.now),
        'aug',
      );
      await make('b');
      final outside = await h.pay(100, loan: 'b', budgetId: null);
      expect(
        RepaymentDraft.budgetFor(outside, await budgets(), date: h.now),
        isNull,
        reason: 'the last one was into no budget',
      );
    });
  });

  group('what a change does to a budget', () {
    test('says how short lending leaves it', () async {
      final b = await budgets();
      LoanFormValues lent(double amount) => LoanFormValues.blank(
        b,
        id: 'new',
        direction: LoanDirection.lent,
        currency: 'INR',
      ).change(b, amount: amount);

      // 18,800 is free once what is reserved and the goal are kept.
      expect(b.changes(lent(10000).ledger(b)).single.shortBy, 0);
      final short = b.changes(lent(40000).ledger(b)).single;
      expect(short.shortBy, greaterThan(0));
      expect(short.shortBy, short.after.shortfall);
    });

    test('nothing for a budget it doesn’t touch, unless asked', () async {
      final b = await budgets();
      final none = LoanFormValues.blank(
        b,
        id: 'new',
        direction: LoanDirection.lent,
        currency: 'INR',
      ).change(b, amount: 100, budgetId: () => null).ledger(b);
      expect(b.changes(none), isEmpty);
      expect(b.changes(none, always: 'aug').single.budget.id, 'aug');
    });

    test('offers budgets in the currency, the one in use first', () async {
      await h.addBudget('also', name: 'Also');
      final b = await budgets();
      List<String> ids(String currency, DateTime date, [String? keep]) => [
        for (final x in b.choices(currency: currency, date: date, keep: keep))
          x.id,
      ];
      expect(ids('INR', h.now), ['aug', 'also']);
      expect(ids('USD', h.now), ['usd']);
      expect(ids('INR', DateTime(2026, 7, 1)), isEmpty);
      expect(ids('INR', DateTime(2026, 7, 1), 'aug'), ['aug']);
      expect(
        b.fitting('usd', currency: 'INR', date: h.now),
        'aug',
        reason: 'one that can’t take it gives way to the one in use',
      );
    });
  });

  group('the form', () {
    Future<(LoanBudgets, LoanFormValues)> blank([
      LoanDirection direction = LoanDirection.lent,
    ]) async {
      final b = await budgets();
      return (
        b,
        LoanFormValues.blank(
          b,
          id: 'new',
          direction: direction,
          currency: 'INR',
        ),
      );
    }

    test('starts today, from the budget in use, with no due date', () async {
      final (b, v) = await blank();
      expect((v.date, v.budgetId, v.due), (DateTime(2026, 8, 10), 'aug', null));
      expect(v.dueChoice(b), LoanDueChoice.none);
    });

    test(
      'borrowed money due in the budget is set aside unless turned off',
      () async {
        final (b, v) = await blank(LoanDirection.borrowed);
        expect(v.asideId(b), isNull, reason: 'no due date yet');
        final due = v.change(b, due: () => v.dueAtEnd(b));
        expect(due.due, DateTime(2026, 8, 31));
        expect(due.draft(b).setAsideBudgetId, 'aug');
        expect(due.change(b, aside: false).draft(b).setAsideBudgetId, isNull);
        expect(
          due
              .change(b, direction: LoanDirection.lent)
              .draft(b)
              .setAsideBudgetId,
          isNull,
          reason: 'lent money is never set aside',
        );
      },
    );

    test(
      'a currency no budget has leaves it on none, and back again',
      () async {
        final (b, v) = await blank();
        final euro = v.change(b, currency: 'EUR');
        expect(euro.budgetId, isNull);
        expect(euro.wantsNoBudget, isFalse);
        expect(euro.change(b, currency: 'INR').budgetId, 'aug');
        final none = v.change(b, budgetId: () => null);
        expect(
          none.change(b, currency: 'USD').budgetId,
          isNull,
          reason: '“not from a budget” was chosen',
        );
      },
    );

    test('the quick due dates, when two fall on one day', () async {
      h.now = DateTime(2026, 8, 24, 15);
      final (b, v) = await blank();
      final due = v.change(b, due: () => DateTime(2026, 8, 31));
      expect(due.dueChoice(b), LoanDueChoice.week);
      expect(due.dueChoice(b, tapped: LoanDueChoice.end), LoanDueChoice.end);
    });

    test('a month from the 31st is the last day of the next', () async {
      h.now = DateTime(2026, 8, 31, 15);
      final (b, v) = await blank();
      expect(v.endBudget(b), isNull, reason: 'the period ends today');
      expect(v.dueAtEnd(b), DateTime(2026, 9, 30));
    });

    test('a reminder needs a due date', () async {
      final (b, v) = await blank();
      final on = v.change(b, remind: true);
      expect(on.draft(b).reminderEnabled, isFalse);
      expect(
        on.change(b, due: () => DateTime(2026, 8, 20)).draft(b).reminderEnabled,
        isTrue,
      );
    });

    test('opened on a loan and saved untouched, it changes nothing', () async {
      final l = await make(
        'dad',
        direction: LoanDirection.borrowed,
        due: DateTime(2026, 8, 20),
        setAside: 'aug',
        reminder: true,
      );
      final b = await budgets();
      final v = LoanFormValues.of(l, b);
      final saved = await h.ok(h.manage.update(v.draft(b)));
      expect(saved.loan.dueDate, l.loan.dueDate);
      expect(saved.loan.setAsideBudgetId, 'aug');
      expect(saved.loan.reminderEnabled, isTrue);
      expect(saved.original, l.original);
    });

    test('the money can’t have moved after its first repayment', () async {
      await make('a', date: DateTime(2026, 8, 1));
      final l = await h.pay(100, loan: 'a', date: DateTime(2026, 8, 4));
      final b = await budgets();
      final v = LoanFormValues.of(l, b);
      expect(v.latestDate(b), DateTime(2026, 8, 4));
      expect((v.isLocked, v.settled), (true, 100));
    });
  });

  test(
    'an overdue loan brought over by a new period can still be edited',
    () async {
      // Due in August, still owed in September, which keeps it aside now.
      await make(
        'dad',
        direction: LoanDirection.borrowed,
        due: DateTime(2026, 8, 20),
        setAside: 'aug',
      );
      await h.db.customStatement(
        "UPDATE loans SET set_aside_budget_id = 'sep' WHERE id = 'dad'",
      );
      h.now = DateTime(2026, 9, 2, 15);
      await h.budgets.setActiveBudgetId('sep');
      final b = await budgets();
      final l = b.loans.single;
      expect(l.status, LoanStatus.overdue);

      final noted = LoanFormValues.of(l, b).change(b, note: 'Call first');
      final saved = await h.ok(h.manage.update(noted.draft(b)));
      expect(saved.loan.note, 'Call first');
      expect(saved.loan.setAsideBudgetId, 'sep');
    },
  );
}
