import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/home_copy.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../features/dashboard/presentation/widgets/safe_to_spend_fixtures.dart';
import '../features/pay_later/presentation/fake_pay_later_summary_cubit.dart';
import '../goldens/golden_harness.dart';

/// Holds one state; events are ignored.
class _StaticDashboardBloc extends Bloc<DashboardEvent, DashboardState>
    implements DashboardBloc {
  _StaticDashboardBloc(super.initialState) {
    on<DashboardEvent>((_, _) {});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Home as the app builds it: the language's delegates, the locale, and
/// [L10nScope] under MaterialApp.
/// Home when no budget runs today: none yet, one that starts later, and
/// one that has ended (with nothing ready after it).
final _notRunning = <String, DashboardState>{
  'no budget': DashboardEmpty(today: DateTime(2026, 12, 9)),
  'not started': DashboardNotRunning(
    activeBudgetId: 'b1',
    safeToSpend: safeToSpend(today: DateTime(2026, 7, 25)),
  ),
  'ended': DashboardNotRunning(
    activeBudgetId: 'nov',
    safeToSpend: safeToSpend(
      budgetId: 'nov',
      name: 'November',
      today: DateTime(2026, 12, 1),
      start: DateTime(2026, 11, 1),
      end: DateTime(2026, 11, 30),
      amount: 30000,
      periodSpent: 26360,
    ),
  ),
};

Widget _app(Locale locale, DashboardState state, {double textScale = 1}) {
  final bloc = _StaticDashboardBloc(state);
  addTearDown(bloc.close);
  final payLater = FakePayLaterSummaryCubit(null);
  addTearDown(payLater.close);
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
    home: MultiBlocProvider(
      providers: [
        BlocProvider<DashboardBloc>.value(value: bloc),
        BlocProvider<PayLaterSummaryCubit>.value(value: payLater),
      ],
      child: const DashboardScreen(),
    ),
  );
}

void main() {
  // The app's own fonts (Bricolage, then the Noto Arabic and Devanagari
  // fallbacks), so text is measured as on a phone and an overflow shows.
  setUpAll(loadAppFonts);
  setUp(() => L10n.current = L10n.english);
  tearDown(() => L10n.current = L10n.english);

  TextDirection directionOfHome(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(DashboardScreen)));

  Future<void> pumpState(
    WidgetTester tester,
    Locale locale,
    DashboardState state, {
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 750) * 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(locale, state, textScale: textScale));
    await tester.pumpAndSettle();
  }

  Future<void> pump(
    WidgetTester tester,
    Locale locale,
    HomeScenario scenario, {
    double textScale = 1,
  }) => pumpState(tester, locale, homeState(scenario), textScale: textScale);

  /// Every run of text on screen, as read.
  Set<String> textsOnScreen(WidgetTester tester) => {
    for (final t in tester.widgetList<RichText>(find.byType(RichText)))
      t.text.toPlainText(includeSemanticsLabels: false).trim(),
  };

  // What each not-running state says in English: phrases of words only.
  final englishPhrases = <String, Set<String>>{};
  for (final MapEntry(key: name, value: state) in _notRunning.entries) {
    testWidgets('Home $name in English, as the reference', (tester) async {
      await pumpState(tester, const Locale('en'), state);
      expect(tester.takeException(), isNull);
      englishPhrases[name] = {
        for (final t in textsOnScreen(tester))
          if (t.contains(' ') && !t.contains(RegExp(r'[0-9₹]'))) t,
      };
      expect(englishPhrases[name], isNotEmpty);
    });
  }

  // Not running: every state in both languages, at 1x and 2x, fits and
  // leaves no English phrase behind.
  for (final lang in ['ar', 'hi']) {
    for (final MapEntry(key: name, value: state) in _notRunning.entries) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('Home $name at ${scale}x in $lang, with no overflow', (
          tester,
        ) async {
          await pumpState(tester, Locale(lang), state, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(
            directionOfHome(tester),
            lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
          final shown = textsOnScreen(tester);
          // Every phrase English shows here (words, not names, figures
          // or dates) is gone.
          final left = englishPhrases[name]!.where(shown.contains);
          expect(left, isEmpty);
        });
      }
    }
  }

  group('Arabic', () {
    final ar = lookupAppLocalizations(const Locale('ar'));

    for (final scenario in [
      HomeScenario.home,
      HomeScenario.over,
      HomeScenario.morning,
      HomeScenario.billsUnavailable,
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('Home ${scenario.name} at ${scale}x is right to left, '
            'in Arabic, with no overflow', (tester) async {
          await pump(tester, const Locale('ar'), scenario, textScale: scale);
          // An overflow is reported as an exception; none may be left.
          expect(tester.takeException(), isNull);
          expect(directionOfHome(tester), TextDirection.rtl);
          expect(L10n.current.localeName, 'ar');
          expect(HomeCopy.comingUpTitle, ar.homeComingUpTitle);
          expect(find.text('Coming up'), findsNothing);
        });
      }
    }

    testWidgets('Home names its parts in Arabic', (tester) async {
      await pump(tester, const Locale('ar'), HomeScenario.home);
      expect(find.text(ar.homeComingUpTitle), findsOneWidget);
      expect(find.text(ar.homeSpentTodayTitle), findsOneWidget);
      expect(find.text(ar.statusOnTrack), findsOneWidget);
    });

    testWidgets('the figure keeps its sign before the digits', (tester) async {
      await pump(tester, const Locale('ar'), HomeScenario.home);
      final figure = find.descendant(
        of: find.byKey(const Key('todayFigure')),
        matching: find.byType(RichText),
      );
      final text = tester.widget<RichText>(figure.first);
      expect(text.textDirection, TextDirection.ltr);
    });

    testWidgets('the start of a row is on the right', (tester) async {
      await pump(tester, const Locale('ar'), HomeScenario.home);
      final title = tester.getRect(find.text(ar.homeComingUpTitle));
      // The section's title sits at the start: the right-hand side.
      expect(title.right, greaterThan(300));
      expect(title.left, greaterThan(180));
    });
  });

  group('Hindi', () {
    final hi = lookupAppLocalizations(const Locale('hi'));

    for (final scenario in [
      HomeScenario.home,
      HomeScenario.over,
      HomeScenario.morning,
      HomeScenario.billsUnavailable,
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('Home ${scenario.name} at ${scale}x is left to right, '
            'in Hindi, with no overflow', (tester) async {
          await pump(tester, const Locale('hi'), scenario, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(directionOfHome(tester), TextDirection.ltr);
          expect(L10n.current.localeName, 'hi');
          expect(HomeCopy.comingUpTitle, hi.homeComingUpTitle);
        });
      }
    }

    testWidgets('Home names its parts in Hindi', (tester) async {
      await pump(tester, const Locale('hi'), HomeScenario.home);
      expect(find.text(hi.homeComingUpTitle), findsOneWidget);
      expect(find.text(hi.homeSpentTodayTitle), findsOneWidget);
    });
  });

  testWidgets('a language the app doesn\'t speak falls back to English', (
    tester,
  ) async {
    await pump(tester, const Locale('fr'), HomeScenario.home);
    expect(directionOfHome(tester), TextDirection.ltr);
    expect(find.text('Coming up'), findsOneWidget);
  });

  testWidgets('changing the language rewords Home in place', (tester) async {
    final ar = lookupAppLocalizations(const Locale('ar'));
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 750) * 2.0;
    addTearDown(tester.view.reset);
    final state = homeState(HomeScenario.home);
    final locale = ValueNotifier(const Locale('en'));
    addTearDown(locale.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: locale,
        builder: (_, value, _) => _app(value, state),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Coming up'), findsOneWidget);

    locale.value = const Locale('ar');
    await tester.pumpAndSettle();
    // The copy classes are read without a dependency: L10nScope rebuilds
    // what's on screen, so nothing stays in English.
    expect(find.text('Coming up'), findsNothing);
    expect(find.text(ar.homeComingUpTitle), findsOneWidget);
    expect(find.text(ar.homeSpentTodayTitle), findsOneWidget);
    expect(directionOfHome(tester), TextDirection.rtl);
  });
}
