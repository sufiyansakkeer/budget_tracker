import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/widgets/end_ruler.dart';

import '../../../helpers/haptics_recorder.dart';

/// The Dates screen's ruler on its own (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3, "The ruler's rules").
void main() {
  // Saturday 5 December 2026; the default end is Mon 4 Jan 2027 (31 days).
  final today = DateTime(2026, 12, 5);
  const width = 360.0;
  const trackW = width - EndRuler.padStart - EndRuler.padEnd;

  group('words', () {
    test('a date follows the app\'s year rule, unbroken', () {
      expect(
        DateWords.endValue(DateTime(2027, 1, 4), 31, today),
        'Mon 4 Jan 2027, 31 days',
      );
      expect(
        DateWords.endValue(DateTime(2026, 12, 31), 27, today, nb: false),
        'Thu 31 Dec, 27 days',
      );
      expect(DateWords.days(1, nb: false), '1 day');
    });

    test('the view that fits a length', () {
      expect(EndRuler.scaleFor(31), 0);
      expect(EndRuler.scaleFor(41), 0);
      expect(EndRuler.scaleFor(42), 1);
      expect(EndRuler.scaleFor(97), 1);
      expect(EndRuler.scaleFor(98), 2);
      expect(EndRuler.scaleFor(366), 2);
    });
  });

  group('EndRuler', () {
    late int days;
    late int view;
    late List<int> changes;
    late List<int> steps;
    late List<int> jumps;
    late int hints;
    late int ends;
    late StateSetter rebuild;

    setUp(() {
      days = 31;
      view = 42;
      changes = [];
      steps = [];
      jumps = [];
      hints = 0;
      ends = 0;
    });

    Future<void> pump(
      WidgetTester tester, {
      DateTime? start,
      bool entrance = false,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return EndRuler(
                    width: width,
                    start: start ?? today,
                    today: today,
                    days: days,
                    minDays: 2,
                    daysInView: view,
                    playEntrance: entrance,
                    onChanged: (n) {
                      changes.add(n);
                      setState(() => days = n);
                    },
                    onStep: steps.add,
                    onJump: jumps.add,
                    onPastEnd: () => hints++,
                    onDragEnd: () => ends++,
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    EndRulerState state(WidgetTester tester) =>
        tester.state<EndRulerState>(find.byType(EndRuler));
    double px(int win) => trackW / win;
    Finder knob() => find.byKey(const Key('datesEndKnob'));
    double trackLeft(WidgetTester tester) =>
        tester.getTopLeft(find.byType(EndRuler)).dx + EndRuler.padStart;

    testWidgets('a drag moves the end a day at a time and catches at a '
        'month end', (tester) async {
      await pump(tester);
      final p = px(42);
      expect(state(tester).debugKnobX, closeTo(31 * p, 0.01));

      // 5 px short of the 27th boundary (the end on 31 Dec): caught.
      await tester.drag(knob(), Offset(27 * p - 5 - 31 * p, 0));
      await tester.pumpAndSettle();
      expect(changes.last, 27);
      expect(ends, 1);
      expect(state(tester).debugKnobX, closeTo(27 * p, 0.01));

      // A day that is no catch: the nearest day.
      await tester.drag(knob(), Offset(33.2 * p - 27 * p, 0));
      await tester.pumpAndSettle();
      expect(changes.last, 33);
    });

    testWidgets('past the end it stretches a little and hints the next '
        'view once', (tester) async {
      await pump(tester);
      final p = px(42);
      final g = await tester.startGesture(tester.getCenter(knob()));
      await g.moveBy(const Offset(200, 0));
      await tester.pump();
      expect(changes.last, 42);
      expect(state(tester).debugKnobX, lessThanOrEqualTo(42 * p + 28));
      await g.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(hints, 1);
      await g.up();
      await tester.pumpAndSettle();
      expect(state(tester).debugKnobX, closeTo(42 * p, 0.01));
    });

    testWidgets('felt under the finger: days tick, a catch clicks, the '
        'band is felt once, a limit refuses', (tester) async {
      final haptics = recordHaptics(tester);
      await pump(tester);
      final p = px(42);

      // A day at a time from 31: past the slop it lands on 28 (4 weeks) and
      // 27 (a month end), each a click; 26 is a plain day, a tick.
      final down = await tester.startGesture(tester.getCenter(knob()));
      for (var i = 0; i < 5; i++) {
        await down.moveBy(Offset(-p, 0));
        await tester.pump();
      }
      await down.up();
      await tester.pumpAndSettle();
      expect(changes, [28, 27, 26]);
      expect(haptics, ['selection', 'selection', 'tick']);

      // Far past the end: into the rubber band, felt once.
      haptics.clear();
      final g = await tester.startGesture(tester.getCenter(knob()));
      for (var i = 0; i < 6; i++) {
        await g.moveBy(const Offset(80, 0));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(haptics.where((h) => h == 'edge'), hasLength(1));

      haptics.clear();
      state(tester).nudge(1);
      await tester.pumpAndSettle();
      expect(haptics, [rejectHaptic]);
    });

    testWidgets('before the shortest it stops at the shortest', (tester) async {
      await pump(tester);
      await tester.drag(knob(), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(changes.last, 2);
    });

    testWidgets('a drag stops the entrance (N13)', (tester) async {
      await pump(tester, entrance: true);
      // The entrance starts from today, at the start of the track.
      expect(state(tester).debugKnobX, 0);
      final p = px(42);
      final g = await tester.startGesture(
        Offset(trackLeft(tester) + 1, tester.getCenter(knob()).dy),
      );
      await g.moveBy(Offset(10 * p, 0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(changes.last, 10);
      expect(state(tester).debugKnobX, closeTo(10 * p, 1.5));
      await g.up();
      await tester.pumpAndSettle();
      expect(state(tester).debugKnobX, closeTo(10 * p, 0.01));
    });

    testWidgets('reduced motion: no entrance, at rest at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester, entrance: true);
      expect(state(tester).debugKnobX, closeTo(31 * px(42), 0.01));
      rebuild(() => view = 98);
      await tester.pump();
      expect(state(tester).debugKnobX, closeTo(31 * px(98), 0.01));
    });

    testWidgets('a new view moves the knob and never the end', (tester) async {
      await pump(tester);
      rebuild(() => view = 98);
      await tester.pumpAndSettle();
      expect(state(tester).debugKnobX, closeTo(31 * px(98), 0.01));
      rebuild(() => view = 380);
      await tester.pumpAndSettle();
      expect(state(tester).debugKnobX, closeTo(31 * px(380), 0.01));
      expect(changes, isEmpty);
    });

    testWidgets('an end past the view waits at the edge with its date', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      days = 60;
      await pump(tester);
      expect(
        tester.getCenter(knob()).dx,
        closeTo(trackLeft(tester) + trackW, 0.01),
      );
      expect(
        tester.getSemantics(knob()),
        containsSemantics(value: 'Tue 2 Feb 2027, 60 days'),
      );
      handle.dispose();
    });

    testWidgets('keys on the knob step, page and jump', (tester) async {
      await pump(tester);
      await tester.tap(knob());
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      expect(steps, [1, -1, 7, -7]);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      expect(jumps, [2, 366]);
    });

    testWidgets('the knob is a slider for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      final node = tester.getSemantics(knob());
      expect(
        node,
        containsSemantics(
          label: 'End date',
          value: 'Mon 4 Jan 2027, 31 days',
          increasedValue: 'Tue 5 Jan 2027, 32 days',
          decreasedValue: 'Sun 3 Jan 2027, 30 days',
          isSlider: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      node.owner!.performAction(node.id, SemanticsAction.increase);
      node.owner!.performAction(node.id, SemanticsAction.decrease);
      expect(steps, [1, -1]);
      handle.dispose();
    });
  });
}
