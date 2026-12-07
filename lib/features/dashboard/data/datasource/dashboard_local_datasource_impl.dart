import 'package:drift/drift.dart';

import '../../../../core/data/models/budget_model.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../domain/entities/committed_spending.dart';
import '../../domain/entities/recent_expense_entity.dart';
import 'dashboard_local_datasource.dart';
import '../../../../core/database/default_categories.dart';

class DashboardLocalDataSourceImpl implements DashboardLocalDataSource {
  final AppDatabase database;

  DashboardLocalDataSourceImpl({required this.database});

  @override
  Future<List<RecentExpenseEntity>> getRecentExpenses({
    int limit = 5,
    DateTime? referenceDate,
    String? budgetId,
  }) async {
    final date = referenceDate ?? DateTime.now();

    // Resolve the budget period (used to scope recent expenses). When a budget
    // id is provided, we look up its start/end dates so recent expenses are
    // scoped to the budget's custom period, NOT the calendar month.
    DateTime? periodStart;
    DateTime? periodEnd;

    if (budgetId != null && budgetId.isNotEmpty) {
      final budget = await _getBudget(budgetId);
      if (budget != null) {
        periodStart = DateTime(
          budget.startDate.year,
          budget.startDate.month,
          budget.startDate.day,
        );
        periodEnd = DateTime(
          budget.endDate.year,
          budget.endDate.month,
          budget.endDate.day,
          23,
          59,
          59,
          999,
        );
      }
    }

    // Fall back to the current calendar month only when there is no budget.
    final start = periodStart ?? DateTime(date.year, date.month, 1);
    final end =
        periodEnd ?? DateTime(date.year, date.month + 1, 0, 23, 59, 59, 999);

    final query = database.select(database.expenses);

    if (budgetId != null && budgetId.isNotEmpty) {
      query.where(
        (expense) =>
            expense.budgetId.equals(budgetId) &
            expense.date.isBiggerOrEqualValue(start) &
            expense.date.isSmallerOrEqualValue(end),
      );
    } else {
      query.where(
        (expense) =>
            expense.date.isBiggerOrEqualValue(start) &
            expense.date.isSmallerOrEqualValue(end),
      );
    }

    // `date` is the calendar day; `time` orders expenses within a day, the
    // same way the Expenses tab does.
    query
      ..orderBy([
        (expense) => OrderingTerm.desc(expense.date),
        (expense) => OrderingTerm.desc(expense.time),
      ])
      ..limit(limit);

    return _toEntities(await query.get());
  }

  @override
  Future<List<RecentExpenseEntity>> getExpensesOn({
    required String budgetId,
    required DateTime day,
  }) async {
    // Whole-day bounds rather than `date == day`: older rows can carry a
    // time of day in `date`.
    final query = database.select(database.expenses)
      ..where(
        (expense) =>
            expense.budgetId.equals(budgetId) &
            expense.date.isBiggerOrEqualValue(_startOfDay(day)) &
            expense.date.isSmallerOrEqualValue(_endOfDay(day)),
      );
    final rows = await query.get();
    // Oldest first by `time`'s time of day, the clock time every list
    // shows. Sorted here rather than in SQL: `time`'s own date part can
    // differ on imported rows, which would put them out of order.
    // Fields, not a difference from midnight: a DST day has 23 or 25 hours.
    int clockOf(Expense e) {
      final t = e.time;
      return (((t.hour * 60 + t.minute) * 60 + t.second) * 1000 +
                  t.millisecond) *
              1000 +
          t.microsecond;
    }

    rows.sort((a, b) {
      final byClock = clockOf(a).compareTo(clockOf(b));
      if (byClock != 0) return byClock;
      final byCreated = a.createdAt.compareTo(b.createdAt);
      return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
    });
    return _toEntities(rows);
  }

  @override
  Future<List<RecentExpenseEntity>> getExpensesBetween({
    required String budgetId,
    required DateTime start,
    required DateTime end,
  }) async {
    // Whole-day bounds, as [getExpensesOn]: older rows can carry a time of
    // day in `date`.
    final query = database.select(database.expenses)
      ..where(
        (expense) =>
            expense.budgetId.equals(budgetId) &
            expense.date.isBiggerOrEqualValue(_startOfDay(start)) &
            expense.date.isSmallerOrEqualValue(_endOfDay(end)),
      );
    return _toEntities(await query.get());
  }

