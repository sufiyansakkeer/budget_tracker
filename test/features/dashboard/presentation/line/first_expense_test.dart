import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/change_motion.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';

import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';
import 'home_harness.dart';

/// The day's first expense arrives on Home as every later one does.
void main() {
  final first = homeTodayExpenses(HomeScenario.home).first;
  final row = find.byKey(ValueKey('recent_${first.expense.id}'));
  final aside = find.byKey(const Key('spentTodayAside'));
  Finder inAside(String text) =>
      find.descendant(of: aside, matching: find.text(text));

  Future<void> emit(
    WidgetTester tester,
    StaticDashboardBloc bloc,
    DashboardState s,
  ) async {
    // ignore: invalid_use_of_protected_member
    bloc.emit(s);
    await tester.pump();
    await tester.pump();
  }

  DashboardLoaded spent() =>
      homeState(HomeScenario.home, todayExpenses: [first]);

  double rowOpacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find.ancestor(of: row, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;

  testWidgets('its row fades in and "Nothing yet" rolls to the amount', (
    tester,
  ) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.morning));
    expect(inAside('Nothing yet'), findsOneWidget);
    final end = tester.getTopRight(aside).dx;

    await emit(tester, bloc, spent());
    await tester.pump(const Duration(milliseconds: 40));
    expect(rowOpacity(tester), inExclusiveRange(0, 1));
    expect(inAside('Nothing yet'), findsOneWidget);
    expect(inAside('₹300'), findsOneWidget);
    // Both end where the row does, so nothing jumps sideways.
    expect(tester.getTopRight(inAside('Nothing yet')).dx, closeTo(end, 0.5));
    expect(tester.getTopRight(inAside('₹300')).dx, closeTo(end, 0.5));

    await tester.pumpAndSettle();
    expect(rowOpacity(tester), 1);
    expect(inAside('Nothing yet'), findsNothing);
    expect(inAside('₹300'), findsOneWidget);
  });

  testWidgets('reduced motion: both at once', (tester) async {
    final bloc = await pumpHome(tester, homeState(HomeScenario.morning));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await emit(tester, bloc, spent());
    expect(rowOpacity(tester), 1);
    expect(inAside('Nothing yet'), findsNothing);
    expect(inAside('₹300'), findsOneWidget);
  });

  group('a roll while something leaves in front', () {
    Future<void> show(WidgetTester tester, String text) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RollingText(text, style: const TextStyle(), rollsWords: true),
        ),
      ),
    );

    testWidgets('waits, and a second change rolls from what was on screen', (
      tester,
    ) async {
      await show(tester, 'Nothing yet');
      MotionHold.hold(const Duration(milliseconds: 160));
      await show(tester, '₹120');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Nothing yet'), findsOneWidget);
      await show(tester, '₹1,240');
      expect(find.text('Nothing yet'), findsOneWidget);
      expect(find.text('₹120'), findsNothing);

      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      expect(find.text('₹1,240'), findsOneWidget);
      expect(find.text('Nothing yet'), findsNothing);
    });

    testWidgets('gone before the hold ends: nothing throws', (tester) async {
      await show(tester, 'Nothing yet');
      MotionHold.hold(const Duration(milliseconds: 160));
      await show(tester, '₹120');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });
  });

  group('a later expense, ₹120 → ₹370', () {
    DashboardLoaded spentToday(double amount) => homeState(
      HomeScenario.home,
      entity: safeToSpend(
        budgetId: 'december',
        name: 'December',
        amount: 30000,
        start: homeStart,
        end: homeEnd,
        today: homeToday,
        periodSpent: 5700 + amount,
        todaySpent: amount,
        reserved: 1000,
        savings: 2000,
      ),
      todayExpenses: [first],
    );

    for (final (name, held, direction) in [
      ('', false, TextDirection.ltr),
      (', waiting for a sheet to drop first', true, TextDirection.ltr),
      (', right to left', false, TextDirection.rtl),
    ]) {
      testWidgets('nothing below moves while the amount rolls$name', (
        tester,
      ) async {
        final bloc = await pumpHome(
          tester,
          spentToday(120),
          textDirection: direction,
        );
        final size = tester.getSize(aside);
        final below = tester.getTopLeft(row).dy;
        if (held) MotionHold.hold(const Duration(milliseconds: 160));
        await emit(tester, bloc, spentToday(370));
        var rolled = false;
        for (var i = 0; i < 40; i++) {
          rolled |= inAside('1').evaluate().isNotEmpty;
          expect(tester.getTopLeft(row).dy, below, reason: 'frame $i');
          expect(tester.getSize(aside).height, size.height);
          expect(tester.getSize(aside).width, closeTo(size.width, 1));
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(rolled, isTrue, reason: 'it rolled digit by digit');
        expect(inAside('₹370'), findsOneWidget);
        expect(inAside('1'), findsNothing);
      });
    }
  });
}
