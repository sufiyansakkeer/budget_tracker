// outside: P5 — the iOS control's request: taken once, fresh only, opened
// at a cold start through the router and on a return through Monivo's lock.
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/features/outside/presentation/control_launch.dart';

void main() {
  final now = DateTime(2026, 12, 18, 9, 30);
  String at(Duration ago, [String what = 'quickAdd']) =>
      '$what?at=${now.subtract(ago).millisecondsSinceEpoch}';

  group('routeFor', () {
    test('a fresh quickAdd opens Quick add over Today', () {
      expect(
        ControlLaunch.routeFor(at(const Duration(seconds: 3)), now),
        widgetAddExpensePath,
      );
    });

    test('a fresh today opens Today', () {
      expect(
        ControlLaunch.routeFor(at(Duration.zero, 'today'), now),
        AppRouter.homePath,
      );
    });

    test('stale, from the future, unknown or empty: nothing', () {
      expect(ControlLaunch.routeFor(at(const Duration(minutes: 3)), now), null);
      expect(
        ControlLaunch.routeFor(at(const Duration(minutes: -1)), now),
        null,
      );
      expect(ControlLaunch.routeFor(at(Duration.zero, 'bills'), now), null);
      expect(ControlLaunch.routeFor('quickAdd', now), null);
      expect(ControlLaunch.routeFor('', now), null);
      expect(ControlLaunch.routeFor(null, now), null);
    });
  });

  group('taking the request', () {
    late String? stored;
    late List<String> opened;
    late List<String> pending;
    late bool unlocked;
    late int reads;

    ControlLaunch launch({List<String?>? sequence}) {
      reads = 0;
      return ControlLaunch(
        read: () async {
          reads++;
          if (sequence != null) {
            final v = sequence.isEmpty ? null : sequence.removeAt(0);
            return v;
          }
          return stored;
        },
        clear: () async => stored = null,
        clock: () => now,
        unlocked: () => unlocked,
        open: opened.add,
        setPending: pending.add,
      );
    }

    setUp(() {
      stored = null;
      opened = [];
      pending = [];
      unlocked = true;
    });

    test('a cold start hands the route to the router, once', () async {
      stored = at(const Duration(seconds: 2));
      final l = launch();
      await l.takeAtStart();
      await l.takeAtStart();

      expect(pending, [widgetAddExpensePath]);
      expect(opened, isEmpty);
      expect(stored, isNull);
    });

    test('a stale request is cleared, not opened', () async {
      stored = at(const Duration(minutes: 10));
      await launch().takeAtStart();

      expect(pending, isEmpty);
      expect(stored, isNull);
    });

    test('back in the app, unlocked: opens now', () async {
      stored = at(Duration.zero);
      await launch().takeOnResume();

      expect(opened, [widgetAddExpensePath]);
      expect(pending, isEmpty);
    });

    test('back in the app behind App lock: waits for the unlock', () async {
      stored = at(Duration.zero);
      unlocked = false;
      await launch().takeOnResume();

      expect(opened, isEmpty);
      expect(pending, [widgetAddExpensePath]);
    });

    testWidgets('the retry looks once more after a moment', (tester) async {
      final l = launch(sequence: [null, at(Duration.zero)]);
      final done = l.takeOnResume();
      await tester.pump(ControlLaunch.retryAfter);
      await done;

      expect(reads, 2);
      expect(opened, [widgetAddExpensePath]);
    });

    testWidgets('nothing waiting: nothing opens', (tester) async {
      final l = launch(sequence: []);
      final done = l.takeOnResume();
      await tester.pump(ControlLaunch.retryAfter);
      await done;

      expect(reads, 2);
      expect(opened, isEmpty);
      expect(pending, isEmpty);
    });
  });
}
