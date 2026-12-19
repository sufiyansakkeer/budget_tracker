@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/reports/data/repository/reports_repository_impl.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_insight_generator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/presentation/pages/reports_screen.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/expenses/presentation/expense_test_fakes.dart';
import '../features/reports/presentation/reports_demo_fixture.dart';
import '../helpers/bill_ui_fakes.dart';
import '../helpers/pay_later_fakes.dart';
import 'golden_harness.dart';

/// Reports in Arabic (right to left): December running on Wed 9 Dec, as
/// `reports` in reports_golden_test.dart draws it in English. Day by day's
/// chart runs right to left (1 Dec at the right), its amounts and digits
/// left to right; the table and the bars fill from the right.
void main() {
  setUp(() async {
    await getIt.reset();
  });
  tearDown(() async {
    L10n.current = L10n.english;
    await getIt.reset();
  });

  testWidgets('reports in ar', (tester) async {
    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 1500) * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      await getIt.reset();
      final expenses = MemoryExpenseRepository();
      final budgets = ListBudgetRepository(ReportsDemo.budgets(), 'december');
      getIt.registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: budgets,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      );
      for (final e in ReportsDemo.expenses()) {
        expenses.store[e.id] = e;
      }
      final bloc = ReportsBloc(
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
      addTearDown(bloc.close);
      // Clear the last tree first: its L10nScope resets L10n.current to
      // English when disposed, which would land after the new one set
      // Arabic (the report's data arrives after the first frame).
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey('ar-${brightness.name}'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: brightness == Brightness.light
                ? AppTheme.lightTheme
                : AppTheme.darkTheme,
            locale: const Locale('ar'),
            localizationsDelegates: L10n.delegates,
            supportedLocales: L10n.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: L10nScope(child: child!),
            ),
            home: BlocProvider<ReportsBloc>.value(
              value: bloc,
              child: const ReportsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/reports_ar.${brightness.name}.png'),
      );
    }
  }, skip: goldenSkip);
}
