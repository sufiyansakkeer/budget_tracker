import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/widgets/change_motion.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/home_day_hold.dart';
import 'package:monivo/features/dashboard/presentation/line/line_motion.dart';
import 'package:monivo/features/dashboard/presentation/line/the_sum.dart';

import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';
import 'home_harness.dart';

/// The December budget on [day] (spec §8), from the real calculator.
SafeToSpendEntity _entity({
  double period = 6000,
  double today = 300,
  DateTime? day,
}) => safeToSpend(
  budgetId: 'december',
  name: 'December',
  amount: 30000,
  start: homeStart,
  end: homeEnd,
  today: day ?? homeToday,
  periodSpent: period,
  todaySpent: today,
  commitments: [
    bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
  ],
  unlinked: const UnlinkedCommitmentSummary(count: 1, total: 649),
  reserved: 1000,
  savings: 2000,
);

/// Thursday 10 December, nothing spent yet: ₹895.23 (spec §8, "Day close /
/// midnight demo").
DashboardLoaded _nextDay() => homeState(
  HomeScenario.morning,
  entity: _entity(period: 6000, today: 0, day: DateTime(2026, 12, 10)),
  todayExpenses: const [],
);

/// Emits [s]; the bloc's stream delivers it on the next pump, which then
/// schedules the frame that builds it.
Future<void> _emit(
  WidgetTester tester,
  StaticDashboardBloc bloc,
  DashboardState s,
) async {
  // ignore: invalid_use_of_protected_member
  bloc.emit(s);
  await tester.pump();
}

/// Notifies the day bus and lets it deliver.
Future<void> _dayChanged(WidgetTester tester) async {
  RefreshBuses.day.notifyChanged();
  await tester.pump();
}

Finder _closed() =>
    find.textContaining('Closed ₹568.18 under', findRichText: true);

