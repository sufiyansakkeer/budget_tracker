import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/dashboard/presentation/line/line_motion.dart';

void main() {
  const style = TextStyle(fontSize: 16);

  Future<void> pumpFigure(WidgetTester tester, String text) =>
      tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: RollingText(text, style: style)),
        ),
      );

  Finder figure(String text) =>
      find.descendant(of: find.byType(RollingText), matching: find.text(text));

  test('a change of length rolls the whole figure; same-length changes '
      'are unchanged', () {
    expect(LineMotion.rollsWhole('₹2,200', '₹350'), isTrue);
    expect(LineMotion.rollsWhole('₹999.99', '₹1,000.00'), isTrue);
    // Same length: the digit roll (or an instant swap) as before.
    expect(LineMotion.rollsWhole('₹868.18', '₹895.23'), isFalse);
    expect(LineMotion.rollPlan('₹999.99', '₹1,000.00'), isNull);
    // Not figures, or nothing changed.
    expect(LineMotion.rollsWhole('Paid', 'Due today'), isFalse);
    expect(LineMotion.rollsWhole('₹350', '₹350'), isFalse);
    expect(LineMotion.rollWholeLength, const Duration(milliseconds: 200));
  });

  testWidgets('₹2,200 → ₹350: the old figure leaves upward as the new one '
      'rises in, clipped to its box, said once', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpFigure(tester, '₹2,200');
    await pumpFigure(tester, '₹350');
    await tester.pump(const Duration(milliseconds: 60));

    // Both on screen mid-roll, inside one clip the new figure's size.
    expect(figure('₹2,200'), findsOneWidget);
    expect(figure('₹350'), findsOneWidget);
    final clip = find.descendant(
      of: find.byType(RollingText),
      matching: find.byType(ClipRect),
    );
    expect(clip, findsOneWidget);
    expect(
      tester.getSize(clip).width,
      closeTo(tester.getSize(figure('₹350')).width, 0.5),
    );
    expect(
      find.bySemanticsLabel(RegExp('350')),
      findsOneWidget,
      reason: 'the leaving figure is not read out',
    );
    expect(find.bySemanticsLabel(RegExp('2,200|2200')), findsNothing);

    // One frame past 200 ms: at rest, the new figure alone.
    await tester.pump(const Duration(milliseconds: 160));
    expect(figure('₹2,200'), findsNothing);
    expect(figure('₹350'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    semantics.dispose();
  });

  testWidgets('same length still rolls digit by digit', (tester) async {
    await pumpFigure(tester, '₹868.18');
    await pumpFigure(tester, '₹895.23');
    await tester.pump(const Duration(milliseconds: 40));
    expect(
      find.descendant(
        of: find.byType(RollingText),
        matching: find.byType(ClipRect),
      ),
      findsNWidgets(4),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(figure('₹895.23'), findsOneWidget);
  });

  testWidgets('reduced motion: the new figure at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpFigure(tester, '₹2,200');
    await pumpFigure(tester, '₹350');
    expect(figure('₹2,200'), findsNothing);
    expect(figure('₹350'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a change mid-roll starts again from what was arriving', (
    tester,
  ) async {
    await pumpFigure(tester, '₹2,200');
    await pumpFigure(tester, '₹350');
    await tester.pump(const Duration(milliseconds: 80));
    await pumpFigure(tester, '₹12,000');
    await tester.pump(const Duration(milliseconds: 60));
    expect(figure('₹350'), findsOneWidget);
    expect(figure('₹2,200'), findsNothing);
    await tester.pump(const Duration(milliseconds: 160));
    expect(figure('₹12,000'), findsOneWidget);
    expect(figure('₹350'), findsNothing);
  });
}
