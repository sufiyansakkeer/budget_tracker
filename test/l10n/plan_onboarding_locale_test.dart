import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/widgets/amount_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/dates_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';
import 'package:monivo/features/onboarding/presentation/widgets/payday_sheet.dart';
import 'package:monivo/features/onboarding/presentation/widgets/ready_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/start_date_sheet.dart';
import 'package:monivo/features/onboarding/presentation/widgets/welcome_step_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_not_running_view.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_period_view.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/plan_copy.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../features/dashboard/presentation/widgets/safe_to_spend_fixtures.dart';
import '../features/onboarding/presentation/onboarding_fakes.dart';
import '../features/onboarding/presentation/ready_harness.dart';
import '../goldens/golden_harness.dart';

/// [child] as the app builds a screen: the language's delegates, the
/// locale, the text scale and [L10nScope] under MaterialApp.
Widget _app(Locale locale, Widget child, {double textScale = 1}) {
  return MaterialApp(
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
    home: child,
  );
}

/// A bottom sheet's body as the app shows it, at the screen's foot.
Widget _sheet(Widget body) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color:
              theme.bottomSheetTheme.backgroundColor ??
              theme.colorScheme.surface,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 700),
            child: Padding(
              padding: const EdgeInsets.only(top: 20),
              child: body,
            ),
          ),
        ),
      ),
    );
  },
);

/// A step under the chrome, as the onboarding screen lays it out.
Widget _step(OnboardingBloc bloc, int step, Widget child) =>
    BlocProvider<OnboardingBloc>.value(
      value: bloc,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: OnboardingChrome.height,
                child: OnboardingChrome(step: step, onBack: () {}),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );

