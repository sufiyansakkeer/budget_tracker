import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/widgets/day_bar_preview.dart';
import 'package:monivo/features/onboarding/presentation/widgets/welcome_sample.dart';
import 'package:monivo/features/onboarding/presentation/widgets/welcome_share_painter.dart';
import 'package:monivo/features/onboarding/presentation/widgets/welcome_step_widget.dart';
import 'package:monivo/features/settings/domain/entities/currency_entity.dart';

import '../../../goldens/golden_harness.dart';
import 'onboarding_fakes.dart';

/// Welcome (the spec, `design-artifacts/onboarding/HANDOVER.md` §2.1 and
/// §6 "Welcome").
void main() {
  Widget host(
    OnboardingBloc bloc, {
    bool playArrival = true,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => MaterialApp(
    theme: brightness == Brightness.light
        ? AppTheme.lightTheme
        : AppTheme.darkTheme,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SafeArea(
            child: BlocProvider<OnboardingBloc>.value(
              value: bloc,
              child: WelcomeStepWidget(
                onContinue: () {},
                onRestore: () {},
                playArrival: playArrival,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  void phone(WidgetTester tester) {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(360, 780) * 2;
    addTearDown(tester.view.reset);
  }

  OnboardingBloc blocIn(String? country) =>
      buildOnboardingBloc()
        ..add(OnboardingInitEvent(localeCountryCode: country));

  DayBarPreview bar(WidgetTester tester) =>
      tester.widget<DayBarPreview>(find.byType(DayBarPreview));

  double barOpacity(WidgetTester tester) => tester
      .widget<Opacity>(
        find.byWidgetPredicate((w) => w is Opacity && w.child is DayBarPreview),
      )
      .opacity;

  void expectAtRest(WidgetTester tester) {
    final b = bar(tester);
    expect(b.showPlatform, isTrue);
    expect(b.ringOpacity, 1);
    expect(b.ringScale, 1);
    expect(b.stopOpacity, 1);
    expect(b.bracketReveal, 1);
    expect(barOpacity(tester), 1);
  }

  group('the sample, from the engine', () {
    // The spec's table (§2.1); JPY follows the app's 0 decimals.
    const table = {
      'INR': ('₹', '₹967.74'),
      'USD': (r'$', r'$48.38'),
      'EUR': ('€', '€45.16'),
      'AED': ('\u20C3', '\u20C3\u00A0193.54'),
      'OMR': ('\u20C4', '\u20C4\u00A019.354'),
      'GBP': ('£', '£38.70'),
      'CAD': (r'C$', r'C$64.51'),
      'AUD': (r'A$', r'A$70.96'),
      'JPY': ('¥', '¥6,451'),
      'SGD': (r'S$', r'S$64.51'),
    };
    for (final MapEntry(key: code, value: (symbol, daily)) in table.entries) {
      test('$code: $daily a day over 31 days', () {
        final sample = WelcomeSample.of(
          CurrencyEntity(code: code, symbol: symbol, name: code),
          DateTime(2026, 12, 6, 15),
        );
        expect(sample.days, 31);
        expect(sample.dailyText, daily);
      });
    }

    test('the same over a month end, a year end and a DST change', () {
      for (final day in [
        DateTime(2026, 1, 31),
        DateTime(2026, 12, 31, 23, 59),
        DateTime(2026, 3, 28),
        DateTime(2026, 10, 25),
      ]) {
        final sample = WelcomeSample.of(
          const CurrencyEntity(code: 'INR', symbol: '₹', name: 'Indian Rupee'),
          day,
        );
        expect(sample.days, 31, reason: '$day');
        expect(sample.dailyText, '₹967.74', reason: '$day');
      }
    });

    test('a currency with no sample shows the default one', () {
      final sample = WelcomeSample.of(
        const CurrencyEntity(code: 'KWD', symbol: 'KD', name: 'Kuwaiti Dinar'),
        DateTime(2026, 12, 6),
      );
      expect(sample.currency, 'INR');
      expect(sample.totalText, '₹30,000');
    });
  });

  group('Welcome', () {
    for (final (country, total, daily) in [
      ('IN', '₹30,000', '₹967.74'),
      ('OM', '\u20C4\u00A0600', '\u20C4\u00A019.354'),
      ('JP', '¥200,000', '¥6,451'),
    ]) {
      testWidgets('shows the $country sample: $total, $daily left today', (
        tester,
      ) async {
        phone(tester);
        await tester.pumpWidget(host(blocIn(country), playArrival: false));
        await tester.pump();

        expect(
          find.text('$daily left today', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.text('Say you have\n$total\nfor 31 days.', findRichText: true),
          findsOneWidget,
        );
        // N1: the daily figure is said once, by the bar.
        expect(find.textContaining(daily, findRichText: true), findsOneWidget);
      });
    }

    testWidgets('the copy, keys and semantics', (tester) async {
      phone(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(blocIn('IN'), playArrival: false));
      await tester.pump();

      expect(find.text('See what you can spend today.'), findsOneWidget);
      expect(
        find.text(
          'Monivo splits your budget evenly across its days. What you don’t '
          'spend moves on to the days after.',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'No account needed. It all stays on this phone.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('welcomeSetUpButton')), findsOneWidget);
      expect(find.byKey(const Key('welcomeRestoreButton')), findsOneWidget);
      expect(find.byKey(const Key('welcomeSample')), findsOneWidget);

      expect(
        tester.getSemantics(find.text('See what you can spend today.')),
        containsSemantics(
          label: 'See what you can spend today.',
          isHeader: true,
        ),
      );
      expect(
        find.bySemanticsLabel('Today’s share of a sample budget'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'^Say you have ₹30,000 for 31\s+days, drawn as a tangerine cut '
            r'into days\. .*₹30,000 divided by 31\s+days is ₹967\.74, all of '
            r'it left today\.$',
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Play again is 48 × 48 and says what it does', (tester) async {
      phone(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(blocIn('IN'), playArrival: false));
      await tester.pump();

      final again = find.byKey(const Key('welcomePlayAgain'));
      expect(tester.getSize(again), const Size(48, 48));
      expect(
        tester.getSemantics(again),
        matchesSemantics(
          label: 'Play again',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      expect(tester.getSize(find.byType(FilledButton)).height, 52);
      expect(
        tester.getSize(find.byKey(const Key('welcomeRestoreButton'))).height,
        greaterThanOrEqualTo(48),
      );
      handle.dispose();
    });

    testWidgets('reached with Back, the picture is at rest at once', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(host(blocIn('IN'), playArrival: false));

      expectAtRest(tester);
    });

    testWidgets('the arrival moves the share, then shows the details', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(host(blocIn('IN')));
      await tester.pump(); // the arrival starts
      await tester.pump(const Duration(milliseconds: 16));

      // While the share moves, the platform is hidden and the details wait.
      await tester.pump(const Duration(milliseconds: 250));
      expect(bar(tester).showPlatform, isFalse);
      expect(bar(tester).ringOpacity, 0);

      await tester.pumpAndSettle();
      expectAtRest(tester);
    });

    testWidgets('the arrival is over by 650 ms', (tester) async {
      phone(tester);
      await tester.pumpWidget(host(blocIn('IN')));
      await tester.pump();
      // Frame by frame, as on a phone, to 640 ms.
      for (var ms = 0; ms < 640; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expectAtRest(tester);
    });

    testWidgets('Play again replays from wherever the share is', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(host(blocIn('IN'), playArrival: false));
      await tester.pump();

      await tester.tap(find.byKey(const Key('welcomePlayAgain')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      // The share leaves the bar, and the details and Play again fade.
      expect(bar(tester).showPlatform, isFalse);
      expect(bar(tester).ringOpacity, lessThan(1));
      final againOpacity = tester
          .widget<Opacity>(
            find.byWidgetPredicate(
              (w) =>
                  w is Opacity &&
                  w.child is Transform &&
                  (w.child! as Transform).child is IconButton,
            ),
          )
          .opacity;
      expect(againOpacity, lessThan(1));

      // A second tap mid-replay starts again from there.
      await tester.tap(find.byKey(const Key('welcomePlayAgain')));
      await tester.pump();
      await tester.pumpAndSettle();
      expectAtRest(tester);
    });

    testWidgets('a tap on the wheel replays too', (tester) async {
      phone(tester);
      await tester.pumpWidget(host(blocIn('IN'), playArrival: false));
      await tester.pump();
      final slot = find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == WelcomeSharePainter.slotSize.width,
      );
      await tester.tap(
        find.ancestor(of: slot, matching: find.byType(GestureDetector)).first,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(bar(tester).showPlatform, isFalse);
      await tester.pumpAndSettle();
      expectAtRest(tester);
    });

    testWidgets('under reduced motion it settles with the bar shown', (
      tester,
    ) async {
      phone(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tester.pumpWidget(host(blocIn('IN')));
      // Everything is in place at once; only the bar fades in.
      expect(bar(tester).showPlatform, isTrue);
      expect(bar(tester).ringOpacity, 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(barOpacity(tester), 0);
      await tester.pumpAndSettle();
      expectAtRest(tester);

      // Play again only fades the bar in again.
      await tester.tap(find.byKey(const Key('welcomePlayAgain')));
      await tester.pump();
      expect(bar(tester).showPlatform, isTrue);
      await tester.pumpAndSettle();
      expectAtRest(tester);
    });

    for (final brightness in Brightness.values) {
      testWidgets('no overflow at a 2.0 text scale (${brightness.name})', (
        tester,
      ) async {
        phone(tester);
        await tester.pumpWidget(
          host(blocIn('IN'), brightness: brightness, textScale: 2),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // The content scrolls under the pinned foot, its last 24 px fading.
        expect(find.byType(ShaderMask), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        final cta = tester.getRect(find.byType(FilledButton));
        expect(cta.bottom, lessThanOrEqualTo(780));

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(ShaderMask), findsNothing);
        expect(tester.getRect(find.byType(FilledButton)), cta);
      });
    }

    testWidgets('at a 1.0 text scale nothing fades', (tester) async {
      await loadAppFonts(); // the real type, not the test font's squares
      phone(tester);
      await tester.pumpWidget(host(blocIn('IN'), playArrival: false));
      await tester.pumpAndSettle();
      expect(find.byType(ShaderMask), findsNothing);
    });
  });
}
