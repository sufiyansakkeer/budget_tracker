import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';

/// The chrome above Amount, Dates and Ready (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.0).
void main() {
  Widget host({
    required int step,
    VoidCallback? onBack,
    bool locked = false,
    ThemeData? theme,
    bool reduced = false,
    double textScale = 1,
  }) => MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 640),
        disableAnimations: reduced,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        body: OnboardingChrome(
          step: step,
          onBack: onBack ?? () {},
          locked: locked,
        ),
      ),
    ),
  );

  /// The three stops' decorations, start to end.
  List<BoxDecoration> stops(WidgetTester tester) => [
    for (final c in tester.widgetList<AnimatedContainer>(
      find.byType(AnimatedContainer),
    ))
      c.decoration! as BoxDecoration,
  ];

  /// The fill's scaleX.
  double fill(WidgetTester tester) => tester
      .widget<Transform>(
        find
            .descendant(
              of: find.byType(TweenAnimationBuilder<double>),
              matching: find.byType(Transform),
            )
            .first,
      )
      .transform
      .entry(0, 0);

  double pulseScale(WidgetTester tester, int stop) => tester
      .widgetList<ScaleTransition>(find.byType(ScaleTransition))
      .elementAt(stop)
      .scale
      .value;

  testWidgets('the row: 56 tall, Back 48 × 48 labelled "Back"', (tester) async {
    final semantics = tester.ensureSemantics();
    var backs = 0;
    await tester.pumpWidget(host(step: 1, onBack: () => backs++));

    expect(tester.getSize(find.byType(OnboardingChrome)).height, 56);
    expect(
      tester.getSize(find.byKey(OnboardingChrome.backKey)),
      const Size(48, 48),
    );
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byKey(OnboardingChrome.backKey));
    expect(backs, 1);
    semantics.dispose();
  });

  testWidgets('one progress element; the count is not read on its own', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host(step: 2));

    expect(
      tester.getSemantics(find.byKey(OnboardingChrome.progressKey)),
      matchesSemantics(label: 'Setting up your budget', value: 'Step 2 of 3'),
    );
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.bySemanticsLabel('2 of 3'), findsNothing);
    semantics.dispose();
  });

  testWidgets('stops: done is filled, here has an fg border, ahead a hair '
      'border', (tester) async {
    await tester.pumpWidget(host(step: 2));
    final fg = AppTheme.lightTheme.colorScheme.onSurface;
    final bg = AppTheme.lightTheme.scaffoldBackgroundColor;
    final hair = AppTheme.lightTheme.extension<LineTokens>()!.hair;
    final [done, here, ahead] = stops(tester);
    expect(done.color, fg);
    expect(done.border!.top.color, fg);
    expect(here.color, bg);
    expect(here.border!.top.color, fg);
    expect(ahead.color, bg);
    expect(ahead.border!.top.color, hair);
    expect(here.border!.top.width, 2.5);
  });

  testWidgets('the fill scales to (step − 1) / 2, from where it is', (
    tester,
  ) async {
    await tester.pumpWidget(host(step: 1));
    expect(fill(tester), 0);

    await tester.pumpWidget(host(step: 3));
    await tester.pump(const Duration(milliseconds: 60));
    final mid = fill(tester);
    expect(mid, greaterThan(0));
    expect(mid, lessThan(1));
    // Turned round mid-move: from where it is, never a jump.
    await tester.pumpWidget(host(step: 2));
    await tester.pump();
    expect((fill(tester) - mid).abs(), lessThan(0.1));
    await tester.pumpAndSettle();
    expect(fill(tester), 0.5);
  });

  testWidgets('going forward, the stop reached pulses once; going back it '
      'does not', (tester) async {
    await tester.pumpWidget(host(step: 1));
    await tester.pumpWidget(host(step: 2));
    // Waits 200 ms, then 1 → 1.35 → 1 over 200 ms.
    await tester.pump(const Duration(milliseconds: 100));
    expect(pulseScale(tester, 1), 1);
    await tester.pump(const Duration(milliseconds: 200));
    expect(pulseScale(tester, 1), greaterThan(1));
    await tester.pumpAndSettle();
    expect(pulseScale(tester, 1), 1);

    await tester.pumpWidget(host(step: 1));
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 3; i++) {
      expect(pulseScale(tester, i), 1);
    }
  });

  testWidgets('no pulse under reduced motion', (tester) async {
    await tester.pumpWidget(host(step: 1, reduced: true));
    await tester.pumpWidget(host(step: 2, reduced: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(pulseScale(tester, 1), 1);
    expect(fill(tester), 0.5);
  });

  testWidgets('locked: Back at .38 and inert', (tester) async {
    final semantics = tester.ensureSemantics();
    var backs = 0;
    await tester.pumpWidget(host(step: 3, locked: true, onBack: () => backs++));

    await tester.tap(find.byKey(OnboardingChrome.backKey), warnIfMissed: false);
    expect(backs, 0);
    final opacity = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(OnboardingChrome.backKey),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(opacity.opacity, 0.38);
    expect(
      tester.getSemantics(find.byKey(OnboardingChrome.backKey)),
      isNot(containsSemantics(isEnabled: true)),
    );
    semantics.dispose();
  });

  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    testWidgets('meets tap target and label guidelines '
        '(${theme.brightness.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(host(step: 2, theme: theme));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('fits at 2.0 text scale', (tester) async {
    await tester.pumpWidget(host(step: 3, textScale: 2));
    expect(tester.takeException(), isNull);
  });
}
