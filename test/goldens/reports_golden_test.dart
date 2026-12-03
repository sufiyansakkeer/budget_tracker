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
import 'package:monivo/features/reports/presentation/bloc/reports_event.dart';
import 'package:monivo/features/reports/presentation/pages/reports_screen.dart';

import '../features/expenses/presentation/expense_test_fakes.dart';
import '../helpers/bill_ui_fakes.dart';
import 'golden_harness.dart';
import '../helpers/pay_later_fakes.dart';
import '../features/reports/presentation/reports_demo_fixture.dart';

void main() {
  // The C4 demo (docs/design/c4-spec.md §8), on fixed dates read through
  // the bloc's clock, so the image never changes with the calendar or the
  // time zone, and it can be set beside the mockup
  // (design-artifacts/monivo-final/audit-out/c4/reports.png).
  late MemoryExpenseRepository expenses;
  late ListBudgetRepository budgets;

  setUp(() async {
    await getIt.reset();
    expenses = MemoryExpenseRepository();
    budgets = ListBudgetRepository([ReportsDemo.budget()], 'december');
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

  testWidgets('reports', (tester) async {
    final reports = ReportsBloc(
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
      budgetDays: (_, _) async => ReportsDemo.budgetDays(),
      clock: () => ReportsDemo.now,
    );
    addTearDown(reports.close);
    reports.add(const ReportsBudgetPeriodSelected());
    await expectGoldenMatrix(
      tester,
      'reports',
      BlocProvider<ReportsBloc>.value(
        value: reports,
        child: const ReportsScreen(),
      ),
      size: const Size(360, 3200),
    );
  }, skip: goldenSkip);
}
