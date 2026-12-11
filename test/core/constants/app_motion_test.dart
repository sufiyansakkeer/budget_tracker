import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';

/// D6 and spec §5: nothing over 300 ms app-wide; the three easing curves.
void main() {
  test('no_token_exceeds_300ms', () {
    const ceiling = Duration(milliseconds: 300);
    expect(AppMotion.medium, const Duration(milliseconds: 240));
    expect(AppMotion.emphasized, const Duration(milliseconds: 300));
    // Every transition token. The skeleton shimmer is a loop, not a
    // transition, so the ceiling does not apply to it.
    final tokens = <String, Duration>{
      'micro': AppMotion.micro,
      'fast': AppMotion.fast,
      'standard': AppMotion.standard,
      'medium': AppMotion.medium,
      'emphasized': AppMotion.emphasized,
      'page': AppMotion.page,
      'sheet': AppMotion.sheet,
      'sheetExit': AppMotion.sheetExit,
      'dialog': AppMotion.dialog,
      'staggerStep': AppMotion.staggerStep,
      'navOut': AppMotion.navOut,
      'navIn': AppMotion.navIn,
    };
    // Changing tabs is frequent motion: 200 ms or less in all.
    expect(
      AppMotion.navOut + AppMotion.navIn,
      lessThanOrEqualTo(const Duration(milliseconds: 200)),
    );
    for (final MapEntry(key: name, value: d) in tokens.entries) {
      expect(d, lessThanOrEqualTo(ceiling), reason: '$name is $d');
    }
  });

  test('line_curves_match_spec', () {
    void expectCubic(Curve curve, double a, double b, double c, double d) {
      expect(curve, isA<Cubic>());
      final cubic = curve as Cubic;
      expect([cubic.a, cubic.b, cubic.c, cubic.d], [a, b, c, d]);
    }

    expectCubic(AppMotion.lineOut, 0.16, 1, 0.3, 1);
    expectCubic(AppMotion.lineIn, 0.4, 0, 1, 1);
    expectCubic(AppMotion.lineInOut, 0.65, 0, 0.35, 1);
    // Movement never eases linearly.
    for (final curve in [
      AppMotion.lineOut,
      AppMotion.lineIn,
      AppMotion.lineInOut,
    ]) {
      expect(curve.transform(0.25), isNot(closeTo(0.25, 0.02)));
    }
  });

  group('menuStyle', () {
    Future<AnimationStyle> styleIn(
      WidgetTester tester, {
      bool reduce = false,
    }) async {
      late AnimationStyle style;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Builder(
            builder: (context) {
              style = AppMotion.menuStyle(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return style;
    }

    testWidgets('opens over 200 ms and closes within 160 ms', (tester) async {
      final style = await styleIn(tester);
      expect(style.duration, AppMotion.dialog);
      expect(style.curve, AppMotion.lineOut);
      // The route runs its reverse as long as its forward (t from 1 to 0):
      // the menu is gone once 160 ms of it have passed.
      final close = style.reverseCurve!;
      final gone =
          1 -
          AppMotion.dialogExit.inMicroseconds / AppMotion.dialog.inMicroseconds;
      expect(close.transform(gone), 0);
      expect(close.transform(gone + 0.1), greaterThan(0));
      expect(close.transform(1), 1);
    });

    testWidgets('none with reduced motion', (tester) async {
      expect(await styleIn(tester, reduce: true), AnimationStyle.noAnimation);
    });
  });
}
