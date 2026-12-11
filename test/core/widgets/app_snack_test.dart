import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_snack.dart';

void main() {
  // UX-110: 33 raw showSnackBar calls with 3, 4 and 6 s durations.
  group('AppSnack', () {
    test('a plain message stays 4 s, one with an action 6 s', () {
      expect(AppSnack.bar('Saved').duration, const Duration(seconds: 4));
      expect(AppSnack.bar('Saved').action, isNull);

      final undo = AppSnack.bar(
        'Expense deleted',
        actionLabel: 'Undo',
        onAction: () {},
        actionKey: const Key('a'),
      );
      expect(undo.duration, const Duration(seconds: 6));
      expect(undo.action?.label, 'Undo');
      expect(undo.action?.key, const Key('a'));
    });

    testWidgets('a new message replaces the one on screen', (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                ctx = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      var undone = false;
      AppSnack.show(
        ctx,
        'First',
        actionLabel: 'Undo',
        onAction: () => undone = true,
      );
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);

      AppSnack.show(ctx, 'Second');
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      expect(undone, isFalse);

      // The plain one is gone after 4 s.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsNothing);
    });

    testWidgets('the action runs from the snackbar', (tester) async {
      final key = GlobalKey<ScaffoldMessengerState>();
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: key,
          home: const Scaffold(body: SizedBox()),
        ),
      );
      var retried = 0;
      AppSnack.showOn(
        key.currentState!,
        "Couldn't save the bill. Try again.",
        actionLabel: 'Retry',
        onAction: () => retried++,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(retried, 1);
    });

    testWidgets('reduced motion: in place, but still 4 s (spec §5)', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final key = GlobalKey<ScaffoldMessengerState>();
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: key,
          home: const Scaffold(body: SizedBox()),
        ),
      );
      AppSnack.showOn(key.currentState!, 'First');
      await tester.pump();
      expect(find.text('First'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);

      // A new one replaces it at once.
      AppSnack.showOn(key.currentState!, 'Second');
      await tester.pump();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pump(const Duration(milliseconds: 3900));
      expect(find.text('Second'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(find.text('Second'), findsNothing);
    });
  });

  group('AppSnack.presentUndo (spec §5 demo 8)', () {
    Future<ScaffoldMessengerState> pump(
      WidgetTester tester, {
      bool reduce = false,
      bool screenReader = false,
    }) async {
      if (screenReader) {
        // On the platform, so the messenger above the app's builder sees
        // it too.
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(accessibleNavigation: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      if (screenReader) {
        // On the platform, so the messenger above the app's builder sees
        // it too.
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(accessibleNavigation: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      final key = GlobalKey<ScaffoldMessengerState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          scaffoldMessengerKey: key,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
            child: child!,
          ),
          home: const Scaffold(body: SizedBox()),
        ),
      );
      return key.currentState!;
    }

    void show(ScaffoldMessengerState m, {VoidCallback? onUndo}) =>
        AppSnack.presentUndo(
          m,
          message: const TextSpan(
            children: [
              TextSpan(text: 'Dinner ₹250 added. Left today '),
              TextSpan(text: '₹318.18'),
            ],
          ),
          onUndo: onUndo ?? () {},
        );

    double countdown(WidgetTester tester) => tester
        .widget<Transform>(find.byKey(const Key('undoCountdown')))
        .transform
        .storage[0];

    double rise(WidgetTester tester) {
      final t = tester.widget<Transform>(
        find
            .ancestor(
              of: find.textContaining('Dinner', findRichText: true),
              matching: find.byType(Transform),
            )
            .first,
      );
      return t.transform.getTranslation().y;
    }

    testWidgets('rises in, counts down 4 s linearly, then drops out', (
      tester,
    ) async {
      final m = await pump(tester);
      show(m);
      await tester.pump();
      await tester.pump();
      // Starts 16 dp low and settles over 200 ms.
      expect(rise(tester), closeTo(16, 0.5));
      await tester.pump(const Duration(milliseconds: 200));
      expect(rise(tester), 0);

      final a = countdown(tester);
      await tester.pump(const Duration(seconds: 1));
      final b = countdown(tester);
      await tester.pump(const Duration(seconds: 1));
      final c = countdown(tester);
      expect(a - b, closeTo(0.25, 0.02));
      expect(b - c, closeTo(a - b, 0.001));

      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.textContaining('Dinner', findRichText: true), findsOneWidget);
      // Countdown done: it drops 16 dp and fades over 160 ms, then goes.
      await tester.pump(const Duration(milliseconds: 80));
      expect(rise(tester), greaterThan(0));
      expect(rise(tester), lessThan(16));
      await tester.pumpAndSettle();
      expect(find.textContaining('Dinner', findRichText: true), findsNothing);
    });

    testWidgets('reduced motion: in place, but the countdown still runs', (
      tester,
    ) async {
      final m = await pump(tester, reduce: true);
      show(m);
      await tester.pump();
      await tester.pump();
      expect(rise(tester), 0);
      // The countdown's first tick is the next frame.
      await tester.pump(const Duration(milliseconds: 16));
      final a = countdown(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(a - countdown(tester), closeTo(0.5, 0.02));
      await tester.pump(const Duration(seconds: 2));
      // Gone at once when it ends.
      await tester.pump();
      expect(find.textContaining('Dinner', findRichText: true), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('Undo is 48 dp and runs once, closing it', (tester) async {
      final m = await pump(tester);
      var undone = 0;
      show(m, onUndo: () => undone++);
      await tester.pump();
      // The entrance's first tick is the next frame.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 300));
      final undo = find.byKey(const Key('undoAddAction'));
      expect(tester.getSize(undo).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(undo).width, greaterThanOrEqualTo(64));
      await tester.tap(undo);
      await tester.pump();
      expect(undone, 1);
      // It leaves over its 160 ms exit instead of vanishing.
      expect(find.textContaining('Dinner', findRichText: true), findsOneWidget);
      await tester.tap(undo, warnIfMissed: false);
      await tester.pump(AppSnack.undoExit);
      // Done only once time passes the duration: one more frame.
      await tester.pump(const Duration(milliseconds: 16));
      expect(undone, 1);
      expect(find.textContaining('Dinner', findRichText: true), findsNothing);
    });

    testWidgets('Android "Remove animations": Undo still stays 4 s', (
      tester,
    ) async {
      // The platform flag, not MediaQuery: it is what makes Flutter run
      // normal controllers at 0.05× their duration.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final m = await pump(tester);
      show(m);
      await tester.pump();
      // The countdown's first tick is the next frame.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining('Dinner', findRichText: true), findsOneWidget);
      expect(countdown(tester), closeTo(0.5, 0.02));
      await tester.pump(const Duration(seconds: 2));
      // Then its 160 ms exit, which also runs at full length.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(AppSnack.undoExit);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.textContaining('Dinner', findRichText: true), findsNothing);
    });

    testWidgets('with a screen reader it waits for Undo', (tester) async {
      final m = await pump(tester, screenReader: true);
      show(m);
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(find.textContaining('Dinner', findRichText: true), findsOneWidget);
      expect(find.byKey(const Key('undoCountdown')), findsNothing);
      m.removeCurrentSnackBar();
      await tester.pump();
    });

    testWidgets('a plain message waits for the Undo; a later one still '
        'uses the usual transition', (tester) async {
      final m = await pump(tester);
      show(m);
      await tester.pump();
      AppSnack.showOn(m, 'Saved');
      await tester.pump();
      // The Undo stays: a plain message never takes it away.
      expect(find.textContaining('Dinner', findRichText: true), findsOneWidget);
      expect(find.text('Saved'), findsNothing);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(AppSnack.undoDuration);
      await tester.pump(AppSnack.undoExit);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.textContaining('Dinner', findRichText: true), findsNothing);
      expect(find.text('Saved'), findsOneWidget);

      AppSnack.showOn(m, 'Exported');
      // The waiting one goes; the new one fades in over 200 ms.
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Exported'), findsOneWidget);
    });

    testWidgets('an action replaces the Undo, as any other', (tester) async {
      final m = await pump(tester);
      show(m);
      await tester.pump();
      AppSnack.showOn(m, 'Saved', actionLabel: 'Open', onAction: () {});
      await tester.pump();
      expect(find.textContaining('Dinner', findRichText: true), findsNothing);
      expect(find.text('Saved'), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
    });
  });

  test('every snackbar in lib goes through AppSnack', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('app_snack.dart')) continue;
      final source = entity.readAsStringSync();
      for (final raw in const [
        'showSnackBar(',
        'SnackBar(',
        'SnackBarAction(',
      ]) {
        // `undoSnackBar(` and `_makeActiveSnackBar(` build theirs with
        // AppSnack.bar; only the raw constructors and calls count.
        final pattern = RegExp(r'(?<![A-Za-z_])' + RegExp.escape(raw));
        if (pattern.hasMatch(source)) offenders.add('${entity.path}: $raw');
      }
    }
    expect(offenders, isEmpty);
  });
}
