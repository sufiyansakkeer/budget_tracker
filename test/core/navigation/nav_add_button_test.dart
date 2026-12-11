import 'dart:math' as math;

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

  group('the hold ring', () {
    Widget holder({
      required VoidCallback onLongPress,
      bool docked = true,
      bool reduceMotion = false,
    }) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: Scaffold(
            body: Center(
              child: NavAddButton(
                onPressed: () {},
                onLongPress: onLongPress,
                longPressHint: 'Convert a price',
                docked: docked,
                signal: AddSuccessSignal.forTest(),
              ),
            ),
          ),
        ),
      ),
    );

    final ring = find.byKey(const Key('nav_add_hold_ring'));
    final fg = AppTheme.lightTheme.colorScheme.onSurface;

    /// The ring's sweep as painted, starting at the top.
    double? sweepOf(WidgetTester tester) {
      double? sweep;
      expect(
        ring,
        paints..something((method, args) {
          if (method != #drawArc) return false;
          expect(args[1], -math.pi / 2);
          sweep = args[2] as double;
          return true;
        }),
      );
      return sweep;
    }

    testWidgets('shows from 120 ms of the hold and is full as the long press '
        'lands', (tester) async {
      var held = 0;
      await tester.pumpWidget(holder(onLongPress: () => held++));
      final press = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('nav_add'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(ring, isNot(paints..arc()));
      await tester.pump(const Duration(milliseconds: 190));
      expect(ring, paints..arc(color: fg, strokeWidth: 3));
      expect(
        sweepOf(tester),
        closeTo(2 * math.pi * (300 - 120) / 380, 0.05),
        reason: 'from the top, a share of the 120 → 500 ms hold',
      );
      await tester.pump(const Duration(milliseconds: 199));
      expect(sweepOf(tester), closeTo(2 * math.pi, 0.02));
      expect(held, 0);
      await tester.pump(const Duration(milliseconds: 11));
      expect(held, 1);
      await press.up();
      await tester.pumpAndSettle();
      expect(ring, isNot(paints..arc()));
    });

    testWidgets('letting go early takes it back over 120 ms', (tester) async {
      var held = 0;
      await tester.pumpWidget(holder(onLongPress: () => held++));
      final press = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('nav_add'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await press.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(ring, paints..arc());
      await tester.pump(const Duration(milliseconds: 21));
      expect(ring, isNot(paints..arc()));
      expect(tester.hasRunningAnimations, isFalse);
      expect(held, 0);
    });

    testWidgets('none on the rail or with reduced motion', (tester) async {
      for (final (docked, reduce) in [(false, false), (true, true)]) {
        await tester.pumpWidget(
          holder(onLongPress: () {}, docked: docked, reduceMotion: reduce),
        );
        final press = await tester.startGesture(
          tester.getCenter(find.byKey(const Key('nav_add'))),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(ring, isNot(paints..arc()), reason: '$docked $reduce');
        await press.up();
        await tester.pumpAndSettle();
      }
    });
  });
}
