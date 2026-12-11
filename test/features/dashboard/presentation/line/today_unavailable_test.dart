import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/line/today_block.dart';

/// Today's slot when the figures can't be worked out, and how figures that
/// come back land in it (the spec).
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool reduced = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(400, 800),
            disableAnimations: reduced,
          ),
          child: Scaffold(body: child),
        ),
      ),
    );
  }

  group('TodayBlockUnavailable', () {
    testWidgets('says so at heading size, with why, and never an amount', (
      tester,
    ) async {
      await pump(
        tester,
        TodayBlockUnavailable(
          budgetName: 'December',
          onRetry: () async => false,
        ),
      );
      expect(find.text(TodayUnavailableCopy.label), findsOneWidget);
      expect(find.text(TodayUnavailableCopy.title), findsOneWidget);
      expect(
        find.text(
          'December’s figures couldn’t be read, so there’s no amount for '
          'today. Expenses you add are still saved.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('₹'), findsNothing);
    });

    testWidgets('Try again says so at once, then when it tried', (
      tester,
    ) async {
      final previous = TodayBlockUnavailable.clock;
      TodayBlockUnavailable.clock = () => DateTime(2026, 12, 9, 14, 5);
      addTearDown(() => TodayBlockUnavailable.clock = previous);
      final done = Completer<bool>();
      var calls = 0;
      await pump(
        tester,
        TodayBlockUnavailable(
          budgetName: 'December',
          onRetry: () {
            calls++;
            return done.future;
          },
        ),
      );

      await tester.tap(find.byKey(const Key('todayTryAgain')));
      await tester.pump();
      expect(find.text(TodayUnavailableCopy.tryingAgain), findsOneWidget);
      // A second tap while it tries does nothing.
      await tester.tap(find.byKey(const Key('todayTryAgain')));
      expect(calls, 1);

      done.complete(false);
      await tester.pumpAndSettle();
      expect(find.text(TodayUnavailableCopy.tryAgain), findsOneWidget);
      expect(
        find.text('Tried again at 2:05 PM. Still can’t be worked out.'),
        findsOneWidget,
      );
    });

    testWidgets('figures that come back are not "Still can’t be worked '
        'out": the view leaves saying nothing more', (tester) async {
      final done = Completer<bool>();
      await pump(
        tester,
        TodayBlockUnavailable(
          budgetName: 'December',
          onRetry: () => done.future,
        ),
      );
      await tester.tap(find.byKey(const Key('todayTryAgain')));
      await tester.pump();
      done.complete(true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('todayTriedAt')), findsNothing);
      expect(find.textContaining('Tried again'), findsNothing);
    });
  });

  group('TodaySlot', () {
    Widget slot(Key key) => TodaySlot(child: SizedBox(key: key, height: 40));

    testWidgets('the figure lands where the message was, within 240 ms', (
      tester,
    ) async {
      await pump(tester, slot(const ValueKey('paused')));
      await pump(tester, slot(const ValueKey('hero')));

      // The message leaves first; the figure waits for it.
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byKey(const ValueKey('paused')), findsOneWidget);
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.byKey(const ValueKey('hero')),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        0,
      );

      // 60 + 180 = 240 ms: the switch is done, nothing over 300 ms.
      await tester.pump(const Duration(milliseconds: 180));
      expect(find.byKey(const ValueKey('paused')), findsNothing);
      expect(find.byKey(const ValueKey('hero')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.byKey(const ValueKey('hero')),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        1,
      );
    });

    testWidgets('with reduced motion it only cross-fades, in 120 ms', (
      tester,
    ) async {
      await pump(tester, slot(const ValueKey('paused')), reduced: true);
      await pump(tester, slot(const ValueKey('hero')), reduced: true);

      expect(
        find.descendant(
          of: find.byType(TodaySlot),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
      await tester.pump(const Duration(milliseconds: 130));
      expect(find.byKey(const ValueKey('paused')), findsNothing);
      expect(find.byKey(const ValueKey('hero')), findsOneWidget);
    });
  });
}
