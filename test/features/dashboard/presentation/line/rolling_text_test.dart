import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  group('digit by digit', () {
    /// Where the text at rest draws the character at [index].
    Offset glyph(WidgetTester tester, int index) {
      final text = tester.renderObject<RenderParagraph>(
        find
            .descendant(
              of: find.byType(RollingText),
              matching: find.byType(RichText),
            )
            .first,
      );
      final box = text.getBoxesForSelection(
        TextSelection(baseOffset: index, extentOffset: index + 1),
      );
      return text.localToGlobal(box.single.toRect().center);
    }

    Future<void> show(
      WidgetTester tester,
      String text, {
      TextDirection direction = TextDirection.ltr,
      double width = 300,
      bool intrinsic = false,
    }) {
      final rolling = RollingText(text, style: style);
      return tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width),
              child: intrinsic
                  ? IntrinsicWidth(child: IntrinsicHeight(child: rolling))
                  : rolling,
            ),
          ),
        ),
      );
    }

    for (final (name, from, to, direction) in [
      ('left to right', '₹1,234', '₹1,267', TextDirection.ltr),
      ('right to left', '₹1,234', '₹1,267', TextDirection.rtl),
      ('after an Arabic sign', 'د.ك 1,234', 'د.ك 1,267', TextDirection.rtl),
    ]) {
      testWidgets('$name: each digit rolls where it will rest', (tester) async {
        await show(tester, to, direction: direction);
        final tens = glyph(tester, to.length - 2);
        final ones = glyph(tester, to.length - 1);
        final hundreds = glyph(tester, to.length - 3);
        expect(hundreds.dx, lessThan(tens.dx));
        expect(tens.dx, lessThan(ones.dx));

        await tester.pumpWidget(const SizedBox());
        await show(tester, from, direction: direction);
        await show(tester, to, direction: direction);
        await tester.pump(const Duration(milliseconds: 40));
        for (final (old, next, at) in [('3', '6', tens), ('4', '7', ones)]) {
          expect(tester.getCenter(figure(old)).dx, closeTo(at.dx, 0.5));
          expect(tester.getCenter(figure(next)).dx, closeTo(at.dx, 0.5));
        }
        expect(glyph(tester, to.length - 3).dx, closeTo(hundreds.dx, 0.5));
        // The last frame of the roll is the text at rest.
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.getCenter(figure('7')).dy, lessThan(ones.dy + 16));
        await tester.pumpAndSettle();
        expect(figure('7'), findsNothing);
        expect(glyph(tester, to.length - 1), ones);
      });
    }

    testWidgets('its size and line breaks are the text at rest, at every '
        'frame, with or without a bound', (tester) async {
      for (final (width, intrinsic) in [
        (300.0, false),
        (double.infinity, false),
        (300.0, true),
        // Narrow: the words wrap to a second line.
        (90.0, false),
      ]) {
        Future<void> say(String text) =>
            show(tester, text, width: width, intrinsic: intrinsic);
        await say('₹120 of ₹400');
        final size = tester.getSize(find.byType(RollingText));
        final end = glyph(tester, 11);
        await say('₹370 of ₹455');
        for (var i = 0; i < 30; i++) {
          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byType(RollingText)), size);
          if (figure('0').evaluate().isNotEmpty && i > 0) {
            expect(glyph(tester, 11), end);
          }
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(figure('₹370 of ₹455'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
