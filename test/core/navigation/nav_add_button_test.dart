import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/navigation/add_success_signal.dart';
import 'package:monivo/core/navigation/nav_add_button.dart';
import 'package:monivo/core/theme/app_theme.dart';

void main() {
  Widget host(int label, AddSuccessSignal signal) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: Column(
        children: [
          Text('$label'),
          NavAddButton(onPressed: () {}, signal: signal),
        ],
      ),
    ),
  );

  Animation<double> opacityOf(WidgetTester tester, String key) =>
      tester.widget<FadeTransition>(find.byKey(Key(key))).opacity;

  // The + lives as long as the app: its curves must not be made again (and
  // left listening) on every rebuild.
  testWidgets('rebuilds reuse the same animations', (tester) async {
    final signal = AddSuccessSignal.forTest();
    addTearDown(signal.dispose);
    await tester.pumpWidget(host(0, signal));
    final plus = opacityOf(tester, 'nav_add_plus');
    final tick = opacityOf(tester, 'nav_add_tick');

    for (var i = 1; i <= 5; i++) {
      await tester.pumpWidget(host(i, signal));
    }
    expect(identical(opacityOf(tester, 'nav_add_plus'), plus), isTrue);
    expect(identical(opacityOf(tester, 'nav_add_tick'), tick), isTrue);

    // And the tick still runs after the rebuilds.
    signal.fire();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect((plus.value, tick.value), (0.0, 1.0));
    await tester.pump(NavAddButton.tickDwell);
    await tester.pump(const Duration(milliseconds: 200));
    expect((plus.value, tick.value), (1.0, 0.0));
  });

  testWidgets('it stops listening once gone', (tester) async {
    final signal = AddSuccessSignal.forTest();
    addTearDown(signal.dispose);
    await tester.pumpWidget(host(0, signal));
    expect(signal.hasListeners, isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(signal.hasListeners, isFalse);
  });
}
