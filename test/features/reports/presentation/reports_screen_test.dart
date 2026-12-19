import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';
import 'package:monivo/features/reports/domain/entities/report_pdf_content.dart';
import 'package:monivo/features/reports/presentation/widgets/daily_columns_chart.dart';
import 'package:monivo/features/reports/presentation/widgets/report_copy.dart';
import 'package:monivo/features/reports/presentation/widgets/report_pdf.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_track.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';
import 'package:monivo/features/reports/data/repository/reports_repository_impl.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_insight_generator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_event.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_state.dart';
import 'package:monivo/features/reports/presentation/pages/reports_screen.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_chart.dart';
import 'package:monivo/features/reports/presentation/widgets/report_cycle.dart';
import 'package:monivo/features/reports/presentation/widgets/report_headline.dart';

import '../../../helpers/bill_ui_fakes.dart';
import '../../expenses/presentation/expense_test_fakes.dart';
import '../../../helpers/pay_later_fakes.dart';
import 'reports_demo_fixture.dart';

/// Expenses whose reads can be made to fail.
class _FlakyExpenses extends MemoryExpenseRepository {
  bool failReads = false;

  @override
  Future<List<ExpenseEntity>> getExpenses({
    String? budgetId,
    DateTime? from,
    DateTime? to,
  }) {
    if (failReads) throw Exception('disk busy');
    return super.getExpenses(budgetId: budgetId, from: from, to: to);
  }
}

final _today = DateTime(2026, 10, 9, 10);

