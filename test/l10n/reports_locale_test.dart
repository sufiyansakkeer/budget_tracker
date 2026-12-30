import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/reports/data/repository/reports_repository_impl.dart';
import 'package:monivo/features/reports/domain/entities/report_pdf_content.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_insight_generator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_event.dart';
import 'package:monivo/features/reports/presentation/pages/reports_screen.dart';
import 'package:monivo/features/reports/presentation/widgets/daily_columns_chart.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_chart.dart';
import 'package:monivo/features/reports/presentation/widgets/report_copy.dart';
import 'package:monivo/features/reports/presentation/widgets/report_pdf.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/expenses/presentation/expense_test_fakes.dart';
import '../features/reports/presentation/reports_demo_fixture.dart';
import '../goldens/golden_harness.dart';
import '../helpers/bill_ui_fakes.dart';
import '../helpers/pay_later_fakes.dart';

/// The pages Reports draws: a running budget (Day by day, Where it went),
/// an ended one (its outcome, the days it went over, the hand-over), and
/// other dates outside the running budget (the daily columns).
enum _Page { running, ended, last30 }

void main() {
  // The app's own fonts (Bricolage, then the Noto Arabic and Devanagari
  // fallbacks), so text is measured as on a phone and an overflow shows.
  setUpAll(loadAppFonts);
  setUp(() => L10n.current = L10n.english);
  tearDown(() async {
    L10n.current = L10n.english;
    await getIt.reset();
  });

  /// The demo (docs/design/design-spec.md §8) on its fixed dates.
  Future<ReportsBloc> setUpPage(_Page page) async {
    await getIt.reset();
    final ended = page == _Page.ended;
    final expenses = MemoryExpenseRepository();
    final budgets = ListBudgetRepository(
      ended ? ReportsDemo.endedBudgets() : ReportsDemo.budgets(),
      'december',
    );
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: budgets,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    for (final e
        in ended ? ReportsDemo.endedExpenses() : ReportsDemo.expenses()) {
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
      budgetDays: (id, _) async => ended
          ? (id == 'november'
                ? ReportsDemo.novemberBudgetDays()
                : ReportsDemo.decemberDayOne())
          : ReportsDemo.budgetDays(),
      clock: () => ended ? ReportsDemo.dayOne : ReportsDemo.now,
    );
    addTearDown(bloc.close);
    return bloc;
  }

  /// Reports as the app builds it: the language's delegates, the locale,
  /// and [L10nScope] under MaterialApp.
  Widget app(Locale locale, ReportsBloc bloc, {double textScale = 1}) =>
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: L10n.delegates,
        supportedLocales: L10n.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: L10nScope(child: child!),
        ),
        home: BlocProvider<ReportsBloc>.value(
          value: bloc,
          child: const ReportsScreen(),
        ),
      );

  Future<ReportsBloc> pump(
    WidgetTester tester,
    Locale locale,
    _Page page, {
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 2.0;
    // Tall enough that the whole report is built at 2× text too.
    tester.view.physicalSize = const Size(360, 3600) * 2.0;
    addTearDown(tester.view.reset);
    final bloc = await setUpPage(page);
    await tester.pumpWidget(app(locale, bloc, textScale: textScale));
    await tester.pumpAndSettle();
    if (page == _Page.last30) {
      bloc.add(const ReportsPeriodChanged(ReportPeriod.last30Days));
      await tester.pumpAndSettle();
    }
    return bloc;
  }

  TextDirection directionOf(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(ReportsScreen)));

  for (final (lang, direction) in [
    ('ar', TextDirection.rtl),
    ('hi', TextDirection.ltr),
  ]) {
    group(lang, () {
      final t = lookupAppLocalizations(Locale(lang));

      for (final page in _Page.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('Reports ${page.name} at ${scale}x, with no overflow', (
            tester,
          ) async {
            await pump(tester, Locale(lang), page, textScale: scale);
            // An overflow is reported as an exception; none may be left.
            expect(tester.takeException(), isNull);
            expect(directionOf(tester), direction);
            expect(L10n.current.localeName, lang);
            expect(find.text(t.commonReports), findsOneWidget);
            expect(find.text('Reports'), findsNothing);
            expect(find.text('Where it went'), findsNothing);
            if (page == _Page.last30) {
              expect(find.byType(DailyColumnsChart), findsOneWidget);
            } else {
              expect(find.text('Day by day'), findsNothing);
            }
          });
        }
      }

      for (final scale in [1.0, 2.0]) {
        testWidgets('Other dates at ${scale}x, with no overflow', (
          tester,
        ) async {
          await pump(tester, Locale(lang), _Page.running, textScale: scale);
          await tester.tap(find.byKey(const ValueKey('reportsOtherDates')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(t.reportThisWeek), findsOneWidget);
          expect(find.text(t.reportCustomDates), findsOneWidget);
        });
      }

      testWidgets('a day opened from its row, in $lang', (tester) async {
        await pump(tester, Locale(lang), _Page.running, textScale: 2);
        await tester.tap(find.byKey(const ValueKey('dayRow_2026-12-08')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('Arabic: the day-by-day chart runs right to left', (
    tester,
  ) async {
    await pump(tester, const Locale('ar'), _Page.running);
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(find.text(ar.reportDayByDay), findsOneWidget);
    expect(find.text(ar.reportWhereItWent), findsOneWidget);
    // The section's title sits at the start: the right-hand side.
    final title = tester.getRect(find.text(ar.reportWhereItWent));
    expect(title.right, greaterThan(300));
    // The plot is drawn; its geometry is checked by the Arabic golden
    // (reports_rtl_golden_test.dart).
    expect(find.byKey(DayByDay.plotKey), findsOneWidget);
  });

  testWidgets('Arabic: the big figure keeps its sign before the digits', (
    tester,
  ) async {
    await pump(tester, const Locale('ar'), _Page.running);
    // "صُرف ‎₹6,000 من ‎₹30,000 حتى الآن": the figure is its own span,
    // after a left-to-right mark.
    final line = ReportCopy.figureParts(
      ReportCopy.spentOfSoFar(ReportCopy.slot(0), '₹30,000'),
    );
    expect(line.where((p) => p.figure == 0), hasLength(1));
    expect(line.first.text.endsWith('‎'), isTrue);
  });

  testWidgets('the PDF stays in English while the app is in Arabic', (
    tester,
  ) async {
    final bloc = await pump(tester, const Locale('ar'), _Page.running);
    expect(L10n.current.localeName, 'ar');
    final pdf = ReportPdf.content(bloc.state, bloc.state.data!, (v) => '$v');
    final headings = [
      for (final b in pdf.blocks)
        if (b is ReportPdfHeading) b.text,
    ];
    expect(headings, containsAll(['Day by day', 'Where it went']));
    // Back in Arabic once the content is made.
    expect(L10n.current.localeName, 'ar');
  });

  test('the English copy is byte-identical to what the page printed', () {
    L10n.current = L10n.english;
    expect(
      ReportCopy.closed('November', '₹1,240', BalanceReading.under),
      'November closed ₹1,240 under',
    );
    expect(
      ReportCopy.average('₹712.50', finishedDays: 8),
      'Daily average ₹712.50 over 8 finished days.',
    );
    expect(
      ReportCopy.average('₹693.33', days: 1, withToday: true),
      'Daily average ₹693.33 over 1 day, today included.',
    );
    expect(ReportCopy.expensesIn(1, null), '1 expense.');
    expect(ReportCopy.expensesIn(21, 'December'), '21 expenses in December.');
    expect(
      ReportCopy.daysOverIntro(6, 30, 3),
      '6 of 30 days went over; these three by the most.',
    );
    expect(
      ReportCopy.daysOverIntro(0, 30, 0),
      'Every one of the 30 days stayed within its Safe Spending.',
    );
    expect(
      ReportCopy.chartLabel(
        overDays: [DateTime(2026, 12, 1), DateTime(2026, 12, 3)],
        underDays: 5,
        todayInProgress: true,
      ),
      "Spent each day against that day's Safe Spending. Over on 1 and 3 "
      'December, under on the other finished days; today in progress. The '
      'table below lists every value.',
    );
    expect(
      ReportCopy.chartLabel(
        overDays: [
          DateTime(2026, 11, 30),
          DateTime(2026, 12, 2),
          DateTime(2026, 12, 4),
        ],
        underDays: 0,
        todayInProgress: false,
      ),
      "Spent each day against that day's Safe Spending. Over on 30 November, "
      '2 December and 4 December. The table below lists every value.',
    );
    expect(ReportCopy.rowDay(DateTime(2026, 12, 9)), 'Wed 9');
    expect(ReportCopy.dayTitle(DateTime(2026, 12, 9)), 'Wed 9 Dec');
    expect(
      ReportCopy.figureParts(ReportCopy.amountOf(ReportCopy.slot(0), ' x ')),
      [(text: '', figure: 0), (text: ' of  x ', figure: null)],
    );
  });
}
