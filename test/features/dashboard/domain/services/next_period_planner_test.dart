import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/domain/services/bill_occurrence_enumerator.dart';
import 'package:monivo/features/dashboard/domain/services/next_period_planner.dart';

final _created = DateTime(2026, 10, 1);

BudgetEntity _budget(
  String id,
  String name,
  DateTime start,
  DateTime end, {
  double amount = 30000,
  double? kept,
  double? savings,
}) => BudgetEntity(
  id: id,
  name: name,
  monthlyAmount: amount,
  remainingAmount: amount,
  currency: 'INR',
  startDate: start,
  endDate: end,
  createdAt: _created,
  updatedAt: _created,
  reservedAmount: kept,
  savingsTarget: savings,
);

BillEntity _bill(
  String id,
  double amount,
  DateTime due, {
  String? budgetId,
  String currency = 'INR',
}) => BillEntity(
  id: id,
  title: id[0].toUpperCase() + id.substring(1),
  amount: amount,
  currency: currency,
  category: BillCategory.utilities,
  dueDate: due,
  isRecurring: true,
  recurrenceType: RecurrenceType.monthly,
  createdAt: _created,
  updatedAt: _created,
  budgetId: budgetId,
);

void main() {
  final planner = NextPeriodPlanner(
    enumerator: const BillOccurrenceEnumerator(),
    calculator: SafeToSpendCalculator(BudgetCalculationService()),
  );

  // November ended yesterday (Tue 1 Dec). Its bills come round in
  // December; Personal runs 15 Nov to 14 Dec and sets its own aside.
  final november = _budget(
    'nov',
    'November',
    DateTime(2026, 11, 1),
    DateTime(2026, 11, 30),
    kept: 1000,
    savings: 2000,
  );
  final personal = _budget(
    'personal',
    'Personal',
    DateTime(2026, 11, 15),
    DateTime(2026, 12, 14),
    amount: 5000,
  );
  final bills = [
    _bill('broadband', 999, DateTime(2026, 12, 3), budgetId: 'nov'),
    _bill('electricity', 2000, DateTime(2026, 12, 15), budgetId: 'nov'),
    _bill('netflix', 649, DateTime(2026, 12, 21)),
    // Set aside by Personal, which runs past its due day.
    _bill('gym', 1200, DateTime(2026, 12, 10), budgetId: 'personal'),
    // Another currency: never linked.
    _bill('cloud', 10, DateTime(2026, 12, 12), currency: 'USD'),
  ];

  NextPeriodPlan plan({DateTime? today, BudgetEntity? ended}) => planner.plan(
    ended: ended ?? november,
    start: DateTime(2026, 12, 1),
    end: DateTime(2026, 12, 31),
    bills: bills,
    budgets: [november, personal],
    today: today ?? DateTime(2026, 12, 1),
  );

  test('December is November again: same amount, kept aside and savings '
      'goal, named from its dates', () {
    final p = plan();
    expect(p.budget.name, 'December');
    expect(p.budget.monthlyAmount, 30000);
    expect(p.budget.reservedAmount, 1000);
    expect(p.budget.savingsTarget, 2000);
    expect(p.budget.startDate, DateTime(2026, 12, 1));
    expect(p.budget.endDate, DateTime(2026, 12, 31));
    expect(p.budget.id, NextPeriodPlan.draftId);
  });

  test('it sets aside the bills no budget covers, remembering where each '
      'was linked, and never one another budget sets aside', () {
    final p = plan();
    expect(p.links, {
      'broadband': 'nov',
      'electricity': 'nov',
      'netflix': null,
    });
  });

  test('its first day is the engine’s: (30,000 − 1,000 − 2,000 − 3,648) ÷ '
      '31 = 753.29', () {
    final first = plan().firstDay;
    expect(first.status, isNot(SafeToSpendStatus.notStarted));
    expect(first.today, DateTime(2026, 12, 1));
    expect(first.upcomingCommitments, 3648);
    expect(first.dailySafeToSpend, closeTo(753.29, 0.01));
  });

  test('before it starts, the figure is for its first day', () {
    final first = plan(today: DateTime(2026, 11, 29)).firstDay;
    expect(first.today, DateTime(2026, 12, 1));
    expect(first.dailySafeToSpend, closeTo(753.29, 0.01));
  });

  test('a budget with a name of its own keeps it', () {
    final household = november.copyWith(name: 'Household');
    expect(plan(ended: household).budget.name, 'Household');
  });

  test('set up while the current budget runs, a bill it still sets aside '
      'this period stays linked to it', () {
    // December runs 1 to 30 Dec; January is set up on 20 Dec for 31 Dec.
    final december = _budget(
      'dec',
      'December',
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 30),
    );
    final p = planner.plan(
      ended: december,
      start: DateTime(2026, 12, 31),
      end: DateTime(2027, 1, 29),
      bills: [
        // 25 Dec, unpaid: December still deducts it.
        _bill('rent', 12000, DateTime(2026, 12, 25), budgetId: 'dec'),
        // Next due 2 Jan, after December: January takes it.
        _bill('water', 350, DateTime(2027, 1, 2), budgetId: 'dec'),
      ],
      budgets: [december],
      today: DateTime(2026, 12, 20),
    );
    expect(p.links, {'water': 'dec'});
    expect(
      BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
        _bill('rent', 12000, DateTime(2026, 12, 25), budgetId: 'dec'),
        december,
        DateTime(2026, 12, 20),
      ),
      isTrue,
    );
  });
}
