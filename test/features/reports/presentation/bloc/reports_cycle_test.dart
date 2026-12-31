import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/reports/data/repository/reports_repository_impl.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_budgets.dart';
import 'package:monivo/features/reports/domain/services/report_insight_generator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_event.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_state.dart';

import '../../../expenses/presentation/expense_test_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../reports_demo_fixture.dart';

/// Reports follow the budgets (spec §3.4): the periods side by side, the
/// opening rule, an ended budget's own expenses and its comparison with
/// the whole budget before, and calendar stretches over the budgets they
/// touch.
void main() {
  late MemoryExpenseRepository expenses;

  ReportsBloc bloc(
    ListBudgetRepository budgets, {
    required DateTime now,
    required Future<ReportBudgetDays?> Function(String id) days,
  }) => ReportsBloc(
    getReportDataUseCase: GetReportDataUseCase(
      repository: ReportsRepositoryImpl(
        getExpensesUseCase: GetExpensesUseCase(repository: expenses),
        getCategoriesUseCase: GetCategoriesUseCase(repository: expenses),
        filterExpensesUseCase: const FilterExpensesUseCase(),
        budgetRepository: budgets,
      ),
      analyticsService: const AnalyticsService(),
    ),
    insightGenerator: const ReportInsightGenerator(),
    budgetRepository: budgets,
    budgetDays: (id, _) => days(id),
    clock: () => now,
  );

  /// The next loaded report; [budget]'s when given (the days it is set
  /// beside land in a later state).
  Future<ReportsState> loaded(ReportsBloc reports, {String? budget}) =>
      reports.stream.firstWhere(
        (s) =>
            s.status == ReportsStatus.loaded &&
            (budget == null || s.budget?.id == budget),
      );

  setUp(() => expenses = MemoryExpenseRepository());

  group('ReportBudgets', () {
    test('the budget before is the latest one in the currency that ended '
        'before the active one started; a budget beside it is not', () {
      final all = ReportsDemo.endedBudgets();
      final december = all.first;
      expect(ReportBudgets.previous(december, all)?.id, 'november');
      expect(ReportBudgets.before(december, all).map((b) => b.id), [
        'november',
        'october',
      ]);
    });

    test('a new budget opens on the one that ended for its first 3 days', () {
      final all = ReportsDemo.endedBudgets();
      final december = all.first;
      for (final day in [1, 2, 3]) {
        expect(
          ReportBudgets.openOn(december, all, DateTime(2026, 12, day, 9))?.id,
          'november',
          reason: 'day $day',
        );
      }
      expect(ReportBudgets.openOn(december, all, DateTime(2026, 12, 4)), null);
    });
  });

  test('the morning after, Reports opens on the ended budget, with its own '
      'expenses compared with the whole budget before', () async {
    for (final e in ReportsDemo.endedExpenses()) {
      expenses.store[e.id] = e;
    }
    final reports = bloc(
      ListBudgetRepository(ReportsDemo.endedBudgets(), 'december'),
      now: ReportsDemo.dayOne,
      days: (id) async => id == 'november'
          ? ReportsDemo.novemberBudgetDays()
          : ReportsDemo.decemberDayOne(),
    );
    addTearDown(reports.close);
    final done = loaded(reports);
    reports.add(const ReportsLoad(followBudget: true));
    final state = await done;

    expect(state.followsBudget, isTrue);
    expect(state.budget?.id, 'november');
    expect(state.pageKind, ReportPageKind.ended);
    expect(state.previousBudget?.id, 'november');
    expect(state.earlierBudgets.map((b) => b.id), ['october']);
    expect(state.otherBudgets.map((b) => b.id), ['personal']);
    expect(state.activeDays?.safeToSpend?.budgetId, 'december');
    expect(state.data!.overview.totalSpending, 26760);
    expect(state.data!.comparisonName, 'October');
    expect(state.data!.range.end, DateTime(2026, 11, 30));
  });

  test('picking the running budget follows it; picking the ended one goes '
      'back', () async {
    for (final e in ReportsDemo.expenses()) {
      expenses.store[e.id] = e;
    }
    final reports = bloc(
      ListBudgetRepository(ReportsDemo.budgets(), 'december'),
      now: ReportsDemo.now,
      days: (_) async => ReportsDemo.budgetDays(),
    );
    addTearDown(reports.close);
    var done = loaded(reports);
    reports.add(const ReportsLoad(followBudget: true));
    var state = await done;
    expect(state.budget?.id, 'december');
    expect(state.pageKind, ReportPageKind.running);

    done = loaded(reports, budget: 'november');
    reports.add(const ReportsBudgetPeriodSelected(budgetId: 'november'));
    state = await done;
    expect(state.budget?.id, 'november');
    expect(state.followedBudgetId, 'november');

    done = loaded(reports, budget: 'december');
    reports.add(const ReportsBudgetPeriodSelected());
    state = await done;
    expect(state.budget?.id, 'december');
    expect(state.followedBudgetId, isNull);
  });

  test('the last 30 days count both budgets, never the one beside', () async {
    for (final e in ReportsDemo.expenses()) {
      expenses.store[e.id] = e;
    }
    // Personal's own spending, inside the 30 days.
    final extra = ReportsDemo.expenses().first;
    expenses.store['p1'] = extra.copyWith(id: 'p1', budgetId: 'personal');
    final reports = bloc(
      ListBudgetRepository(ReportsDemo.budgets(), 'december'),
      now: ReportsDemo.now,
      days: (_) async => ReportsDemo.budgetDays(),
    );
    addTearDown(reports.close);
    final range = reports.rangeOf(ReportPeriod.last30Days);
    expect(range.start, DateTime(2026, 11, 10));
    expect(range.end, DateTime(2026, 12, 9));
    // December's ₹6,000 and November's ₹3,000 on 10 Nov.
    expect(await reports.spentIn(ReportPeriod.last30Days), 9000);
  });
}
