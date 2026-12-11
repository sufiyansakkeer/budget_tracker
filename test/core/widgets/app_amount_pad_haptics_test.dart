import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_amount_pad.dart';

import '../../helpers/haptics_recorder.dart';

void main() {
  Future<int> pump(WidgetTester tester, {required bool filled}) async {
    var clears = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AppAmountPad(
            filled: filled,
            onKey: (_) {},
            onClear: () => clears++,
          ),
        ),
      ),
    );
    return clears;
  }

  for (final filled in [false, true]) {
    testWidgets('a key is felt as it goes down (filled: $filled)', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pump(tester, filled: filled);
      final g = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('amountPad_7'))),
      );
      await tester.pump();
      expect(haptics, [keyHaptic]);
      await g.up();
      await tester.pump();
      expect(haptics, [keyHaptic]);
    });
  }

  testWidgets('hold to clear on the filled pad crosses a threshold', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await pump(tester, filled: true);
    await tester.longPress(find.byKey(const Key('amountPad_backspace')));
    await tester.pumpAndSettle();
    expect(haptics.meanings, [thresholdHaptic]);
  });
}
