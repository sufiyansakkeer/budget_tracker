@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/reports/data/repository/reports_repository_impl.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_insight_generator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';
import 'package:monivo/features/reports/presentation/pages/reports_screen.dart';

import '../features/expenses/presentation/expense_test_fakes.dart';
import '../helpers/bill_ui_fakes.dart';
import 'golden_harness.dart';
import '../helpers/pay_later_fakes.dart';
import '../features/reports/presentation/reports_demo_fixture.dart';
import '../features/reports/presentation/two_budgets_harness.dart';

void main() {
  // The demo (docs/design/design-spec.md §8), on fixed dates read through
  // the bloc's clock, so the image never changes with the calendar or the
  // time zone, and it can be set beside the mockup.
  late MemoryExpenseRepository expenses;
  late ListBudgetRepository budgets;

  setUp(() async {
    await getIt.reset();
    expenses = MemoryExpenseRepository();
    budgets = ListBudgetRepository(ReportsDemo.budgets(), 'december');
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: budgets,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    for (final e in ReportsDemo.expenses()) {
      expenses.store[e.id] = e;
    }
  });
  tearDown(() => getIt.reset());

  ReportsBloc bloc({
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

  // December running, Wed 9 Dec: the money so far, Day by day, Where it
  // went.
  testWidgets('reports', (tester) async {
    final reports = bloc(
      now: ReportsDemo.now,
      days: (_) async => ReportsDemo.budgetDays(),
    );
    addTearDown(reports.close);
    await expectGoldenMatrix(
      tester,
      'reports',
      BlocProvider<ReportsBloc>.value(
        value: reports,
        child: const ReportsScreen(),
      ),
      size: const Size(360, 2000),
    );
  }, skip: goldenSkip);

  // The same day with November's own days read too: December in front,
  // November the grey line behind it, on one day axis.
  testWidgets('reports_two_budgets', (tester) async {
    budgets = ListBudgetRepository(ReportsDemo.endedBudgets(), 'december');
    expenses.store.clear();
    for (final e in TwoBudgets.defaultExpenses()) {
      expenses.store[e.id] = e;
    }
    final reports = bloc(
      now: ReportsDemo.now,
      days: (id) async => id == 'november'
          ? ReportsDemo.novemberBudgetDays()
          : ReportsDemo.budgetDays(),
    );
    addTearDown(reports.close);
    await expectGoldenMatrix(
      tester,
      'reports_two_budgets',
      BlocProvider<ReportsBloc>.value(
        value: reports,
        child: const ReportsScreen(),
      ),
      size: const Size(360, 2000),
    );
  }, skip: goldenSkip);

  // Tue 1 Dec, the morning after: Reports opens on November, its outcome
  // first, the days it went over, Where it went, the hand-over.
  testWidgets('reports_ended', (tester) async {
    budgets = ListBudgetRepository(ReportsDemo.endedBudgets(), 'december');
    expenses.store.clear();
    for (final e in ReportsDemo.endedExpenses()) {
      expenses.store[e.id] = e;
    }
    final reports = bloc(
      now: ReportsDemo.dayOne,
      days: (id) async => id == 'november'
          ? ReportsDemo.novemberBudgetDays()
          : ReportsDemo.decemberDayOne(),
    );
    addTearDown(reports.close);
    await expectGoldenMatrix(
      tester,
      'reports_ended',
      BlocProvider<ReportsBloc>.value(
        value: reports,
        child: const ReportsScreen(),
      ),
      size: const Size(360, 1700),
    );
  }, skip: goldenSkip);
}
