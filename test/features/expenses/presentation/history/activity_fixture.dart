import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/expenses/domain/entities/activity_extra.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';

import '../expense_test_fakes.dart';

/// Spec §8's December as the mockup draws Activity: the budget
/// "December" (₹30,000, 1–30 Dec 2026), today Wed 9 Dec, the 21 expenses
/// of the mockup list (₹6,000 in all) and the per-day targets.
abstract final class ActivityFixture {
  static final BudgetEntity budget = testBudget(
    id: 'december',
    name: 'December',
    start: DateTime(2026, 12, 1),
    end: DateTime(2026, 12, 30),
  );

  static ExpenseEntity _e(
    String id,
    String note,
    String categoryId,
    int day,
    int hour,
    int minute,
    double amount,
  ) {
    final at = DateTime(2026, 12, day, hour, minute);
    return ExpenseEntity(
      id: id,
      budgetId: 'december',
      amount: amount,
      categoryId: categoryId,
      note: note,
      date: DateTime(2026, 12, day),
      time: at,
      createdAt: at,
      updatedAt: at,
    );
  }

  /// Today's three, then the days before, as the mockup lists them.
  static List<ExpenseEntity> expenses({bool over = false}) => [
    if (over) _e('dinnerOut', 'Dinner out', 'food', 9, 20, 30, 700),
    _e('lunch9', 'Lunch', 'food', 9, 13, 10, 120),
    _e('auto9', 'Auto to office', 'travel', 9, 9, 15, 120),
    _e('chai9', 'Chai and samosa', 'food', 9, 8, 40, 60),
    _e('dinner8', 'Dinner', 'food', 8, 21, 10, 340),
    _e('veg8', 'Vegetables', 'grocery', 8, 19, 50, 230),
    _e('pharmacy7', 'Pharmacy', 'health', 7, 19, 20, 190),
    _e('petrol7', 'Petrol', 'fuel', 7, 8, 35, 500),
    _e('movie6', 'Movie tickets', 'entertainment', 6, 18, 45, 240),
    _e('weekly6', 'Weekly groceries', 'grocery', 6, 11, 30, 520),
    _e('kurta5', 'Kurta', 'shopping', 5, 17, 20, 430),
    _e('milk4', 'Milk and bread', 'grocery', 4, 19, 45, 150),
    _e('lunch4', 'Lunch', 'food', 4, 13, 10, 160),
    _e('metro4', 'Metro card recharge', 'travel', 4, 9, 0, 300),
    _e('groceries3', 'Groceries', 'grocery', 3, 19, 5, 430),
    _e('snacks3', 'Chai and snacks', 'food', 3, 16, 30, 150),
    _e('petrol3', 'Petrol', 'fuel', 3, 8, 20, 600),
    _e('phone2', 'Phone case', 'shopping', 2, 17, 40, 150),
    _e('team2', 'Lunch with the team', 'food', 2, 13, 15, 390),
    _e('autohome1', 'Auto home', 'travel', 1, 20, 10, 170),
    _e('pharmacy1', 'Pharmacy', 'health', 1, 18, 30, 150),
    _e('monthly1', 'Monthly groceries', 'grocery', 1, 10, 5, 600),
  ];

  /// The tab purchases of the mockup.
  static const ActivityExtras extras = ActivityExtras(
    tabNameByExpense: {
      'lunch9': 'Ravi’s canteen',
      'veg8': 'Sharma General Store',
      'milk4': 'Sharma General Store',
      'lunch4': 'Ravi’s canteen',
      'team2': 'Ravi’s canteen',
    },
  );

  /// Target(d) as the engine returns it: unrounded, so the screen has to
  /// floor it for display (spec §8: "shown floored; under/over =
  /// shownTarget − spent").
  static Map<DateTime, DayTarget> dayTargets({bool over = false}) {
    const rows = <(int, double, double)>[
      (1, 920, 826.6666),
      (2, 540, 823.4482),
      (3, 1180, 833.5714),
      (4, 610, 820.7407),
      (5, 430, 828.8461),
      (6, 760, 844.8),
      (7, 690, 848.3333),
      (8, 570, 855.2105),
    ];
    final today = (9, over ? 1000.0 : 300.0, 868.1818);
    return {
      for (final (day, spent, target) in [...rows, today])
        DateTime(2026, 12, day): DayTarget(
          date: DateTime(2026, 12, day),
          target: target,
          spent: spent,
          result: target - spent,
        ),
    };
  }
}