void main() {
  // The app's own fonts (Bricolage, then the Noto Arabic and Devanagari
  // fallbacks), so text is measured as on a phone and an overflow shows.
  setUpAll(loadAppFonts);
  setUp(() => L10n.current = L10n.english);
  tearDown(() => L10n.current = L10n.english);

  group('onboarding', () {
    final today = DateTime(2026, 12, 5, 9);

    setUp(() {
      AmountStepWidget.clock = () => today;
      DatesStepWidget.clock = () => today;
      ReadyStepWidget.clock = () => readyToday;
    });
    tearDown(() {
      AmountStepWidget.clock = DateTime.now;
      DatesStepWidget.clock = DateTime.now;
      ReadyStepWidget.clock = DateTime.now;
    });

    OnboardingBloc draft({
      String amount = '30000',
      List<OnboardingEvent> events = const [],
    }) {
      final bloc = buildOnboardingBloc(clock: () => today);
      if (amount.isNotEmpty) {
        bloc.add(OnboardingBudgetInputChangedEvent(amount));
      }
      for (final e in events) {
        bloc.add(e);
      }
      // Closing inside a widget test hangs; let it close on its own.
      addTearDown(() => bloc.close());
      return bloc;
    }

    ({String figure, String word})? figureFor(
      OnboardingBloc bloc,
      DateTime end,
    ) {
      final preview = bloc.state
          .copyWith(endDate: end, clearDateValidationError: true)
          .safeToSpendPreview(today);
      if (preview == null) return null;
      return (
        figure: AppMoney.format(
          preview.dailySafeToSpend,
          currency: 'INR',
          floored: true,
        ),
        word: L10n.current.onboardingADay,
      );
    }

    // Each screen, by name, built once its bloc is made in the test.
    final screens = <String, Widget Function()>{
      'welcome': () => BlocProvider<OnboardingBloc>(
        create: (_) => buildOnboardingBloc(clock: () => today),
        child: Scaffold(
          body: SafeArea(
            child: WelcomeStepWidget(onContinue: () {}, onRestore: () {}),
          ),
        ),
      ),
      'amount, empty': () => _step(
        draft(amount: ''),
        OnboardingStep.amount,
        AmountStepWidget(onContinue: () {}),
      ),
      'amount, by day from a start that has passed': () => _step(
        draft(
          amount: '1000',
          events: [
            const OnboardingAmountModeChangedEvent(true),
            OnboardingStartDateChangedEvent(DateTime(2026, 11, 25)),
          ],
        ),
        OnboardingStep.amount,
        AmountStepWidget(onContinue: () {}),
      ),
      'dates': () => _step(
        draft(),
        OnboardingStep.dates,
        DatesStepWidget(onContinue: () {}, playEntrance: false),
      ),
      'dates, a start that has passed and a payday': () => _step(
        draft(
          events: [
            OnboardingStartDateChangedEvent(DateTime(2026, 11, 25)),
            const OnboardingPaydaySetEvent(OnboardingPayday.on(28)),
          ],
        ),
        OnboardingStep.dates,
        DatesStepWidget(onContinue: () {}, playEntrance: false),
      ),
      'ready': () => ReadyHost(bloc: readyBloc()),
      'ready, not started': () =>
          ReadyHost(bloc: readyBloc(start: DateTime(2026, 12, 7))),
      'ready, no amount': () => ReadyHost(bloc: readyBloc(amount: '')),
      'payday sheet': () {
        final bloc = draft();
        return _sheet(
          PaydaySheet(
            start: today,
            today: today,
            minDays: 2,
            // Sun 6 Dec is tomorrow: too soon.
            initial: const OnboardingPayday.on(6),
            figureFor: (end) => figureFor(bloc, end),
          ),
        );
      },
      'payday sheet, last working day': () {
        final bloc = draft();
        return _sheet(
          PaydaySheet(
            start: today,
            today: today,
            minDays: 2,
            initial: const OnboardingPayday.lastWorkingDay(),
            figureFor: (end) => figureFor(bloc, end),
          ),
        );
      },
      'start date sheet': () => BlocProvider<OnboardingBloc>.value(
        value: draft(),
        child: _sheet(
          StartDateSheet(today: today, figureWords: (_) => '₹967.74 a day'),
        ),
      ),
    };

    Future<void> pump(
      WidgetTester tester,
      Locale locale,
      Widget Function() screen, {
      double textScale = 1,
    }) async {
      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = const Size(360, 780) * 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(locale, screen(), textScale: textScale));
      // The welcome sample plays once; let it and every entrance finish.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    for (final (locale, direction) in [
      (const Locale('ar'), TextDirection.rtl),
      (const Locale('hi'), TextDirection.ltr),
    ]) {
      for (final MapEntry(key: name, value: screen) in screens.entries) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$name at ${scale}x in ${locale.languageCode} has no '
              'overflow', (tester) async {
            await pump(tester, locale, screen, textScale: scale);
            // An overflow is reported as an exception; none may be left.
            expect(tester.takeException(), isNull);
            expect(L10n.current.localeName, locale.languageCode);
            final scaffold = find.byType(Scaffold).first;
            expect(Directionality.of(tester.element(scaffold)), direction);
          });
        }
      }
    }

    testWidgets('the steps speak Arabic', (tester) async {
      final ar = lookupAppLocalizations(const Locale('ar'));
      await pump(tester, const Locale('ar'), screens['dates']!);
      expect(find.text(ar.onboardingDatesHeading), findsOneWidget);
      expect(find.text('When does it end?'), findsNothing);
      expect(find.text(ar.onboardingEndsLabel), findsOneWidget);

      await pump(tester, const Locale('ar'), screens['ready']!);
      expect(find.text(ar.onboardingReadyHeading), findsOneWidget);
      expect(find.text(ar.onboardingCreateBudget), findsOneWidget);
    });

    testWidgets('the steps speak Hindi', (tester) async {
      final hi = lookupAppLocalizations(const Locale('hi'));
      await pump(tester, const Locale('hi'), screens['amount, empty']!);
      expect(find.text(hi.onboardingAmountHeading), findsOneWidget);
      expect(find.text(hi.onboardingAmountHintTotal), findsOneWidget);
    });

    testWidgets('the calendar heads its weeks in Arabic, right to left', (
      tester,
    ) async {
      await pump(tester, const Locale('ar'), screens['start date sheet']!);
      final ar = lookupAppLocalizations(const Locale('ar'));
      expect(find.text(ar.onboardingStartDateTitle), findsOneWidget);
      expect(find.text('M'), findsNothing);
    });
  });

  // ── Plan (added by parent) ──
  group('Plan', () {
    BudgetEntity budgetOf(SafeToSpendEntity e) => BudgetEntity(
      id: e.budgetId,
      name: e.budgetName,
      monthlyAmount: e.budgetAmount,
      remainingAmount: e.availableBalance,
      currency: e.currency,
      startDate: e.startDate,
      endDate: e.endDate,
      createdAt: e.startDate,
      updatedAt: e.startDate,
      reservedAmount: e.reservedAmount,
      savingsTarget: e.savingsTarget,
    );

    /// A running budget with set-asides and a bill, and one that is over.
    final running = safeToSpend(
      budgetId: 'december',
      name: 'December',
      amount: 30000,
      start: homeStart,
      end: homeEnd,
      today: homeToday,
      periodSpent: 6000,
      todaySpent: 300,
      reserved: 1000,
      savings: 2000,
      commitments: [
        bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
      ],
    );
    final over = homeEntity(HomeScenario.over);
    final ended = safeToSpend(
      budgetId: 'november',
      name: 'November',
      amount: 30000,
      start: DateTime(2026, 11, 1),
      end: DateTime(2026, 11, 30),
      today: homeToday,
      periodSpent: 31200,
    );
    final notStarted = safeToSpend(
      budgetId: 'january',
      name: 'January',
      amount: 30000,
      start: DateTime(2026, 12, 31),
      end: DateTime(2027, 1, 29),
      today: homeToday,
      reserved: 1000,
      commitments: [bill('rent', 12000, DateTime(2027, 1, 5), title: 'Rent')],
    );

    Widget period(SafeToSpendEntity e) => BudgetPeriodView(
      budget: budgetOf(e),
      e: e,
      expenseCount: 3,
      others: const [],
      onShowWorking: () {},
      onChangeTarget: () {},
      onOpenBills: () {},
      onOpenSpent: () {},
      onAllBudgets: () {},
      onOpenOther: (_) {},
      onEdit: () {},
      onStartNewPeriod: () {},
    );

    /// Plan as the app builds it, its Budget tab showing [body].
    Widget plan(Locale locale, Widget body, {double textScale = 1}) {
      final router = GoRouter(
        initialLocation: AppRouter.planPath,
        routes: [
          GoRoute(
            path: AppRouter.planPath,
            builder: (_, _) => PlanScreen(
              initialTab: PlanTab.budget,
              bodyBuilder: (_, tab) => tab == PlanTab.budget
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: body,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      return MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: L10n.delegates,
        supportedLocales: L10n.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: L10nScope(child: child!),
        ),
      );
    }

    final bodies = <String, Widget Function()>{
      'running': () => period(running),
      'over': () => period(over),
      'ended': () => BudgetEndedView(
        budget: budgetOf(ended),
        e: ended,
        onStartNew: () {},
        onOpenSpent: () {},
      ),
      'not started': () => BudgetNotStartedView(
        budget: budgetOf(notStarted),
        e: notStarted,
        isActive: false,
        activeName: 'December',
        successor: true,
        onStartToday: () {},
        onOpenBills: () {},
        onChangeTarget: () {},
        onShowWorking: () {},
      ),
    };

    setUp(() => BudgetEndedView.clock = () => homeToday);
    tearDown(() => BudgetEndedView.clock = DateTime.now);

    Future<void> pumpPlan(
      WidgetTester tester,
      Locale locale,
      Widget body, {
      double textScale = 1,
    }) async {
      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = const Size(360, 750) * 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(plan(locale, body, textScale: textScale));
      await tester.pumpAndSettle();
    }

    for (final (locale, direction) in [
      (const Locale('ar'), TextDirection.rtl),
      (const Locale('hi'), TextDirection.ltr),
    ]) {
      for (final MapEntry(key: name, value: body) in bodies.entries) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('Plan → Budget, $name, in ${locale.languageCode} at '
              '${scale}x, with no overflow', (tester) async {
            await pumpPlan(tester, locale, body(), textScale: scale);
            // An overflow is reported as an exception; none may be left.
            expect(tester.takeException(), isNull);
            expect(L10n.current.localeName, locale.languageCode);
            expect(
              Directionality.of(tester.element(find.byType(PlanScreen))),
              direction,
            );
          });
        }
      }
    }

    testWidgets('Plan names its tabs and the period in Arabic', (tester) async {
      final ar = lookupAppLocalizations(const Locale('ar'));
      await pumpPlan(tester, const Locale('ar'), period(running));
      expect(find.text(ar.commonPlan), findsOneWidget);
      expect(find.text(ar.commonBudget), findsWidgets);
      expect(find.text(ar.planTabPayLater), findsOneWidget);
      expect(find.text(ar.planHowWorkedOut), findsOneWidget);
      expect(find.text(PlanCopy.daysLeft(running)), findsOneWidget);
      expect(find.text('Pay later'), findsNothing);
      expect(find.text('How it’s worked out'), findsNothing);
    });

    testWidgets('the budget figure keeps the words the language puts '
        'around it', (tester) async {
      final hi = lookupAppLocalizations(const Locale('hi'));
      await pumpPlan(tester, const Locale('hi'), period(running));
      // "₹30,000 का बजट": one sentence, the figure drawn large inside it.
      expect(
        find.text(hi.planBudgetAmount('₹30,000'), findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('Hindi words the ended and not-started budgets', (
      tester,
    ) async {
      final hi = lookupAppLocalizations(const Locale('hi'));
      await pumpPlan(tester, const Locale('hi'), bodies['ended']!());
      expect(find.text(hi.planStartNewPeriod), findsOneWidget);
      expect(find.text(hi.budgetAverageADay), findsOneWidget);

      await pumpPlan(tester, const Locale('hi'), bodies['not started']!());
      expect(find.text(hi.budgetStartTodayInstead), findsOneWidget);
      expect(find.text(hi.budgetTodaysSafe), findsOneWidget);
    });
  });
}
