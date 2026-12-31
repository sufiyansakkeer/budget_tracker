import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/reports/data/repository/reports_repository_impl.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_insight_generator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/presentation/pages/reports_screen.dart';
import 'package:monivo/l10n/l10n.dart';

import '../../../helpers/bill_ui_fakes.dart';
import '../../expenses/presentation/expense_test_fakes.dart';
import 'reports_demo_fixture.dart';

/// Reports on Wed 9 Dec with two budgets that share a chart: November,
/// ended, and December, running. Each budget's days are its own.
class TwoBudgets {
  final MemoryExpenseRepository expenses = MemoryExpenseRepository();
  late final ListBudgetRepository budgets;

  /// The budgets whose days were asked for, in order.
  final List<String> daysRead = [];

  /// Holds the reading of a budget's days until it completes.
  final Map<String, Completer<void>> holdDays = {};

  /// Budgets whose days can't be read.
  final Set<String> unreadable = {};

  /// Days to return instead of the demo's.
  final Map<String, ReportBudgetDays> days = {};

  TwoBudgets({List<BudgetEntity>? all, List<ExpenseEntity>? spent}) {
    budgets = ListBudgetRepository(
      all ??
          [
            ReportsDemo.budget(),
            ReportsDemo.november(),
            ReportsDemo.october(),
            ReportsDemo.personal(),
          ],
      'december',
    );
    for (final e in spent ?? defaultExpenses()) {
      expenses.store[e.id] = e;
    }
  }

  /// December's to date, all of November's on the days its chart shows
  /// ([novemberExpenses]), and October's.
  static List<ExpenseEntity> defaultExpenses() => [
    for (final e in ReportsDemo.expenses())
      if (e.budgetId == 'december') e,
    ...novemberExpenses(),
    for (final e in ReportsDemo.endedExpenses())
      if (e.budgetId == 'october') e,
  ];

  /// November by day and by category at once: each day adds up to
  /// [ReportsDemo.novemberDays], each category to its total in
  /// [ReportsDemo.endedExpenses], and the bills set aside are paid on the
  /// 15th and the 20th. ₹26,760 in all, ₹6,780 of it in 1 – 9 Nov.
  static List<ExpenseEntity> novemberExpenses() {
    final totals = {
      for (final e in ReportsDemo.endedExpenses())
        if (e.budgetId == 'november' && e.categoryId != 'bills')
          e.categoryId: e.amount,
    };
    final left = {...totals};
    final result = <ExpenseEntity>[];
    void add(String category, int day, double amount) {
      final at = DateTime(2026, 11, day, 12);
      result.add(
        ExpenseEntity(
          id: 'nov_${result.length}',
          budgetId: 'november',
          amount: amount,
          categoryId: category,
          date: DateTime(2026, 11, day),
          time: at,
          createdAt: at,
          updatedAt: at,
        ),
      );
    }

    for (final (i, spent) in ReportsDemo.novemberDays.indexed) {
      var rest = spent;
      while (rest > 0) {
        // The category with the most of its total still to come.
        final next = left.entries.reduce(
          (a, b) => b.value / totals[b.key]! > a.value / totals[a.key]! ? b : a,
        );
        final amount = rest < next.value ? rest : next.value;
        add(next.key, i + 1, amount);
        left[next.key] = next.value - amount;
        rest -= amount;
      }
    }
    add('bills', 15, 1720);
    add('bills', 20, 350);
    return result;
  }

  Future<ReportBudgetDays?> _days(String id, DateTime _) async {
    daysRead.add(id);
    await holdDays[id]?.future;
    if (unreadable.contains(id)) throw Exception('disk busy');
    if (days[id] case final own?) return own;
    return switch (id) {
      'december' => ReportsDemo.budgetDays(),
      'november' => ReportsDemo.novemberBudgetDays(),
      _ => null,
    };
  }

  ReportsBloc bloc() => ReportsBloc(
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
    budgetDays: _days,
    clock: () => ReportsDemo.now,
  );

  /// The page as it opens, at rest.
  Future<ReportsBloc> open(
    WidgetTester tester, {
    Size size = const Size(360, 2600),
    double textScale = 1,
    bool reduced = false,
    bool dark = false,
    Locale locale = const Locale('en'),
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => L10n.current = L10n.english);
    final reports = bloc();
    addTearDown(reports.close);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: L10n.delegates,
        supportedLocales: L10n.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduced,
          ),
          child: L10nScope(child: child!),
        ),
        home: BlocProvider<ReportsBloc>.value(
          value: reports,
          child: const ReportsScreen(),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    return reports;
  }
}
