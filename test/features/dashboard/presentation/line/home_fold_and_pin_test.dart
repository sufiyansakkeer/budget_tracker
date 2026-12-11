import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';

import '../widgets/home_spec_fixtures.dart';
import 'home_harness.dart';

/// The spec: Coming up shows the next week (and anything not set aside),
/// the rest folds under one row; today's answer pins to the top once its
/// figure scrolls away.
void main() {
  group('Coming up fold', () {
    // Today is Wed 9 Dec: 15 Dec is within a week, 25 and 28 Dec are not.
    final stops = [
      ...homeStops(HomeScenario.home).where((s) => s.kind != LineStopKind.end),
      LineStop(
        day: DateTime(2026, 12, 25),
        kind: LineStopKind.bill,
        title: 'Rent',
        amount: 9000,
        id: 'rent',
      ),
      LineStop(
        day: DateTime(2026, 12, 28),
        kind: LineStopKind.bill,
        title: 'Gym',
        amount: 1200,
        id: 'gym',
      ),
      LineStop(day: homeEnd, kind: LineStopKind.end, title: ''),
    ];

    testWidgets('later bills fold under one row that names them, and it '
        'opens in place', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpHome(tester, homeState(HomeScenario.home, stops: stops));

      // Within the week, and the bill not set aside, show.
      expect(find.text('Electricity'), findsOneWidget);
      expect(find.text('Netflix'), findsOneWidget);
      // Later ones are named on the fold, not listed.
      final fold = find.byKey(const Key('comingUpFold'));
      expect(fold, findsOneWidget);
      expect(find.text('2 more by 28 Dec: Rent, Gym'), findsOneWidget);
      expect(find.byKey(const Key('comingUpMore')), findsNothing);
      expect(
        tester
            .getSemantics(fold)
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isExpanded),
        isFalse,
      );

      await tester.tap(fold);
      await tester.pumpAndSettle();
      final more = find.byKey(const Key('comingUpMore'));
      expect(more, findsOneWidget);
      expect(
        find.descendant(of: more, matching: find.text('Rent')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: more, matching: find.text('Gym')),
        findsOneWidget,
      );
      expect(
        tester
            .getSemantics(fold)
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isExpanded),
        isTrue,
      );

      // And closes again.
      await tester.tap(fold);
      await tester.pumpAndSettle();
      expect(more, findsNothing);
      handle.dispose();
    });

    testWidgets('nothing past the week: no fold', (tester) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      expect(find.byKey(const Key('comingUpFold')), findsNothing);
    });
  });

  group('today pinned', () {
    final pin = find.byKey(const Key('todayPin'));

    testWidgets('appears once the figure has scrolled away and goes when it '
        'is back, never read twice', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpHome(
        tester,
        homeState(HomeScenario.home),
        size: const Size(360, 480),
      );
      expect(pin, findsNothing);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(pin, findsOneWidget);
      expect(
        find.descendant(of: pin, matching: find.textContaining('left today')),
        findsOneWidget,
      );
      // It repeats the figure, so a screen reader skips it.
      expect(
        find
            .bySemanticsLabel(RegExp('left today'))
            .evaluate()
            .where(
              (e) => find
                  .ancestor(
                    of: find.byElementPredicate((x) => x == e),
                    matching: pin,
                  )
                  .evaluate()
                  .isNotEmpty,
            ),
        isEmpty,
      );

      await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(pin, findsNothing);
      handle.dispose();
    });
  });
}
