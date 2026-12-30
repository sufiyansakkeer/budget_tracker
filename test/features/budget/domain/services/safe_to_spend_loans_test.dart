import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/currency_excluded_summary.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_reason.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_thresholds.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';

// The worked example: ₹30,000, 22 days left, ₹18,800 free to spend,
// ₹300 spent today.
final _start = DateTime(2026, 8, 1);
final _end = DateTime(2026, 8, 31);
final _today = DateTime(2026, 8, 10);

CommitmentOccurrence _loan(double amount, {String id = 'l1', DateTime? due}) =>
    CommitmentOccurrence.loan(
      loanId: id,
      title: 'Meera',
      amount: amount,
      dueDate: due ?? DateTime(2026, 8, 20),
    );

SafeToSpendInput _input({
  double amount = 30000,
  double spent = 5700,
  double today = 300,
  double loanEffect = 0,
  List<CommitmentOccurrence>? bills = const [],
  List<CommitmentOccurrence> loans = const [],
  double? reserved = 2500,
  double? savings = 3000,
}) => SafeToSpendInput(
  budgetId: 'b1',
  budgetName: 'August',
  currency: 'INR',
  startDate: _start,
  endDate: _end,
  today: _today,
  budgetAmount: amount,
  periodSpent: spent,
  todaySpent: today,
  commitments: bills,
  loanEffect: loanEffect,
  loanCommitments: loans,
  reservedAmount: reserved,
  savingsTarget: savings,
);

