import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/presentation/widgets/rolling_phrase.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';

/// A figure that rolls inside a line of text.
void main() {
  Future<ValueNotifier<(String, Object?)>> pump(
    WidgetTester tester, {
    String figure = '₹30,000',
    TextDirection direction = TextDirection.ltr,
    double scale = 1,
  }) async {
    final shown = ValueNotifier<(String, Object?)>((figure, 0));
    addTearDown(shown.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(textDirection: direction, child: child!),
        ),
        home: Scaffold(
          body: Center(
            child: ValueListenableBuilder(
              valueListenable: shown,
              builder: (_, v, _) => RollingPhrase(
                figure: v.$1,
                after: ' budget',
                figureStyle: const TextStyle(fontSize: 20),
                semanticsLabel: '${v.$1} budget',
                rollKey: v.$2,
              ),
            ),
          ),
        ),
      ),
    );
    return shown;
  }

  final rolling = find.byType(RollingText);
  Finder text(String s) => find.text(s, findRichText: true);

  testWidgets('rolls to the new figure, then is plain text again', (
    tester,
  ) async {
    final shown = await pump(tester);
    expect(rolling, findsNothing);
    expect(text('₹30,000 budget'), findsOneWidget);
    final width = tester.getSize(find.byType(RollingPhrase)).width;

    shown.value = ('₹33,000', 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 80));
    expect(rolling, findsOneWidget);
    expect(find.bySemanticsLabel('₹33,000 budget'), findsOneWidget);
    // The rolling figure is as wide as its digits, not as its line.
    expect(tester.getSize(find.byType(RollingPhrase)).width, closeTo(width, 8));

    await tester.pumpAndSettle();
    expect(rolling, findsNothing);
    expect(text('₹33,000 budget'), findsOneWidget);
    expect(find.bySemanticsLabel('₹33,000 budget'), findsOneWidget);
  });

  testWidgets('a second figure mid-roll ends on the second', (tester) async {
    final shown = await pump(tester);
    shown.value = ('₹33,000', 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    shown.value = ('₹36,000', 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(rolling, findsOneWidget);
    await tester.pumpAndSettle();
    expect(text('₹36,000 budget'), findsOneWidget);
  });

  testWidgets('rolls only when its key changes with it', (tester) async {
    final shown = await pump(tester);
    shown.value = ('₹33,000', 0);
    await tester.pump();
    expect(rolling, findsNothing);
    expect(text('₹33,000 budget'), findsOneWidget);
  });

  testWidgets('with reduced motion the new figure is there at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final shown = await pump(tester);
    shown.value = ('₹33,000', 1);
    await tester.pump();
    expect(rolling, findsNothing);
    expect(text('₹33,000 budget'), findsOneWidget);
  });

  testWidgets('gone mid-roll, nothing is left running', (tester) async {
    final shown = await pump(tester);
    shown.value = ('₹33,000', 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('in Arabic its digits keep their order while they roll', (
    tester,
  ) async {
    final shown = await pump(tester, direction: TextDirection.rtl);
    shown.value = ('₹34,560', 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    // 0 → 4 rolls left of 0 → 5, as the figure reads.
    double x(String digit) => tester.getCenter(find.text(digit)).dx;
    expect(x('4'), lessThan(x('5')));
    expect(x('5'), lessThan(x('6')));
    await tester.pumpAndSettle();
  });

  testWidgets('a figure with an Arabic sign changes without rolling its '
      'digits', (tester) async {
    final shown = await pump(tester, figure: 'د.ك 30,000');
    shown.value = ('د.ك 33,000', 1);
    await tester.pump();
    expect(rolling, findsNothing);
    expect(text('د.ك 33,000 budget'), findsOneWidget);
  });

  testWidgets('a figure wider than its line changes without rolling; one that '
      'fits still rolls', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shown = await pump(tester, figure: '₹30,00,000.50', scale: 3);
    final still = tester.getSize(find.byType(RollingPhrase));

    shown.value = ('₹45,00,000.50', 1);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
      expect(rolling, findsNothing);
      expect(tester.getSize(find.byType(RollingPhrase)), still);
    }
    expect(text('₹45,00,000.50 budget'), findsOneWidget);

    shown.value = ('₹30', 2);
    await tester.pumpAndSettle();
    shown.value = ('₹45', 3);
    await tester.pump();
    expect(rolling, findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 200 % text the rolling figure is no bigger than the still '
      'one', (tester) async {
    final shown = await pump(tester, scale: 2);
    final still = tester.getSize(find.byType(RollingPhrase));
    shown.value = ('₹33,000', 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    final moving = tester.getSize(find.byType(RollingPhrase));
    expect(moving.width, closeTo(still.width, 16));
    expect(moving.height, closeTo(still.height, 4));
    await tester.pumpAndSettle();
  });
}
