import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_forecast.dart';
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

  /// December (active) and November.
  static List<BudgetEntity> budgets() => [budget(), previousBudget()];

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
  );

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