  /// Expense rows as dashboard entities, with their categories, in order.
  Future<List<RecentExpenseEntity>> _toEntities(List<Expense> expenses) async {
    if (expenses.isEmpty) return [];

    final categoryIds = expenses.map((e) => e.categoryId).toSet();
    final categories = await (database.select(
      database.categories,
    )..where((cat) => cat.id.isIn(categoryIds))).get();

    final categoryMap = {for (var cat in categories) cat.id: cat};

    return expenses.map((expense) {
      final category = categoryMap[expense.categoryId];
      // `date` is stored at midnight and `time` holds the time of day (its own
      // date part can differ on imported rows), so take the day from one and
      // the clock time from the other. Passing `date` alone showed every
      // recent expense at 12:00 AM.
      final day = expense.date;
      final clock = expense.time;
      return RecentExpenseEntity(
        id: expense.id,
        amount: expense.amount,
        categoryId: expense.categoryId,
        categoryName: category?.name ?? 'Unknown',
        categoryIcon: category?.icon ?? 'help_outline',
        categoryColorHex: category?.colorHex ?? fallbackCategoryColorHex,
        note: expense.note,
        date: DateTime(day.year, day.month, day.day, clock.hour, clock.minute),
        createdAt: expense.createdAt,
        billId: expense.billId,
      );
    }).toList();
  }

  @override
  Future<Map<String, CommittedSpending>> getCommittedSpending({
    required List<BudgetEntity> budgets,
    required DateTime today,
  }) async {
    final todayStart = _startOfDay(today);
    final todayEnd = _endOfDay(today);
    final result = <String, CommittedSpending>{};
    for (final budget in budgets) {
      final start = _startOfDay(budget.startDate);
      final end = _endOfDay(budget.endDate);
      final periodTotal = await _committedSum(budget.id, start, end);
      // Today's bounds are whole days, so inside the period they are already
      // inside the period's bounds; outside it there is nothing to count.
      final todayInPeriod =
          !todayStart.isBefore(start) && !todayStart.isAfter(end);
      final todayTotal = todayInPeriod && periodTotal != 0
          ? await _committedSum(budget.id, todayStart, todayEnd)
          : 0.0;
      result[budget.id] = CommittedSpending(
        periodTotal: periodTotal,
        todayTotal: todayTotal,
      );
    }
    return result;
  }

  @override
  Future<Map<DateTime, double>> getDailyDiscretionarySpending({
    required String budgetId,
    required DateTime start,
    required DateTime end,
  }) async {
    final query = database.selectOnly(database.expenses)
      ..addColumns([database.expenses.date, database.expenses.amount])
      ..where(
        database.expenses.budgetId.equals(budgetId) &
            database.expenses.billId.isNull() &
            database.expenses.date.isBiggerOrEqualValue(_startOfDay(start)) &
            database.expenses.date.isSmallerOrEqualValue(_endOfDay(end)),
      );
    final rows = await query.get();
    // Grouped by calendar day here rather than in SQL: older rows can carry
    // a time of day in `date`, which would split one day into several.
    final byDay = <DateTime, double>{};
    for (final row in rows) {
      final date = row.read(database.expenses.date)!;
      final day = DateTime(date.year, date.month, date.day);
      byDay[day] = (byDay[day] ?? 0) + row.read(database.expenses.amount)!;
    }
    return byDay;
  }

  /// SUM of a budget's committed expenses (`bill_id` set) in [start, end],
  /// in SQL over `index_expenses_budget_date`.
  Future<double> _committedSum(
    String budgetId,
    DateTime start,
    DateTime end,
  ) async {
    final sum = database.expenses.amount.sum();
    final query = database.selectOnly(database.expenses)
      ..addColumns([sum])
      ..where(
        database.expenses.budgetId.equals(budgetId) &
            database.expenses.billId.isNotNull() &
            database.expenses.date.isBiggerOrEqualValue(start) &
            database.expenses.date.isSmallerOrEqualValue(end),
      );
    final row = await query.getSingle();
    return row.read(sum) ?? 0;
  }

  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  Future<BudgetEntity?> _getBudget(String id) async {
    final query = database.select(database.budgets)
      ..where((budget) => budget.id.equals(id));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return BudgetModel.toEntity(row);
  }
}
