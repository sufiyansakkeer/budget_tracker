import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/reports/data/repository/reports_repository_impl.dart';
import 'package:monivo/features/reports/domain/entities/report_data.dart';
import 'package:monivo/features/reports/domain/entities/report_failure.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';

import '../../../../helpers/bill_ui_fakes.dart';
import '../../../expenses/presentation/expense_test_fakes.dart';

/// Budgets whose list can be made to fail, while the active budget still
/// reads: only the lookup of the previous budget breaks.
class _FlakyBudgetList extends ListBudgetRepository {
  _FlakyBudgetList(super.budgets, super.activeId);

  bool failList = false;

  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async {
    if (failList) throw Exception('budgets unavailable');
    return super.getAllBudgets(options: options);
  }
}

BudgetEntity _budget(
  String id,
  DateTime start,
  DateTime end, {
  String currency = 'INR',
}) => BudgetEntity(
  id: id,
  name: id,
  monthlyAmount: 30000,
  remainingAmount: 30000,
  currency: currency,
  startDate: start,
  endDate: end,
  createdAt: start,
  updatedAt: start,
);

ExpenseEntity _spent(
  String id,
  String budgetId,
  double amount,
  String category,
  DateTime day,
) {
  final at = DateTime(day.year, day.month, day.day, 12);
  return ExpenseEntity(
    id: id,
    budgetId: budgetId,
    amount: amount,
    categoryId: category,
    date: DateTime(day.year, day.month, day.day),
    time: at,
    createdAt: at,
    updatedAt: at,
  );
}

/// Expenses whose reads for one budget can be made to fail.
class _FlakyExpenses extends MemoryExpenseRepository {
  String? failFor;

  @override
  Future<List<ExpenseEntity>> getExpenses({
    String? budgetId,
    DateTime? from,
    DateTime? to,
  }) {
    if (budgetId != null && budgetId == failFor) {
      throw Exception('disk busy');
    }
    return super.getExpenses(budgetId: budgetId, from: from, to: to);
  }
}