BudgetEntity _household() => BudgetEntity(
  id: 'household',
  name: 'Household',
  monthlyAmount: 60000,
  remainingAmount: 60000,
  currency: 'INR',
  startDate: DateTime(2026, 10, 1),
  endDate: DateTime(2026, 10, 31),
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

ExpenseEntity _spent(
  String id,
  double amount,
  String categoryId,
  DateTime day, {
  String? note,
}) {
  final at = DateTime(day.year, day.month, day.day, 12);
  return ExpenseEntity(
    id: id,
    budgetId: 'household',
    amount: amount,
    categoryId: categoryId,
    note: note,
    date: DateTime(day.year, day.month, day.day),
    time: at,
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  late _FlakyExpenses expenses;
  late ListBudgetRepository budgets;

  setUp(() async {
    await getIt.reset();
    expenses = _FlakyExpenses();
    budgets = ListBudgetRepository([_household()], 'household');
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: budgets,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    // This budget (1–9 Oct): 9,000 across categories; the 9 days before
    // (22–30 Sep): 6,000, so this period is 50% more.
    for (final e in [
      _spent('a', 4000, 'food', DateTime(2026, 10, 3), note: 'Groceries run'),
      _spent('b', 2500, 'fuel', DateTime(2026, 10, 4)),
      _spent('c', 1500, 'food', DateTime(2026, 10, 6), note: 'Dinner out'),
      _spent('d', 1000, 'travel', DateTime(2026, 10, 8)),
      _spent('p1', 3000, 'food', DateTime(2026, 9, 25)),
      _spent('p2', 3000, 'fuel', DateTime(2026, 9, 28)),
    ]) {
      expenses.store[e.id] = e;
    }
  });
  tearDown(() => getIt.reset());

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
    clock: () => _today,
  );

  /// Pumps Reports as it opens (on the active budget), then shows
  /// [period] when given, as "Other dates" would.
  Future<ReportsBloc> pump(
    WidgetTester tester, {
    Size size = const Size(400, 2200),
    double textScale = 1,
    ReportPeriod? period,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final reports = bloc();
    addTearDown(reports.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: BlocProvider<ReportsBloc>.value(
            value: reports,
            child: const ReportsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (period != null) {
      reports.add(ReportsPeriodChanged(period));
      await tester.pumpAndSettle();
    }
    return reports;
  }

  group('This Budget', () {
    test('reports the active budget from its start to today', () async {
      final reports = bloc();
      addTearDown(reports.close);
      reports.add(const ReportsBudgetPeriodSelected());
      final state = await reports.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );

      expect(state.followsBudget, isTrue);
      expect(state.budget?.id, 'household');
      expect(state.data!.range.start, DateTime(2026, 10, 1));
      expect(state.data!.range.end, DateTime(2026, 10, 9));
      expect(state.data!.overview.totalSpending, 9000);
    });

    test('choosing another period stops following the budget', () async {
      final reports = bloc();
      addTearDown(reports.close);
      reports.add(const ReportsBudgetPeriodSelected());
      await reports.stream.firstWhere((s) => s.status == ReportsStatus.loaded);
      reports.add(const ReportsPeriodChanged(ReportPeriod.lastWeek));
      final state = await reports.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );
      expect(state.followsBudget, isFalse);
      expect(state.budget, isNull);
      expect(state.period, ReportPeriod.lastWeek);
    });

    test('a refresh follows a switch to another budget', () async {
      final reports = bloc();
      addTearDown(reports.close);
      reports.add(const ReportsBudgetPeriodSelected());
      await reports.stream.firstWhere((s) => s.status == ReportsStatus.loaded);

      budgets.budgets.add(
        _household().copyWith(
          id: 'trip',
          name: 'Trip',
          startDate: DateTime(2026, 10, 5),
          endDate: DateTime(2026, 10, 7),
        ),
      );
      budgets.activeId = 'trip';
      reports.add(const ReportsRefresh());
      final state = await reports.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded && s.budget?.id == 'trip',
      );
      // An ended budget runs to its own end, not to today.
      expect(state.data!.range.start, DateTime(2026, 10, 5));
      expect(state.data!.range.end, DateTime(2026, 10, 7));
    });

    test('without an active budget it says so', () async {
      budgets.activeId = null;
      final reports = bloc();
      addTearDown(reports.close);
      reports.add(const ReportsBudgetPeriodSelected());
      final state = await reports.stream.firstWhere(
        (s) => s.status == ReportsStatus.error,
      );
      expect(state.errorMessage, ReportsBloc.noBudgetMessage);
      expect(state.followsBudget, isFalse);
    });

    test('a budget that cannot be read is not reported as missing', () async {
      budgets.throwOnRead = true;
      final reports = bloc();
      addTearDown(reports.close);
      reports.add(const ReportsBudgetPeriodSelected());
      final state = await reports.stream.firstWhere(
        (s) => s.status == ReportsStatus.error,
      );
      expect(state.errorMessage, ReportsBloc.budgetUnreadableMessage);
      // Still on "This Budget", so Retry reads the budget again.
      expect(state.followsBudget, isTrue);
    });
  });

  group('the budget periods (spec §3.4)', () {
    testWidgets('opens on the active budget, its period chosen; no period '
        'chips', (tester) async {
      final reports = await pump(tester);
      expect(reports.state.followsBudget, isTrue);
      expect(reports.state.budget?.id, 'household');
      expect(find.text('Household budget'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('reportCycle_household')),
        findsOneWidget,
      );
      final chips = tester.widget<ReportCycleChips>(
        find.byType(ReportCycleChips),
      );
      expect(chips.selected, 'household');
      expect(find.byKey(const Key('period_thisBudget')), findsNothing);
      expect(find.byKey(const Key('period_thisMonth')), findsNothing);
      expect(reports.state.data!.range.start, DateTime(2026, 10, 1));
    });

    testWidgets('one budget only: no switch offered', (tester) async {
      await pump(tester);
      expect(find.byKey(const ValueKey('reportsSwitchBudget')), findsNothing);
    });

    testWidgets('one other running budget: the link names what it does', (
      tester,
    ) async {
      budgets.budgets.add(
        _household().copyWith(id: 'personal', name: 'Personal'),
      );
      await pump(tester);
      expect(find.text('Make Personal active'), findsOneWidget);
    });
  });

  group('Other dates (spec §3.4)', () {
    testWidgets('This week, Last 30 days and Custom dates, each with its '
        'dates', (tester) async {
      final reports = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('reportsOtherDates')));
      await tester.pumpAndSettle();
      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Last 30 days'), findsOneWidget);
      expect(find.text('Custom dates…'), findsOneWidget);
      // Household is the first budget: nothing earlier to offer.
      expect(find.byKey(const ValueKey('otherDates_earlier')), findsNothing);
      // This week, Mon 5 – Fri 9 Oct: ₹2,500.
      expect(find.textContaining('₹2,500 spent'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('otherDates_week')));
      await tester.pumpAndSettle();
      expect(reports.state.followsBudget, isFalse);
      expect(reports.state.period, ReportPeriod.thisWeek);
      expect(find.text('Other dates: This week'), findsOneWidget);
      expect(find.text('₹2,500 spent, 5 – 9 Oct'), findsOneWidget);

      // Back to the budget from its period.
      await tester.tap(find.byKey(const ValueKey('reportCycle_household')));
      await tester.pumpAndSettle();
      expect(reports.state.followsBudget, isTrue);
      expect(find.text('Other dates'), findsOneWidget);
    });

    testWidgets('Custom dates opens the range picker', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey('reportsOtherDates')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('otherDates_custom')));
      await tester.pumpAndSettle();
      expect(find.text(ReportsScreen.customHelp), findsOneWidget);
    });
  });

  testWidgets('leads with the total, the average and the count', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('₹9,000 spent, 1 – 9 Oct'), findsOneWidget);
    // UX-027: the average says what it divides by. Without the engine's
    // days it is the report's own, over every day of the range.
    expect(
      find.text('Daily average ₹1,000 over 9 days, today included.'),
      findsOneWidget,
    );
    expect(find.text('4 expenses in Household.'), findsOneWidget);
    // Household is the first budget: nothing to compare with, even its
    // own spending dated before it started (22 – 30 Sep).
    expect(find.textContaining(' than 22 – 30 Sep'), findsNothing);
  });

  testWidgets('the extras are gone: one report, in the spec order', (
    tester,
  ) async {
    await pump(tester, size: const Size(400, 6000));
    for (final title in [
      'Share of spending',
      'Categories vs previous period',
      'Planned vs actual',
      'Weekly rhythm',
      'Spending by week',
    ]) {
      expect(find.text(title), findsNothing, reason: title);
    }
    expect(find.text('Where it went'), findsOneWidget);
  });

  testWidgets('R-07: a category lists its expenses in Activity rows', (
    tester,
  ) async {
    await pump(tester);

    double y(String id) =>
        tester.getTopLeft(find.byKey(ValueKey('rank_$id'))).dy;
    expect(y('food'), lessThan(y('fuel')));
    expect(y('fuel'), lessThan(y('travel')));

    await tester.tap(find.byKey(const ValueKey('rank_food')));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseHistoryItem), findsNWidgets(2));
    expect(find.text('Groceries run'), findsOneWidget);
    expect(find.text('Dinner out'), findsOneWidget);
  });

  testWidgets('R-09: Export is the one app-bar icon: CSV or PDF', (
    tester,
  ) async {
    await pump(tester, size: const Size(400, 6000));
    expect(find.byKey(const Key('reportsFilter')), findsNothing);
    expect(find.byKey(const Key('reportsMenu')), findsNothing);
    expect(find.text('Export CSV'), findsNothing);
    await tester.tap(find.byTooltip('Export CSV or PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Export CSV'), findsOneWidget);
    expect(find.text('Export PDF'), findsOneWidget);
  });

  testWidgets('R-11: a failed refresh keeps the last report with "Try '
      'again"', (tester) async {
    final reports = await pump(tester);

    expenses.failReads = true;
    reports.add(const ReportsRefresh());
    await tester.pumpAndSettle();
    expect(find.text("Couldn't update the report"), findsOneWidget);
    expect(find.byType(ReportHeadline), findsOneWidget);
    expect(find.textContaining('disk busy'), findsNothing);
    expect(find.text('Retry'), findsNothing);

    expenses.failReads = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't update the report"), findsNothing);
  });

  testWidgets('R-11: an empty stretch says what fills in', (tester) async {
    expenses.store.clear();
    await pump(tester, period: ReportPeriod.thisWeek);
    expect(find.text('No expenses in 5 – 9 Oct'), findsOneWidget);
    expect(
      find.text('Day by day and Where it went fill in as you add expenses.'),
      findsOneWidget,
    );
    expect(find.text('Add expense'), findsOneWidget);
  });

  testWidgets('UX-061: Reports meets tap target and labelling guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, size: const Size(400, 900));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('UX-054: at 200% text the headline lines wrap, never cut', (
    tester,
  ) async {
    await pump(tester, size: const Size(360, 4000), textScale: 2);
    final lines = find.descendant(
      of: find.byType(ReportHeadline),
      matching: find.byType(RichText),
    );
    expect(lines, findsWidgets);
    for (final e in lines.evaluate()) {
      final paragraph = e.renderObject! as RenderParagraph;
      expect(paragraph.didExceedMaxLines, isFalse);
    }
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
      await pump(tester, size: Size(width, 4000), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  group('UX-086: budget notices say what happened', () {
    testWidgets('no active budget: no budget periods, Reports opens on this '
        'month', (tester) async {
      budgets.activeId = null;
      final reports = await pump(tester);
      expect(find.byType(ReportCycleChips), findsNothing);
      expect(find.byType(ReportBudgetLine), findsNothing);
      expect(reports.state.followsBudget, isFalse);
      expect(reports.state.period, ReportPeriod.thisMonth);
      expect(find.text('Other dates: This month'), findsOneWidget);
    });

    testWidgets('the followed budget gone: its report is dropped for a '
        '"No active budget" state', (tester) async {
      final reports = await pump(tester);
      expect(find.byType(ReportHeadline), findsOneWidget);

      budgets.activeId = null;
      reports.add(const ReportsRefresh());
      await tester.pumpAndSettle();

      expect(find.text('No active budget'), findsOneWidget);
      expect(find.text('Choose a budget'), findsOneWidget);
      expect(find.byType(ReportHeadline), findsNothing);
      expect(find.text("Couldn't update the report"), findsNothing);
    });

    testWidgets('a budget that cannot be read says so over the last report', (
      tester,
    ) async {
      final reports = await pump(tester);
      budgets.throwOnRead = true;
      reports.add(const ReportsRefresh());
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load your budget"), findsOneWidget);
      expect(find.text("Couldn't update the report"), findsNothing);
      expect(find.byType(ReportHeadline), findsOneWidget);
    });

    testWidgets("a failed load after a budget switch does not show the old "
        "budget's report under the new name", (tester) async {
      final reports = await pump(tester, period: ReportPeriod.thisWeek);
      expect(find.textContaining('2 expenses'), findsOneWidget);

      budgets.budgets.add(_household().copyWith(id: 'trip', name: 'Trip'));
      budgets.activeId = 'trip';
      expenses.failReads = true;
      reports.add(const ReportsRefresh());
      await tester.pumpAndSettle();

      expect(find.text("Couldn't build this report"), findsOneWidget);
      expect(find.byType(ReportHeadline), findsNothing);
      expect(find.text("Couldn't update the report"), findsNothing);
    });
  });

  group('UX-089: export', () {
    testWidgets('nothing to export, no export button', (tester) async {
      expenses.store.clear();
      await pump(tester, period: ReportPeriod.thisWeek);
      expect(find.byTooltip('Export CSV or PDF'), findsNothing);
      expect(find.text('Export CSV'), findsNothing);
      expect(find.text('Export PDF'), findsNothing);
    });
  });

  group('a running budget (spec §3.4, the §8 demo)', () {
    late MemoryExpenseRepository demoExpenses;
    late ListBudgetRepository demoBudgets;

    setUp(() async {
      await getIt.reset();
      demoExpenses = MemoryExpenseRepository();
      demoBudgets = ListBudgetRepository(ReportsDemo.budgets(), 'december');
      getIt.registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: demoBudgets,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      );
      for (final e in ReportsDemo.expenses()) {
        demoExpenses.store[e.id] = e;
      }
    });

    Future<ReportsBloc> pumpDemo(
      WidgetTester tester, {
      Size size = const Size(360, 6000),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final reports = ReportsBloc(
        getReportDataUseCase: GetReportDataUseCase(
          repository: ReportsRepositoryImpl(
            getExpensesUseCase: GetExpensesUseCase(repository: demoExpenses),
            getCategoriesUseCase: GetCategoriesUseCase(
              repository: demoExpenses,
            ),
            filterExpensesUseCase: const FilterExpensesUseCase(),
            budgetRepository: demoBudgets,
          ),
          analyticsService: const AnalyticsService(),
        ),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: demoBudgets,
        budgetDays: (_, _) async => ReportsDemo.budgetDays(),
        clock: () => ReportsDemo.now,
      );
      addTearDown(reports.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: MediaQueryData(size: size),
            child: BlocProvider<ReportsBloc>.value(
              value: reports,
              child: const ReportsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return reports;
    }

    testWidgets('two budget periods: November ended, December running', (
      tester,
    ) async {
      await pumpDemo(tester);
      expect(find.text('December budget'), findsOneWidget);
      expect(find.text('Make Personal active'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('reportCycle_november')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('reportCycle_december')),
        findsOneWidget,
      );
      expect(find.text('Ended 30 Nov'), findsOneWidget);
      expect(find.text('Day 9 of 30'), findsOneWidget);
    });

    testWidgets('Make Personal active says what changed, with Undo', (
      tester,
    ) async {
      await pumpDemo(tester);
      await tester.tap(find.text('Make Personal active'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(demoBudgets.activeId, 'personal');
      expect(
        find.text('Personal is now your active budget. Today follows it.'),
        findsOneWidget,
      );
      expect(find.text('Make December active'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reportsActiveUndo')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(demoBudgets.activeId, 'december');
      expect(find.text('Make Personal active'), findsOneWidget);
    });

    testWidgets('Last 30 days starts before December: Day by day is the '
        "stretch's own columns, on screen and in the PDF", (tester) async {
      final reports = await pumpDemo(tester);
      reports.add(const ReportsPeriodChanged(ReportPeriod.last30Days));
      await tester.pumpAndSettle();
      expect(reports.state.data!.range.start, DateTime(2026, 11, 10));
      expect(find.byType(DailyColumnsChart), findsOneWidget);
      expect(find.byType(DayByDay), findsNothing);

      final pdf = ReportPdf.content(
        reports.state,
        reports.state.data!,
        (v) => '$v',
      );
      final tables = pdf.blocks.whereType<ReportPdfTable>().toList();
      // The plain daily table, not the budget's days against their targets.
      expect(tables.first.headers, [ReportCopy.tableDay, 'Spent']);
    });

    testWidgets('a stretch that starts inside December keeps its days', (
      tester,
    ) async {
      final reports = await pumpDemo(tester);
      reports.add(
        ReportsPeriodChanged(
          ReportPeriod.custom,
          customStart: DateTime(2026, 12, 3),
          customEnd: DateTime(2026, 12, 9),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DayByDay), findsOneWidget);
      expect(find.byType(DailyColumnsChart), findsNothing);
    });

    testWidgets('a file of other dates names no budget', (tester) async {
      final reports = await pumpDemo(tester);
      expect(ReportPdf.budgetName(reports.state), 'December');
      reports.add(const ReportsPeriodChanged(ReportPeriod.last30Days));
      await tester.pumpAndSettle();
      expect(reports.state.activeBudget?.name, 'December');
      expect(ReportPdf.budgetName(reports.state), isNull);
      expect(ReportPdf.pageAverage(reports.state), isNull);
    });

    testWidgets('the money so far, then the forecast and what changed', (
      tester,
    ) async {
      await pumpDemo(tester);
      final e = ReportsDemo.december();
      expect(find.byType(ReportRunningSummary), findsOneWidget);
      expect(find.textContaining(' so far'), findsWidgets);
      expect(e.isRunning, isTrue);
      final forecast = find.textContaining('About ₹3,425 free on 30 Dec');
      expect(forecast, findsOneWidget);
      expect(
        find.textContaining('if you keep your average of ₹712.50 a day.'),
        findsOneWidget,
      );
      expect(find.textContaining('₹780 less than 1 – 9 Nov.'), findsOneWidget);
      double y(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(y('Day by day'), greaterThan(tester.getTopLeft(forecast).dy));
      expect(y('Where it went'), greaterThan(y('Day by day')));
    });

    testWidgets('R-08: Day by day shows the latest 7 days, then "Show all"', (
      tester,
    ) async {
      await pumpDemo(tester);
      expect(find.byType(DayByDay), findsOneWidget);
      expect(find.text('Wed 9'), findsOneWidget);
      expect(find.text('Thu 3'), findsOneWidget);
      expect(find.text('Wed 2'), findsNothing);
      expect(find.text('Show all 9 days'), findsOneWidget);

      await tester.tap(find.text('Show all 9 days'));
      await tester.pumpAndSettle();
      expect(find.text('Tue 1'), findsOneWidget);
    });

    testWidgets('R-08: a day row opens that day, its expenses in Activity '
        'rows', (tester) async {
      await pumpDemo(tester);
      await tester.tap(find.text('Tue 8'));
      await tester.pumpAndSettle();
      expect(find.text('Tue 8 Dec'), findsOneWidget);
      expect(find.text('₹570 of ₹855.21 · ₹285.21 under'), findsOneWidget);
      final own = ReportsDemo.expenses().where(
        (e) => e.date.day == 8 && e.date.month == 12,
      );
      expect(own, isNotEmpty);
      for (final e in own) {
        expect(find.byKey(ValueKey('dayExpense_${e.id}')), findsOneWidget);
      }
    });

    testWidgets('where_it_went_ranked: Grocery first, bars to scale', (
      tester,
    ) async {
      await pumpDemo(tester);
      double y(String id) =>
          tester.getTopLeft(find.byKey(ValueKey('rank_$id'))).dy;
      final order = ['grocery', 'food', 'fuel', 'travel', 'shopping'];
      for (var i = 1; i < order.length; i++) {
        expect(y(order[i - 1]), lessThan(y(order[i])), reason: order[i]);
      }
      // Bars: width = total ÷ largest.
      AppTrack bar(String id) => tester.widget<AppTrack>(
        find.descendant(
          of: find.byKey(ValueKey('rank_$id')),
          matching: find.byType(AppTrack),
        ),
      );
      expect(bar('grocery').value, 1);
      expect(bar('food').value, closeTo(1220 / 1930, 1e-9));
      expect(bar('shopping').value, closeTo(580 / 1930, 1e-9));
      expect(find.text('₹220 less than 1 – 9 Nov'), findsOneWidget);
      expect(find.text('₹100 more than 1 – 9 Nov'), findsOneWidget);
    });

    testWidgets('Other dates offers the earlier budgets, one at a time', (
      tester,
    ) async {
      await pumpDemo(tester);
      await tester.tap(find.byKey(const ValueKey('reportsOtherDates')));
      await tester.pumpAndSettle();
      // November is a budget period already; nothing earlier than it.
      expect(find.byKey(const ValueKey('otherDates_earlier')), findsNothing);
      // Last 30 days reads only December's chain, never Personal.
      expect(find.byKey(const ValueKey('otherDates_last30')), findsOneWidget);
    });
  });

  group('an ended budget, the morning after (spec §3.4)', () {
    late MemoryExpenseRepository endedExpenses;
    late ListBudgetRepository endedBudgets;

    setUp(() async {
      await getIt.reset();
      endedExpenses = MemoryExpenseRepository();
      endedBudgets = ListBudgetRepository(
        ReportsDemo.endedBudgets(),
        'december',
      );
      getIt.registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: endedBudgets,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      );
      for (final e in ReportsDemo.endedExpenses()) {
        endedExpenses.store[e.id] = e;
      }
    });

    Future<ReportsBloc> pumpEnded(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 12000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final reports = ReportsBloc(
        getReportDataUseCase: GetReportDataUseCase(
          repository: ReportsRepositoryImpl(
            getExpensesUseCase: GetExpensesUseCase(repository: endedExpenses),
            getCategoriesUseCase: GetCategoriesUseCase(
              repository: endedExpenses,
            ),
            filterExpensesUseCase: const FilterExpensesUseCase(),
            budgetRepository: endedBudgets,
          ),
          analyticsService: const AnalyticsService(),
        ),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: endedBudgets,
        budgetDays: (id, _) async => id == 'november'
            ? ReportsDemo.novemberBudgetDays()
            : ReportsDemo.decemberDayOne(),
        clock: () => ReportsDemo.dayOne,
      );
      addTearDown(reports.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<ReportsBloc>.value(
            value: reports,
            child: const ReportsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return reports;
    }

    testWidgets('opens on November: its outcome, the days it went over, '
        'the hand-over', (tester) async {
      final reports = await pumpEnded(tester);
      expect(reports.state.pageKind, ReportPageKind.ended);
      expect(reports.state.budget?.id, 'november');
      expect(find.byType(ReportOutcome), findsOneWidget);
      expect(find.textContaining('November closed '), findsWidgets);
      expect(find.textContaining('less than October'), findsWidgets);
      expect(find.byType(ReportDaysOver), findsOneWidget);
      expect(find.byType(ReportHandOver), findsOneWidget);
      expect(find.text('December is running'), findsOneWidget);
    });

    testWidgets("the file's average is the page's, without the bills", (
      tester,
    ) async {
      final reports = await pumpEnded(tester);
      final average = ReportPdf.pageAverage(reports.state)!;
      expect(average.daily, closeTo(24690 / 30, 0.001));
      expect(average.billsSetAside, closeTo(2070, 0.001));
    });

    testWidgets('"See all" opens every day; "See December" moves on', (
      tester,
    ) async {
      final reports = await pumpEnded(tester);
      await tester.tap(find.byKey(const ValueKey('reportsSeeAllDays')));
      await tester.pumpAndSettle();
      expect(find.byType(DayByDay), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reportsSeeRunning')));
      await tester.pumpAndSettle();
      expect(reports.state.budget?.id, 'december');
      expect(reports.state.pageKind, ReportPageKind.running);
    });
  });

  group('the active budget hasn\'t started yet', () {
    late ListBudgetRepository laterBudgets;
    final now = DateTime(2026, 12, 9, 10);

    BudgetEntity december() => BudgetEntity(
      id: 'december',
      name: 'December',
      monthlyAmount: 31000,
      remainingAmount: 31000,
      currency: 'INR',
      startDate: DateTime(2026, 12, 15),
      endDate: DateTime(2027, 1, 14),
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );

    ReportBudgetDays decemberDays() {
      final e = SafeToSpendCalculator(BudgetCalculationService()).calculate(
        SafeToSpendInput(
          budgetId: 'december',
          budgetName: 'December',
          currency: 'INR',
          startDate: DateTime(2026, 12, 15),
          endDate: DateTime(2027, 1, 14),
          today: DateTime(2026, 12, 9),
          budgetAmount: 31000,
          periodSpent: 0,
          todaySpent: 0,
          commitments: const [],
        ),
      );
      return ReportBudgetDays(
        days: const [],
        today: e.today,
        endDate: e.endDate,
        safeToSpend: e,
      );
    }

    Future<ReportsBloc> pumpLater(
      WidgetTester tester,
      List<BudgetEntity> all,
    ) async {
      await getIt.reset();
      final store = MemoryExpenseRepository();
      for (final e in ReportsDemo.endedExpenses()) {
        store.store[e.id] = e;
      }
      laterBudgets = ListBudgetRepository(all, 'december');
      getIt.registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: laterBudgets,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      );
      tester.view.physicalSize = const Size(360, 12000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final reports = ReportsBloc(
        getReportDataUseCase: GetReportDataUseCase(
          repository: ReportsRepositoryImpl(
            getExpensesUseCase: GetExpensesUseCase(repository: store),
            getCategoriesUseCase: GetCategoriesUseCase(repository: store),
            filterExpensesUseCase: const FilterExpensesUseCase(),
            budgetRepository: laterBudgets,
          ),
          analyticsService: const AnalyticsService(),
        ),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: laterBudgets,
        budgetDays: (id, _) async => id == 'november'
            ? ReportsDemo.novemberBudgetDays()
            : decemberDays(),
        clock: () => now,
      );
      addTearDown(reports.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<ReportsBloc>.value(
            value: reports,
            child: const ReportsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return reports;
    }

    testWidgets('opens on the budget that just ended, and says what is '
        'coming', (tester) async {
      final reports = await pumpLater(tester, [
        december(),
        ReportsDemo.november(),
      ]);
      expect(reports.state.budget?.id, 'november');
      expect(reports.state.pageKind, ReportPageKind.ended);
      expect(find.text('December starts Tue 15 Dec'), findsOneWidget);
      expect(
        find.text(
          '₹31,000 to Thu 14 Jan 2027, ₹1,000 a day from then. '
          'November’s ₹1,240 isn’t added.',
        ),
        findsOneWidget,
      );
      expect(find.text('Starts 15 Dec'), findsOneWidget);
    });

    testWidgets('its own page says when it starts, with no Add expense', (
      tester,
    ) async {
      final reports = await pumpLater(tester, [
        december(),
        ReportsDemo.november(),
      ]);
      await tester.tap(find.byKey(const ValueKey('reportCycle_december')));
      await tester.pumpAndSettle();
      expect(reports.state.budget?.id, 'december');
      expect(find.byKey(const ValueKey('reportsNotStarted')), findsOneWidget);
      expect(find.text('December starts Tue 15 Dec'), findsOneWidget);
      expect(
        find.text(
          '₹31,000 to Thu 14 Jan 2027, ₹1,000 a day. Day by day and Where '
          'it went fill in from then.',
        ),
        findsOneWidget,
      );
      expect(find.text('Add expense'), findsNothing);
    });

    testWidgets('with no budget before it, Reports opens on that page', (
      tester,
    ) async {
      final reports = await pumpLater(tester, [december()]);
      expect(reports.state.budget?.id, 'december');
      expect(find.byKey(const ValueKey('reportsNotStarted')), findsOneWidget);
      expect(find.text('Add expense'), findsNothing);
    });
  });
}