void main() {
  // Just after midnight, the morning of Thursday 10 December.
  setUp(() => HomeDayHold.clock = () => DateTime(2026, 12, 10, 0, 0, 1));
  tearDown(() => HomeDayHold.clock = DateTime.now);

  testWidgets('day close then midnight: closes, dwells 700 ms, steps a day', (
    tester,
  ) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.home));
    expect(_closed(), findsNothing);

    // The watcher saw the date change: the day that ended closes.
    await _dayChanged(tester);
    await tester.pump();
    expect(_closed(), findsOneWidget);

    // The reload lands during the dwell: the closed day stays on screen.
    await _emit(tester, bloc, _nextDay());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(_closed(), findsOneWidget);
    expect(find.text('Nothing yet'), findsNothing);

    // After 700 ms the new day arrives: the figure rolls, the platform
    // refills and the days step one nearer.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.byKey(const Key('figureRollDigit')), findsWidgets);
    await tester.pumpAndSettle();
    expect(_closed(), findsNothing);
    // The new day's figure, and the bracket saying all of it is left.
    expect(find.textContaining('895', findRichText: true), findsNWidgets(2));
    expect(find.text('₹895.23 left today', findRichText: true), findsOneWidget);
    expect(find.text('Nothing yet'), findsOneWidget);
    // Coming up counts from the new day.
    expect(find.text('Tue 15 Dec, in 5 days'), findsWidgets);
  });

  testWidgets('a slow reload: the closed day stays closed until it lands', (
    tester,
  ) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.home));
    await _dayChanged(tester);
    await tester.pump();
    expect(_closed(), findsOneWidget);
    // Well past the 700 ms dwell, still no new figures: never back to
    // "left today" for a day that has ended.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(_closed(), findsOneWidget);
    expect(
      find.textContaining('₹568.18 left today', findRichText: true),
      findsNothing,
    );
    await _emit(tester, bloc, _nextDay());
    await tester.pump();
    await tester.pumpAndSettle();
    expect(_closed(), findsNothing);
    expect(find.text('Nothing yet'), findsOneWidget);
  });

  testWidgets('the bus after Home already shows the new day closes nothing', (
    tester,
  ) async {
    // Another reload got the new day on screen before the day bus fired.
    final bloc = await pumpHome(tester, homeState(HomeScenario.home));
    await _emit(tester, bloc, _nextDay());
    await tester.pump(); // the old day closes (it did end)
    await tester.pump(LineMotion.closeDwell);
    await tester.pumpAndSettle();
    expect(find.text('Nothing yet'), findsOneWidget);
    await _dayChanged(tester);
    await tester.pump();
    expect(find.textContaining('Closed', findRichText: true), findsNothing);

    // The next night the new day still closes.
    HomeDayHold.clock = () => DateTime(2026, 12, 11, 0, 0, 1);
    await _dayChanged(tester);
    await tester.pump();
    expect(
      find.textContaining('Closed ₹895.23 under', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('the next morning (resumed after a night away) shows the new '
      'day at once, no flash of yesterday\'s close', (tester) async {
    HomeDayHold.clock = () => DateTime(2026, 12, 10, 7, 30);
    final bloc = await pumpHome(tester, homeState(HomeScenario.home));
    await _dayChanged(tester);
    await tester.pump();
    expect(_closed(), findsNothing);
    await _emit(tester, bloc, _nextDay());
    await tester.pump();
    expect(_closed(), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Nothing yet'), findsOneWidget);
  });

  testWidgets('a fresh day shown first, then the bus: no close', (
    tester,
  ) async {
    await pumpHome(tester, _nextDay());
    await _dayChanged(tester);
    await tester.pump();
    expect(find.textContaining('Closed', findRichText: true), findsNothing);
  });

  testWidgets('a reload of the next day without the bus still closes first', (
    tester,
  ) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.home));
    await _emit(tester, bloc, _nextDay());
    await tester.pump();
    expect(_closed(), findsOneWidget);
    await tester.pump(LineMotion.closeDwell);
    await tester.pumpAndSettle();
    expect(_closed(), findsNothing);
    expect(find.text('Nothing yet'), findsOneWidget);
  });

  testWidgets('a day that ended over closes too (the spec)', (tester) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.over));
    await _dayChanged(tester);
    await tester.pump();
    expect(
      find.textContaining('Closed ₹131.82 over', findRichText: true),
      findsOneWidget,
    );
    await _emit(tester, bloc, _nextDay());
    await tester.pump(LineMotion.closeDwell);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Nothing yet'), findsOneWidget);
  });

  testWidgets('reduced motion keeps a shorter dwell, then jumps', (
    tester,
  ) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.home));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures.allOn;
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await _dayChanged(tester);
    await _emit(tester, bloc, _nextDay());
    await tester.pump();
    expect(_closed(), findsOneWidget);
    await tester.pump(LineMotion.closeDwellReduced);
    await tester.pump();
    expect(_closed(), findsNothing);
    // No roll: the new figure is in place at once.
    expect(find.byKey(const Key('figureRollDigit')), findsNothing);
    expect(find.text('Nothing yet'), findsOneWidget);
  });

  testWidgets('tomorrow\'s figure fades, not its words', (tester) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.home));
    await _emit(
      tester,
      bloc,
      homeState(
        HomeScenario.home,
        todayExpenses: [
          ...homeTodayExpenses(HomeScenario.home),
          TodayExpense(expense: homeExpense('dinner', 'Dinner', 250, 19, 45)),
        ],
        entity: _entity(period: 6250, today: 550),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // The lowest opacity among [f]'s fades inside the sum.
    double faded(Finder f) => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: f, matching: find.byType(FadeTransition)),
        )
        .map((t) => t.opacity.value)
        .fold(1.0, (a, b) => a < b ? a : b);
    expect(faded(find.text('₹883.33')), lessThan(1));
    expect(faded(find.text('Tomorrow and every day after, about')), 1);
    await tester.pumpAndSettle();
    expect(faded(find.text('₹883.33')), 1);
  });

  testWidgets('content under a block that grew glides to its place', (
    tester,
  ) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.morning));
    final glideBox = find.descendant(
      of: find.ancestor(of: find.byType(TheSum), matching: find.byType(Glide)),
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_GlideBox',
      ),
    );
    RenderGlide box() => tester.renderObject<RenderGlide>(glideBox);
    // Where the sum is laid out, and where it is seen.
    double laidOut() => tester.getTopLeft(glideBox).dy;
    double seen() => tester.getTopLeft(find.byType(TheSum)).dy;
    final y0 = laidOut();
    expect(seen(), y0);

    // The first expense of the day: a row replaces "Nothing spent yet".
    await _emit(
      tester,
      bloc,
      homeState(
        HomeScenario.home,
        todayExpenses: homeTodayExpenses(HomeScenario.home).take(1).toList(),
        entity: _entity(period: 5760, today: 60),
      ),
    );
    await tester.pump();
    final y1 = laidOut();
    expect((y1 - y0).abs(), greaterThan(0.5));
    // Painted where it was, then glides home over 200 ms.
    expect(seen(), closeTo(y0, 0.5));
    expect(box().shift, closeTo(y0 - y1, 0.5));
    await tester.pump(); // the glide's first tick
    await tester.pump(const Duration(milliseconds: 100));
    expect(box().shift.abs(), inExclusiveRange(0, (y0 - y1).abs()));
    await tester.pump(const Duration(milliseconds: 101));
    expect(box().shift, 0);
    expect(seen(), y1);
  });
}
