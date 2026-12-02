import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/dashboard/data/datasource/dashboard_local_datasource_impl.dart';
import 'package:monivo/features/dashboard/data/repository/dashboard_repository_impl.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_today_expenses_usecase.dart';

import '../../../../helpers/in_memory_database.dart';

/// Home's today list: every expense of one budget on one calendar day,
/// oldest first, with no limit (the recent-expenses read stops at 5).
void main() {
  late AppDatabase db;
  late GetTodayExpensesUseCase useCase;

  final day = DateTime(2026, 12, 9);

  setUp(() async {
    db = await createInMemoryDatabase();
    useCase = GetTodayExpensesUseCase(
      repository: DashboardRepositoryImpl(
        localDataSource: DashboardLocalDataSourceImpl(database: db),
      ),
    );
    for (final id in ['dec', 'personal']) {
      await db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: id,
              name: id,
              monthlyAmount: 30000,
              remainingAmount: 30000,
              currency: 'INR',
              startDate: DateTime(2026, 12, 1),
              endDate: DateTime(2026, 12, 30),
            ),
          );
    }
  });

  tearDown(() => db.close());

  Future<void> addExpense(
    String id, {
    String budgetId = 'dec',
    required DateTime date,
    required int hour,
    int minute = 0,
    double amount = 10,
    String? billId,
  }) => db
      .into(db.expenses)
      .insert(
        ExpensesCompanion.insert(
          id: id,
          budgetId: budgetId,
          amount: amount,
          categoryId: 'food',
          date: DateTime(date.year, date.month, date.day),
          time: Value(DateTime(date.year, date.month, date.day, hour, minute)),
          createdAt: Value(DateTime(2026, 12, 9, 22)),
          billId: Value(billId),
        ),
      );

  test('returns_every_expense_today_oldest_first', () async {
    // Inserted out of order: 12 rows, more than the recent list's limit.
    const hours = [13, 9, 8, 20, 11, 7, 18, 15, 10, 22, 6, 16];
    for (final (i, hour) in hours.indexed) {
      await addExpense('e$i', date: day, hour: hour, amount: i + 1.0);
    }

    final result = await useCase(budgetId: 'dec', day: day);

    expect(result, hasLength(12));
    expect(result.map((e) => e.date.hour).toList(), [
      6,
      7,
      8,
      9,
      10,
      11,
      13,
      15,
      16,
      18,
      20,
      22,
    ]);
    // The day comes from `date`, the clock time from `time`.
    expect(result.first.date, DateTime(2026, 12, 9, 6));
  });

  test('excludes_other_budgets_and_days', () async {
    await addExpense('today', date: day, hour: 9);
    await addExpense('yesterday-late', date: DateTime(2026, 12, 8), hour: 23);
    await addExpense('tomorrow-early', date: DateTime(2026, 12, 10), hour: 0);
    await addExpense('other-budget', budgetId: 'personal', date: day, hour: 9);

    final result = await useCase(budgetId: 'dec', day: day);

    expect(result.map((e) => e.id), ['today']);
  });

  test('a time of day passed with the day is ignored', () async {
    await addExpense('morning', date: day, hour: 8);

    final result = await useCase(
      budgetId: 'dec',
      day: DateTime(2026, 12, 9, 23, 30),
    );

    expect(result.map((e) => e.id), ['morning']);
  });

  test('carries the bill id of a bill payment', () async {
    await addExpense('lunch', date: day, hour: 13);
    await addExpense('power', date: day, hour: 9, billId: 'electricity');

    final result = await useCase(budgetId: 'dec', day: day);

    expect(
      {for (final e in result) e.id: e.billId},
      {'power': 'electricity', 'lunch': null},
    );
  });
}