void main() {
  final calculator = SafeToSpendCalculator(BudgetCalculationService());
  SafeToSpendEntity run(SafeToSpendInput input) => calculator.calculate(input);

  group('the worked example', () {
    void row(
      String name, {
      required double effect,
      double setAside = 0,
      required double free,
      required double daily,
    }) => test(name, () {
      final r = run(
        _input(loanEffect: effect, loans: [if (setAside > 0) _loan(setAside)]),
      );
      expect(r.remainingDays, 22);
      expect(r.freeToSpend, free);
      expect((r.dailySafeToSpend * 100).floor() / 100, daily);
      expect(r.periodSpent, 5700, reason: 'a loan is never spending');
      expect(r.todayDiscretionary, 300);
    });

    row('start', effect: 0, free: 18800, daily: 868.18);
    row('lend 10,000', effect: -10000, free: 8800, daily: 413.63);
    row('then get 3,000 back', effect: -7000, free: 11800, daily: 550);
    row('borrow 15,000', effect: 15000, free: 33800, daily: 1550);
    row(
      'borrow 15,000 and set it aside',
      effect: 15000,
      setAside: 15000,
      free: 18800,
      daily: 868.18,
    );
    row(
      'then repay 5,000',
      effect: 10000,
      setAside: 10000,
      free: 18800,
      daily: 868.18,
    );
  });

  group('status', () {
    test('lending more than is left is short, not over budget', () {
      final r = run(_input(loanEffect: -40000));
      expect(r.availableBalance, -15700);
      expect(r.isOverBudget, isFalse);
      expect(r.status, SafeToSpendStatus.overcommitted);
      expect(r.reasons.first, OvercommittedByReason(r.shortfall));
      expect(r.reasons.whereType<OverBudgetByReason>(), isEmpty);
    });

    test('overspending stays "over budget", by what was overspent', () {
      final r = run(_input(spent: 31000, loanEffect: -5000));
      expect(r.status, SafeToSpendStatus.overBudget);
      expect(r.reasons.first, const OverBudgetByReason(1000));
      expect(r.availableBalance, -6000);
    });

    test('borrowed money that covers the overspend is not over budget', () {
      final r = run(
        _input(
          spent: 31000,
          today: 0,
          loanEffect: 5000,
          reserved: null,
          savings: null,
        ),
      );
      expect(r.availableBalance, 4000);
      expect(r.isOverBudget, isFalse);
      expect(r.status, isNot(SafeToSpendStatus.overBudget));
    });

    test('the end balance counts the loan and the money it sets aside', () {
      // 9 completed days, 5,400 spent: 600 a day.
      final r = run(_input(loanEffect: 15000, loans: [_loan(15000)]));
      final plain = run(_input());
      expect(
        r.forecast!.projectedPeriodSpending,
        plain.forecast!.projectedPeriodSpending,
      );
      expect(
        r.forecast!.projectedEndBalance,
        plain.forecast!.projectedEndBalance,
      );
      expect(r.forecast!.projectedMargin, plain.forecast!.projectedMargin);
    });
  });

  group('set aside', () {
    final bill = CommitmentOccurrence(
      billId: 'rent',
      title: 'Rent',
      amount: 1000,
      dueDate: DateTime(2026, 8, 25),
    );

    test('bills and loans are one list, told apart', () {
      final r = run(_input(bills: [bill], loans: [_loan(4000)]));
      expect(r.commitments.map((c) => c.title), ['Meera', 'Rent']);
      expect(r.upcomingCommitments, 5000);
      expect(r.billsSetAside, 1000);
      expect(r.loansSetAside, 4000);
      expect(r.reasons.whereType<BillsDueReason>().single.total, 1000);
    });

    test('bills that could not be read do not drop the loan', () {
      final r = run(_input(bills: null, loans: [_loan(4000)]));
      expect(r.commitmentsAvailable, isFalse);
      expect(r.upcomingCommitments, 4000);
    });

    test('two loans due on one day both count', () {
      final r = run(
        _input(
          loans: [
            _loan(1),
            _loan(2, id: 'l2'),
          ],
        ),
      );
      expect(r.loansSetAside, 3);
    });
  });

  group('previews keep the loans', () {
    final input = _input(loanEffect: -10000, loans: [_loan(500)]);

    test('an expense typed, deleted or imported', () {
      for (final e in [
        calculator.preview(input, draftToday: 50),
        calculator.withoutExpense(input, amount: 50, date: _today),
        calculator.withExpensesAdded(input, [(amount: 50, date: _today)]),
      ]) {
        expect(e.loanEffect, -10000);
        expect(e.loansSetAside, 500);
      }
    });

    test('copyWith carries over everything it is not told to change', () {
      final full = SafeToSpendInput(
        budgetId: 'b9',
        budgetName: 'Name',
        currency: 'OMR',
        startDate: _start,
        endDate: _end,
        today: _today,
        budgetAmount: 1,
        periodSpent: 2,
        todaySpent: 3,
        committedSpentInPeriod: 4,
        committedSpentToday: 5,
        commitments: [
          CommitmentOccurrence(
            billId: 'x',
            title: 'x',
            amount: 1,
            dueDate: _end,
          ),
        ],
        loanEffect: 6,
        loanCommitments: [_loan(7)],
        currencyExcluded: const CurrencyExcludedSummary(
          count: 1,
          totalsByCurrency: {'USD': 1},
        ),
        unlinked: const UnlinkedCommitmentSummary(count: 1, total: 1),
        reservedAmount: 8,
        savingsTarget: 9,
        thresholds: const SafeToSpendThresholds(minForecastDays: 99),
      );
      expect(full.copyWith(), full);
      final cleared = full.copyWith(
        clearReservedAmount: true,
        clearSavingsTarget: true,
      );
      expect(cleared.reservedAmount, isNull);
      expect(cleared.savingsTarget, isNull);
      expect(cleared.loanEffect, 6);
    });
  });

  group('past days', () {
    final spent = {
      DateTime(2026, 8, 8): 700.0,
      DateTime(2026, 8, 9): 400.0,
      _today: 300.0,
    };

    test('lending today leaves every day before it as it was', () {
      final before = calculator.targetSeries(run(_input()), spent);
      final after = calculator.targetSeries(
        run(_input(loanEffect: -10000)),
        spent,
        loansByDay: {_today: -10000},
      );
      expect(
        after.sublist(0, after.length - 1),
        before.sublist(0, before.length - 1),
      );
      expect(
        after.last.target,
        run(_input(loanEffect: -10000)).dailySafeToSpend,
      );
      expect(after[7].result, greaterThanOrEqualTo(0));
    });

    test('a loan made on the 8th lowers the 8th and later, not the 7th', () {
      final before = calculator.targetSeries(run(_input()), spent);
      final after = calculator.targetSeries(
        run(_input(loanEffect: -1000)),
        spent,
        loansByDay: {DateTime(2026, 8, 8, 14): -1000},
      );
      expect(after[6], before[6]);
      expect(after[7].target, lessThan(before[7].target));
      expect(after[8].target, lessThan(before[8].target));
    });
  });
}
