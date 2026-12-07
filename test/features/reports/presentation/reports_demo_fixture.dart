import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_forecast.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';

/// The demo (docs/design/design-spec.md §8): budget "December" ₹30,000,
/// 1–30 Dec 2026, today Wed 9 Dec.
abstract final class ReportsDemo {
  static final DateTime now = DateTime(2026, 12, 9, 10);
  static final DateTime today = DateTime(2026, 12, 9);

  static BudgetEntity budget() => BudgetEntity(
    id: 'december',
    name: 'December',
    monthlyAmount: 30000,
    remainingAmount: 30000,
    currency: 'INR',
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 30),
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );

  /// The budget before December, in the same currency: what "This
  /// budget" is compared with (its first 9 days, 1 – 9 Nov).
  static BudgetEntity previousBudget() => BudgetEntity(
    id: 'november',
    name: 'November',
    monthlyAmount: 30000,
    remainingAmount: 30000,
    currency: 'INR',
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );

  /// "Personal", a budget running beside December (spec §3.5 item 10).
  static BudgetEntity personal() => BudgetEntity(
    id: 'personal',
    name: 'Personal',
    monthlyAmount: 6000,
    remainingAmount: 6000,
    currency: 'INR',
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 30),
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );

  /// December (active), November and Personal.
  static List<BudgetEntity> budgets() => [
    budget(),
    previousBudget(),
    personal(),
  ];

  static final SafeToSpendCalculator _engine = SafeToSpendCalculator(
    BudgetCalculationService(),
  );

  /// December as the engine sees it on [day] (spec §8): ₹6,000 spent by
  /// Wed 9 Dec, ₹300 of it today; Electricity ₹1,850 and Water ₹350 set
  /// aside, ₹1,000 kept aside, a ₹2,000 savings goal. Free to spend
  /// ₹18,800; today's amount ₹868.18. On day 1, nothing spent: ₹826.66.
  static SafeToSpendEntity december({int day = 9}) => _engine.calculate(
    SafeToSpendInput(
      budgetId: 'december',
      budgetName: 'December',
      currency: 'INR',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 30),
      today: DateTime(2026, 12, day),
      budgetAmount: 30000,
      periodSpent: day == 9 ? 6000 : 0,
      todaySpent: day == 9 ? 300 : 0,
      commitments: [
        CommitmentOccurrence(
          billId: 'electricity',
          title: 'Electricity',
          amount: 1850,
          dueDate: DateTime(2026, 12, 15),
        ),
        CommitmentOccurrence(
          billId: 'water',
          title: 'Water',
          amount: 350,
          dueDate: DateTime(2026, 12, 20),
        ),
      ],
      reservedAmount: 1000,
      savingsTarget: 2000,
    ),
  );

  /// Per-day targets (spec §8 table): day of December, spent, target.
  static const List<(int, double, double)> table = [
    (1, 920, 826.66),
    (2, 540, 823.44),
    (3, 1180, 833.57),
    (4, 610, 820.74),
    (5, 430, 828.84),
    (6, 760, 844.80),
    (7, 690, 848.33),
    (8, 570, 855.21),
    (9, 300, 868.18),
  ];

  static List<DayTarget> days() => [
    for (final (d, spent, target) in table)
      DayTarget(
        date: DateTime(2026, 12, d),
        target: target,
        spent: spent,
        result: target - spent,
      ),
  ];

  static ReportBudgetDays budgetDays() => ReportBudgetDays(
    days: days(),
    today: today,
    endDate: DateTime(2026, 12, 30),
    forecast: const SafeToSpendForecast.reliable(
      completedDays: 8,
      averageDaily: 712.5,
      projectedDiscretionarySpending: 15675,
      projectedPeriodSpending: 21675,
      projectedEndBalance: 8325,
      projectedMargin: 3425,
      exhaustionDate: null,
      paceRatio: 0.82,
    ),
    safeToSpend: december(),
  );

  // ── The morning after: Tue 1 Dec, November has ended ──────────────────

  static final DateTime dayOne = DateTime(2026, 12, 1, 9);

  /// November ₹28,000 (1–30 Nov), ended; October before it.
  static BudgetEntity november() => BudgetEntity(
    id: 'november',
    name: 'November',
    monthlyAmount: 28000,
    remainingAmount: 1240,
    currency: 'INR',
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );

  static BudgetEntity october() => BudgetEntity(
    id: 'october',
    name: 'October',
    monthlyAmount: 28000,
    remainingAmount: 100,
    currency: 'INR',
    startDate: DateTime(2026, 10, 1),
    endDate: DateTime(2026, 10, 31),
    createdAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
  );

  /// December (active, day 1), November, October and Personal.
  static List<BudgetEntity> endedBudgets() => [
    budget(),
    november(),
    october(),
    personal(),
  ];

  /// What was spent each day of November without the set-aside bills
  /// (₹24,690 in all), and Electricity ₹1,720 and Water ₹350 paid from
  /// the money set aside (₹2,070): ₹26,760.
  static const List<double> novemberDays = [
    910, 640, 1020, 590, 720, 880, 760, 450, 810, 700, //
    980, 820, 1150, 640, 890, 760, 930, 610, 1040, 869, //
    700, 990, 860, 720, 940, 780, 1210, 690, 830, 801,
  ];

  /// November's days as the engine replays them on its last day: the
  /// money free after the bills (₹25,930) spread over the days left,
  /// each day's spending taken off; ₹1,240 left after the 30th.
  static List<DayTarget> novemberTargets() {
    var pool = 2593000; // in paise
    return [
      for (var i = 0; i < 30; i++)
        () {
          final target = (pool / (30 - i)).floor();
          final spent = (novemberDays[i] * 100).round();
          pool -= spent;
          return DayTarget(
            date: DateTime(2026, 11, i + 1),
            target: target / 100,
            spent: novemberDays[i],
            result: (target - spent) / 100,
          );
        }(),
    ];
  }

  /// November as the engine sees it now: ended, ₹1,240 left.
  static SafeToSpendEntity novemberResult() => _engine.calculate(
    SafeToSpendInput(
      budgetId: 'november',
      budgetName: 'November',
      currency: 'INR',
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 30),
      today: DateTime(2026, 12, 1),
      budgetAmount: 28000,
      periodSpent: 26760,
      todaySpent: 0,
      commitments: const [],
    ),
  );

  static ReportBudgetDays novemberBudgetDays() => ReportBudgetDays(
    days: novemberTargets(),
    today: DateTime(2026, 11, 30),
    endDate: DateTime(2026, 11, 30),
    safeToSpend: novemberResult(),
  );

  /// December on its first day, for the hand-over.
  static ReportBudgetDays decemberDayOne() => ReportBudgetDays(
    days: [
      DayTarget(
        date: DateTime(2026, 12, 1),
        target: 826.66,
        spent: 0,
        result: 826.66,
      ),
    ],
    today: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 30),
    safeToSpend: december(day: 1),
  );

  /// November by category (Grocery 7,420 · Food 5,870 · Fuel 3,300 ·
  /// Travel 2,460 · Shopping 2,180 · Entertainment 2,140 · Bills 2,070 ·
  /// Health 1,320 = ₹26,760) and October (₹27,900: ₹1,140 more).
  static List<ExpenseEntity> endedExpenses() {
    ExpenseEntity e(
      String id,
      String budget,
      int month,
      int day,
      String category,
      double amount,
    ) {
      final at = DateTime(2026, month, day, 12);
      return ExpenseEntity(
        id: id,
        budgetId: budget,
        amount: amount,
        categoryId: category,
        date: DateTime(2026, month, day),
        time: at,
        createdAt: at,
        updatedAt: at,
      );
    }

    const november = {
      'grocery': 7420.0,
      'food': 5870.0,
      'fuel': 3300.0,
      'travel': 2460.0,
      'shopping': 2180.0,
      'entertainment': 2140.0,
      'bills': 2070.0,
      'health': 1320.0,
    };
    const october = {
      'grocery': 7730.0,
      'food': 5450.0,
      'fuel': 3480.0,
      'travel': 3110.0,
      'shopping': 2420.0,
      'entertainment': 2201.0,
      'bills': 2089.0,
      'health': 1420.0,
    };
    var day = 0;
    return [
      for (final MapEntry(:key, :value) in november.entries)
        e('nov_$key', 'november', 11, (day++ % 28) + 1, key, value),
      for (final MapEntry(:key, :value) in october.entries)
        e('oct_$key', 'october', 10, (day++ % 28) + 1, key, value),
    ];
  }

  static ExpenseEntity _spent(
    String id,
    double amount,
    String category,
    int day, {
    int month = 12,
  }) {
    final at = DateTime(2026, month, day, 12);
    return ExpenseEntity(
      id: id,
      budgetId: month == 12 ? 'december' : 'november',
      amount: amount,
      categoryId: category,
      date: DateTime(2026, month, day),
      time: at,
      createdAt: at,
      updatedAt: at,
    );
  }

  /// 21 expenses, ₹6,000 in 1 – 9 Dec, matching both the per-day spending
  /// and the category totals of §8 (Grocery 1,930, Food 1,220, Fuel 1,100,
  /// Travel 590, Shopping 580, Health 340, Entertainment 240); then the
  /// November budget's first 9 days (1 – 9 Nov), ₹6,780, for the
  /// comparison (spec §8, Nov figures illustrative).
  static List<ExpenseEntity> expenses() => [
    _spent('d1a', 500, 'grocery', 1),
    _spent('d1b', 420, 'grocery', 1),
    _spent('d2a', 300, 'grocery', 2),
    _spent('d2b', 240, 'grocery', 2),
    _spent('d3a', 470, 'grocery', 3),
    _spent('d3b', 400, 'food', 3),
    _spent('d3c', 310, 'food', 3),
    _spent('d4a', 510, 'food', 4),
    _spent('d4b', 100, 'fuel', 4),
    _spent('d5a', 250, 'fuel', 5),
    _spent('d5b', 180, 'fuel', 5),
    _spent('d6a', 350, 'fuel', 6),
    _spent('d6b', 220, 'fuel', 6),
    _spent('d6c', 190, 'travel', 6),
    _spent('d7a', 400, 'travel', 7),
    _spent('d7b', 290, 'shopping', 7),
    _spent('d8a', 290, 'shopping', 8),
    _spent('d8b', 280, 'health', 8),
    _spent('d9a', 60, 'health', 9),
    _spent('d9b', 120, 'entertainment', 9),
    _spent('d9c', 120, 'entertainment', 9),
    // November's 1 – 9 Nov: Grocery 2,150, Food 1,480, Fuel 1,000,
    // Travel 520, Shopping 940, Health 210, Entertainment 480.
    _spent('n1', 2150, 'grocery', 1, month: 11),
    _spent('n2', 1480, 'food', 2, month: 11),
    _spent('n3', 1000, 'fuel', 3, month: 11),
    _spent('n4', 520, 'travel', 5, month: 11),
    _spent('n5', 940, 'shopping', 6, month: 11),
    _spent('n6', 210, 'health', 8, month: 11),
    _spent('n7', 480, 'entertainment', 9, month: 11),
    // November's 10th day: past the 9 days compared, so never counted.
    _spent('n8', 3000, 'grocery', 10, month: 11),
  ];
}
