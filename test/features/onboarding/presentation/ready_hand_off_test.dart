import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/presentation/widgets/money_map.dart';
import 'package:monivo/features/dashboard/presentation/line/today_block.dart';
import 'package:monivo/features/dashboard/presentation/line/today_rows.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/handoff/ready_hand_off.dart';
import 'package:monivo/features/onboarding/presentation/widgets/ready_step_widget.dart';

import 'ready_harness.dart';

/// Ready → Home (the spec, `design-artifacts/onboarding/HANDOVER.md` §3 and
/// §6): the hero is where Home draws it, the layer survives the route
/// change and leaves once Home has loaded, the result is said once, and
/// reduced motion fades Home in.
void main() {
  final layer = find.byKey(ReadyHandOff.layerKey);
  final createButton = find.byKey(const Key('createBudgetButton'));
  final readyHero = find.byKey(const Key('readyHero'));
  final layerHero = find.descendant(
    of: layer,
    matching: find.byType(ReadyHero),
  );
  final homeHero = find.descendant(
    of: find.byType(DashboardScreen),
    matching: find.byType(TodayBlock),
  );

  double opacityAbove(WidgetTester tester, Finder f) => tester
      .widgetList<Opacity>(find.ancestor(of: f, matching: find.byType(Opacity)))
      .fold(1.0, (a, o) => a * o.opacity);

  testWidgets('the hero matches Home’s Today block for the same draft', (
    tester,
  ) async {
    final bloc = readyBloc();
    await pumpReadyApp(tester, bloc);
    final ready = tester.getRect(readyHero);

    await tester.tap(createButton);
    await tester.pump();
    // The layer draws Home's hero starting from Ready's.
    expect(ReadyHandOff.debugHeroFrom, ready);
    final drawn = tester.getRect(layerHero);
    await pumpFor(tester, 1500);
    await tester.pumpAndSettle();

    final home = tester.getRect(homeHero);
    // Ready's hero is Home's block at the same width, start and height ...
    expect(ready.left, home.left);
    expect(ready.width, home.width);
    expect(ready.height, closeTo(home.height, 0.01));
    // ... sitting under the heading, so Home's glides up from it into
    // exactly Home's place.
    expect(ready.top, greaterThan(home.top));
    expect(drawn, home);
  });

  testWidgets('the hand-off ends with the layer gone, Home showing and the '
      'result said once', (tester) async {
    final said = recordAnnouncements(tester);
    final bloc = readyBloc();
    await pumpReadyApp(tester, bloc);

    // With the keyboard up for the name.
    await tester.tap(find.byKey(const Key('readyNameField')));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(createButton);
    await tester.pump();
    // First frame: the keyboard is dropped, the layer is in, Ready's hero
    // and CTA are drawn by it, and it takes no taps.
    expect(tester.testTextInput.isVisible, isFalse);
    expect(layer, findsOneWidget);
    expect(opacityAbove(tester, readyHero), 0);
    expect(opacityAbove(tester, createButton), 0);
    expect(
      find.descendant(of: layer, matching: find.byType(IgnorePointer)),
      findsWidgets,
    );

    // Mid-way, Home's chip is seating and the budget is written; Home's
    // route is behind the layer.
    await pumpFor(tester, 200);
    expect(
      find.descendant(of: layer, matching: find.text('December')),
      findsOneWidget,
    );
    await pumpFor(tester, 1500);
    await tester.pumpAndSettle();

    expect(layer, findsNothing);
    expect(homeHero, findsOneWidget);
    expect(said, ['December created. Today’s Safe Spending is ₹967.74.']);
  });

  testWidgets('the tap’s frame builds only what shows at once; Home’s later '
      'sections are built just before they settle in', (tester) async {
    final bloc = readyBloc();
    await pumpReadyApp(tester, bloc);
    Finder inLayer(Type t) =>
        find.descendant(of: layer, matching: find.byType(t));

    await tester.tap(createButton);
    await tester.pump();
    expect(layerHero, findsOneWidget);
    expect(inLayer(SpentTodayHeading), findsNothing);
    expect(inLayer(MoneyMap), findsNothing);

    await pumpFor(tester, 200);
    expect(inLayer(SpentTodayHeading), findsOneWidget);
    expect(inLayer(MoneyMap), findsOneWidget);
    await pumpFor(tester, 1500);
    await tester.pumpAndSettle();
  });

  testWidgets('Home’s page is opened only once the timeline has played, so '
      'its build never lands mid-animation', (tester) async {
    final bloc = readyBloc();
    await pumpReadyApp(tester, bloc);

    await tester.tap(createButton);
    await tester.pump();
    // The budget is written well before the timeline ends ...
    await pumpFor(tester, 200);
    expect(bloc.state.status, OnboardingStatus.success);
    expect(find.byType(DashboardScreen), findsNothing);

    // ... and Home's page is built after it.
    await pumpFor(tester, 250);
    expect(find.byType(DashboardScreen), findsOneWidget);
    await pumpFor(tester, 1500);
    await tester.pumpAndSettle();
    expect(layer, findsNothing);
  });

  testWidgets('a start still to come says when it starts', (tester) async {
    final said = recordAnnouncements(tester);
    final bloc = readyBloc(start: DateTime(2026, 12, 7));
    await pumpReadyApp(tester, bloc);
    await tester.tap(createButton);
    await pumpFor(tester, 1500);
    await tester.pumpAndSettle();
    expect(said, ['December created. ₹967.74 a day from Monday 7 December.']);
  });

  testWidgets('reduced motion: Home fades in over Ready, then the same end', (
    tester,
  ) async {
    final said = recordAnnouncements(tester);
    final bloc = readyBloc();
    await pumpReadyApp(tester, bloc, reduced: true);

    await tester.tap(createButton);
    await tester.pump();
    // Ready stays whole underneath (no leaving moves); the CTA is busy.
    expect(opacityAbove(tester, readyHero), 1);
    expect(layer, findsOneWidget);
    double layerOpacity() => tester
        .widget<Opacity>(
          find.descendant(of: layer, matching: find.byType(Opacity)).first,
        )
        .opacity;
    expect(layerOpacity(), lessThan(0.2));
    await tester.pump(const Duration(milliseconds: 80));
    expect(layerOpacity(), inInclusiveRange(0.3, 0.7));
    await tester.pump(const Duration(milliseconds: 100));
    expect(layerOpacity(), 1);

    await pumpFor(tester, 1500);
    await tester.pumpAndSettle();
    expect(layer, findsNothing);
    expect(homeHero, findsOneWidget);
    expect(said, hasLength(1));
    expect(bloc.state.status, OnboardingStatus.success);
  });
}