void main() {
  // This budget: December, 1–30 Dec; today 9 Dec, so the report covers
  // 1 – 9 Dec (N = 9 days, today included).
  final december = _budget(
    'december',
    DateTime(2026, 12, 1),
    DateTime(2026, 12, 30),
  );
  final now = DateTime(2026, 12, 9, 10);

  late _FlakyExpenses expenses;
  late _FlakyBudgetList budgets;

  GetReportDataUseCase useCase() => GetReportDataUseCase(
    repository: ReportsRepositoryImpl(
      getExpensesUseCase: GetExpensesUseCase(repository: expenses),
      getCategoriesUseCase: GetCategoriesUseCase(repository: expenses),
      filterExpensesUseCase: const FilterExpensesUseCase(),
      budgetRepository: budgets,
    ),
    analyticsService: AnalyticsService(clock: () => now),
  );

  /// "This budget": December from its start to today.
  Future<ReportData> thisBudget() async {
    final result = await useCase()(
      period: ReportPeriod.custom,
      customStart: DateTime(2026, 12, 1),
      customEnd: DateTime(2026, 12, 9),
      referenceDate: now,
      budget: december,
    );
    expect(result, isA<ReportSuccess>());
    return (result as ReportSuccess).data;
  }

  double previousOf(ReportData data, String category) => data.categoryComparison
      .firstWhere((c) => c.categoryId == category)
      .previousAmount;

  void expectNoComparison(ReportData data) {
    expect(data.trend.hasPreviousPeriod, isFalse);
    expect(data.categoryComparison.every((c) => c.previousAmount == 0), isTrue);
    expect(data.comparisonStart, isNull);
    expect(data.comparisonEnd, isNull);
  }

  setUp(() {
    expenses = _FlakyExpenses();
    for (final e in [
      _spent('d1', 'december', 1930, 'grocery', DateTime(2026, 12, 2)),
      _spent('d2', 'december', 580, 'shopping', DateTime(2026, 12, 5)),
      _spent('d3', 'december', 340, 'health', DateTime(2026, 12, 8)),
    ]) {
      expenses.store[e.id] = e;
    }
  });

  group('"This budget" compares with the start of the previous budget', () {
    test('same currency: the first 9 days of November, from that budget '
        'only', () async {
      final november = _budget(
        'november',
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
      );
      // Another budget in the same currency, running alongside November
      // but ending sooner: never pooled.
      final side = _budget(
        'side',
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 20),
      );
      budgets = _FlakyBudgetList([december, november, side], 'december');
      for (final e in [
        _spent('n1', 'november', 2150, 'grocery', DateTime(2026, 11, 1)),
        _spent('n2', 'november', 940, 'shopping', DateTime(2026, 11, 9)),
        _spent('n3', 'november', 210, 'health', DateTime(2026, 11, 4)),
        // Day 10 of November: past the 9 days.
        _spent('n4', 'november', 5000, 'grocery', DateTime(2026, 11, 10)),
        // Another budget's spending in the same days.
        _spent('s1', 'side', 700, 'grocery', DateTime(2026, 11, 3)),
        // December's own stray spending before its start.
        _spent('x1', 'december', 400, 'health', DateTime(2026, 11, 28)),
      ]) {
        expenses.store[e.id] = e;
      }

      final data = await thisBudget();

      expect(data.comparisonStart, DateTime(2026, 11, 1));
      expect(data.comparisonEnd, DateTime(2026, 11, 9));
      expect(data.trend.hasPreviousPeriod, isTrue);
      expect(data.previousClamped, isFalse);
      expect(previousOf(data, 'grocery'), 2150);
      expect(previousOf(data, 'shopping'), 940);
      expect(previousOf(data, 'health'), 210);
      // This budget's own figures are unchanged.
      expect(data.overview.totalSpending, 2850);
      expect(data.filteredExpenses.map((e) => e.id).toSet(), {
        'd1',
        'd2',
        'd3',
      });
    });

    test('no previous budget: no comparison', () async {
      budgets = _FlakyBudgetList([december], 'december');
      // Stray spending of this budget before its start is not a budget.
      expenses.store['x1'] = _spent(
        'x1',
        'december',
        400,
        'health',
        DateTime(2026, 11, 28),
      );

      final data = await thisBudget();

      expectNoComparison(data);
      expect(data.overview.totalSpending, 2850);
    });

    test('the only earlier budget is in another currency: no '
        'comparison', () async {
      final dollars = _budget(
        'dollars',
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        currency: 'USD',
      );
      budgets = _FlakyBudgetList([december, dollars], 'december');
      expenses.store['u1'] = _spent(
        'u1',
        'dollars',
        90,
        'grocery',
        DateTime(2026, 11, 2),
      );

      expectNoComparison(await thisBudget());
    });

    test('a later budget in another currency is skipped for the most recent '
        'one in the same currency', () async {
      final october = _budget(
        'october',
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 31),
      );
      final dollars = _budget(
        'dollars',
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        currency: 'USD',
      );
      final september = _budget(
        'september',
        DateTime(2026, 9, 1),
        DateTime(2026, 9, 30),
      );
      budgets = _FlakyBudgetList([
        december,
        september,
        dollars,
        october,
      ], 'december');
      for (final e in [
        _spent('o1', 'october', 1200, 'grocery', DateTime(2026, 10, 3)),
        _spent('u1', 'dollars', 90, 'grocery', DateTime(2026, 11, 2)),
        _spent('p1', 'september', 800, 'grocery', DateTime(2026, 9, 3)),
      ]) {
        expenses.store[e.id] = e;
      }

      final data = await thisBudget();

      expect(data.comparisonStart, DateTime(2026, 10, 1));
      expect(data.comparisonEnd, DateTime(2026, 10, 9));
      expect(previousOf(data, 'grocery'), 1200);
    });

    test('a budget that ends on or after this one starts is not '
        'previous', () async {
      final overlapping = _budget(
        'overlapping',
        DateTime(2026, 11, 15),
        DateTime(2026, 12, 1),
      );
      budgets = _FlakyBudgetList([december, overlapping], 'december');
      expenses.store['o1'] = _spent(
        'o1',
        'overlapping',
        500,
        'grocery',
        DateTime(2026, 11, 16),
      );

      expectNoComparison(await thisBudget());
    });

    test('a previous budget shorter than this report: the window stops at '
        'its end', () async {
      final short = _budget(
        'short',
        DateTime(2026, 11, 24),
        DateTime(2026, 11, 28),
      );
      budgets = _FlakyBudgetList([december, short], 'december');
      for (final e in [
        _spent('s1', 'short', 600, 'grocery', DateTime(2026, 11, 24)),
        _spent('s2', 'short', 300, 'grocery', DateTime(2026, 11, 28)),
      ]) {
        expenses.store[e.id] = e;
      }

      final data = await thisBudget();

      expect(data.comparisonStart, DateTime(2026, 11, 24));
      expect(data.comparisonEnd, DateTime(2026, 11, 28));
      expect(previousOf(data, 'grocery'), 900);
      // 5 days against 9: said where the comparison is named.
      expect(data.previousClamped, isTrue);
    });

    test('the previous budget cannot be read: the report loads without a '
        'comparison', () async {
      final november = _budget(
        'november',
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
      );
      budgets = _FlakyBudgetList([december, november], 'december')
        ..failList = true;
      expenses.store['n1'] = _spent(
        'n1',
        'november',
        2150,
        'grocery',
        DateTime(2026, 11, 1),
      );

      final data = await thisBudget();

      expectNoComparison(data);
      expect(data.overview.totalSpending, 2850);
    });
  });

  group('"This budget" (continued)', () {
    test("the previous budget's expenses cannot be read: the report loads "
        'without a comparison', () async {
      final november = _budget(
        'november',
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
      );
      budgets = _FlakyBudgetList([december, november], 'december');
      expenses
        ..store['n1'] = _spent(
          'n1',
          'november',
          2150,
          'grocery',
          DateTime(2026, 11, 1),
        )
        ..failFor = 'november';

      final data = await thisBudget();

      expectNoComparison(data);
      expect(data.overview.totalSpending, 2850);
    });

    test('two earlier budgets ending and starting on the same days: the '
        'choice does not depend on their order', () async {
      final a = _budget('a', DateTime(2026, 11, 1), DateTime(2026, 11, 30));
      final b = _budget('b', DateTime(2026, 11, 1), DateTime(2026, 11, 30));
      for (final e in [
        _spent('a1', 'a', 100, 'grocery', DateTime(2026, 11, 2)),
        _spent('b1', 'b', 700, 'grocery', DateTime(2026, 11, 2)),
      ]) {
        expenses.store[e.id] = e;
      }

      budgets = _FlakyBudgetList([december, b, a], 'december');
      final first = previousOf(await thisBudget(), 'grocery');
      budgets = _FlakyBudgetList([december, a, b], 'december');
      final second = previousOf(await thisBudget(), 'grocery');

      // The higher id wins the tie: "b".
      expect(first, 700);
      expect(second, 700);
    });
  });

  test('other periods keep comparing with the days just before', () async {
    final november = _budget(
      'november',
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 30),
    );
    budgets = _FlakyBudgetList([december, november], 'december');
    for (final e in [
      _spent('n1', 'november', 2150, 'grocery', DateTime(2026, 11, 1)),
      // The active budget's own spending in the 9 days before.
      _spent('x1', 'december', 400, 'grocery', DateTime(2026, 11, 28)),
    ]) {
      expenses.store[e.id] = e;
    }

    final result = await useCase()(
      period: ReportPeriod.custom,
      customStart: DateTime(2026, 12, 1),
      customEnd: DateTime(2026, 12, 9),
      referenceDate: now,
    );
    final data = (result as ReportSuccess).data;

    expect(data.comparisonStart, isNull);
    expect(data.comparisonEnd, isNull);
    expect(data.previousStart, DateTime(2026, 11, 22));
    expect(data.previousEnd, DateTime(2026, 11, 30));
    expect(previousOf(data, 'grocery'), 400);
  });
}
