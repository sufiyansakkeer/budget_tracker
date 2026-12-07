import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/budget/presentation/new_period.dart';
import 'package:monivo/features/budget/presentation/start_next_period.dart';
import 'package:monivo/features/dashboard/domain/services/bill_occurrence_enumerator.dart';

final _created = DateTime(2026, 10, 1);

BudgetEntity _budget(
  String id,
  String name,
  DateTime start,
  DateTime end, {
  double amount = 30000,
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
  reservedAmount: 1000,
  savingsTarget: 2000,
);

BillEntity _bill(String id, double amount, DateTime due, {String? budgetId}) =>
    BillEntity(
      id: id,
      title: id[0].toUpperCase() + id.substring(1),
      amount: amount,
      currency: 'INR',
      category: BillCategory.utilities,
      dueDate: due,
      isRecurring: true,
      recurrenceType: RecurrenceType.monthly,
      createdAt: _created,
      updatedAt: _created,
      budgetId: budgetId,
    );

void main() {
  // The spec's world: December runs 1–30 Dec; today is Mon 28 Dec. Rent
  // (1 Jan) is linked to December; Phone (5 Jan) to no budget.
  final december = _budget(
    'dec',
    'December',
    DateTime(2026, 12, 1),
    DateTime(2026, 12, 30),
  );
  final bills = [
    _bill('rent', 12000, DateTime(2027, 1, 1), budgetId: 'dec'),
    _bill('phone', 399, DateTime(2027, 1, 5)),
  ];

  List<NewPeriodOption> build(BudgetEntity current, DateTime today) =>
      NewPeriodOptions.build(
        current: current,
        today: today,
        bills: bills,
        budgets: [current],
        enumerator: const BillOccurrenceEnumerator(),
        calculator: SafeToSpendCalculator(BudgetCalculationService()),
      );

  group('mid-period, Mon 28 Dec', () {
    final options = build(december, DateTime(2026, 12, 28));

    test('two answers: after December (first), or today', () {
      expect(options.map((o) => o.when), [
        NewPeriodWhen.afterCurrent,
        NewPeriodWhen.today,
      ]);
    });

    test('after December: January, Thu 31 Dec – Fri 29 Jan, December '
        'untouched, Rent moves to it', () {
      final o = options.first;
      expect(o.title, 'After December, Thu 31 Dec');
      expect(o.detail, 'December keeps its last 3 days.');
      expect(o.action, 'Set up January for 31 Dec');
      expect(o.budget.name, 'January');
      expect(o.budget.startDate, DateTime(2026, 12, 31));
      expect(o.budget.endDate, DateTime(2027, 1, 29));
      expect(o.cut, isNull);
      expect(o.creates, isTrue);
      expect(o.links, {'rent': 'dec'});
      // 30,000 − 12,000 − 1,000 − 2,000 over 30 days, on its first day.
      expect(o.firstDay.today, DateTime(2026, 12, 31));
      expect(o.firstDay.dailySafeToSpend, closeTo(500, 0.01));
      expect(o.startsToday, isFalse);
      expect(o.notLinked.map((b) => b.id), ['phone']);
    });

    test('today: January from Mon 28 Dec, one month on; December ends Sun '
        '27 Dec', () {
      final o = options.last;
      expect(o.title, 'Today, Mon 28 Dec');
      expect(o.action, 'Start January today');
      expect(o.budget.name, 'January');
      expect(o.budget.startDate, DateTime(2026, 12, 28));
      expect(o.budget.endDate, DateTime(2027, 1, 27));
      expect(o.cut?.id, 'dec');
      expect(o.cut?.endDate, DateTime(2026, 12, 27));
      expect(o.detail, startsWith('December ends Sun 27 Dec.'));
      expect(o.links, {'rent': 'dec'});
      expect(o.startsToday, isTrue);
      // 15,000 over 31 days.
      expect(o.firstDay.dailySafeToSpend, closeTo(483.87, 0.01));
    });
  });

  test('ended the day before: one answer, today, named for the next month',
      () {
    final november = _budget(
      'nov',
      'November',
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 30),
    );
    final options = build(november, DateTime(2026, 12, 1));
    expect(options, hasLength(1));
    final o = options.single;
    expect(o.when, NewPeriodWhen.today);
    expect(o.title, 'Today, Tue 1 Dec');
    expect(o.budget.name, 'December');
    expect(o.budget.startDate, DateTime(2026, 12, 1));
    expect(o.cut, isNull);
  });

  test('a period that started today has no "today" answer (it would end '
      'before it began)', () {
    final options = build(december, DateTime(2026, 12, 1));
    expect(options.map((o) => o.when), [NewPeriodWhen.afterCurrent]);
  });

  test('a budget that hasn’t started: keep its day, or start it today',
      () {
    final january = _budget(
      'jan',
      'January',
      DateTime(2026, 12, 31),
      DateTime(2027, 1, 29),
    );
    final options = NewPeriodOptions.build(
      current: january,
      today: DateTime(2026, 12, 28),
      bills: bills,
      budgets: [december, january],
      enumerator: const BillOccurrenceEnumerator(),
      calculator: SafeToSpendCalculator(BudgetCalculationService()),
      running: december,
    );
    expect(options.map((o) => o.when), [
      NewPeriodWhen.asPlanned,
      NewPeriodWhen.today,
    ]);
    expect(options.first.changesNothing, isTrue);
    final today = options.last;
    expect(today.creates, isFalse);
    expect(today.budget.id, 'jan');
    expect(today.budget.name, 'January');
    expect(today.budget.startDate, DateTime(2026, 12, 28));
    expect(today.cut?.endDate, DateTime(2026, 12, 27));
    expect(today.action, 'Start January today');
  });

  test('StartNextPeriod.datesFrom: about a month runs one month on; '
      'otherwise as many days', () {
    expect(
      StartNextPeriod.datesFrom(december, DateTime(2026, 12, 28)),
      (start: DateTime(2026, 12, 28), end: DateTime(2027, 1, 27)),
    );
    final fortnight = _budget(
      'f',
      'Fortnight',
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 14),
    );
    expect(
      StartNextPeriod.datesFrom(fortnight, DateTime(2026, 12, 10)),
      (start: DateTime(2026, 12, 10), end: DateTime(2026, 12, 23)),
    );
  });
}
