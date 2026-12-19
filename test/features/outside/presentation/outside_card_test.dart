import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/presentation/outside_card.dart';
import 'package:monivo/features/outside/presentation/outside_window_copy.dart';
import 'package:monivo/features/outside/presentation/outside_window_source.dart';

import '../../../helpers/haptics_recorder.dart';
import 'outside_window_fakes.dart';

/// The shortcuts' result card (IMPLEMENT.md §3.3, §3.4): what it says in
/// each state, and how it leaves.
void main() {
  /// Pumps the card and lets the save and its figures come in.
  Future<_Card> pumpCard(
    WidgetTester tester, {
    required FakeWindowSource source,
    OutsideRequest? request,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final card = _Card();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: OutsideCard(
          launch: CardWorld.card(request ?? CardWorld.lunch()),
          source: source,
          onClosed: () => card.closed++,
          onChange: (r, currency) => card.changed.add((r, currency)),
          onOpenApp: card.opened.add,
          onShown: () => card.shown++,
        ),
      ),
    );
    if (settle) {
      // The save, its figures, then the card's 200 ms entrance.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 300));
    }
    return card;
  }

  OutsideCardState stateOf(WidgetTester tester) =>
      tester.state<OutsideCardState>(find.byType(OutsideCard));

  String title(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('outsideCardTitle'))).data!;

  String spoken(WidgetTester tester) =>
      tester.getSemantics(find.byKey(const Key('outsideCardWords'))).label;

  testWidgets('the world: ₹868.18 a day, ₹568.18 left before Lunch', (
    tester,
  ) async {
    final before = CardWorld.figures(300);
    expect(before.dailySafeToSpend, closeTo(868.18, 0.005));
    expect(before.remainingToday, closeTo(568.18, 0.005));
    expect(CardWorld.figures(420).remainingToday, closeTo(448.18, 0.005));
    expect(CardWorld.figures(920).overToday, closeTo(51.82, 0.005));
  });

  testWidgets('says "Adding Lunch ₹120…" while the save runs', (tester) async {
    recordHaptics(tester);
    final source = FakeWindowSource()..holdRecord = Completer();
    final card = await pumpCard(tester, source: source);

    expect(title(tester), 'Adding Lunch ₹120…');
    expect(stateOf(tester).phase, OutsideCardPhase.adding);
    expect(card.shown, 1);
    // Undo isn't offered until the save is in.
    final undo = find.byKey(const Key('outsideCardUndo'));
    await tester.tap(undo, warnIfMissed: false);
    await tester.pump();
    expect(source.undone, isEmpty);

    source.holdRecord!.complete();
    await tester.pump();
    await tester.pump();
    expect(stateOf(tester).phase, OutsideCardPhase.added);
  });

  testWidgets('recorded: what was added, the new left, and Undo', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final haptics = recordHaptics(tester);
    final source = FakeWindowSource();
    final card = await pumpCard(tester, source: source);

    expect(source.recorded.single.key, 'tap-1');
    expect(stateOf(tester).phase, OutsideCardPhase.added);
    expect(title(tester), contains('Lunch'));
    expect(title(tester), contains('120'));
    expect(spoken(tester), contains('448.18'));
    expect(spoken(tester), contains('568.18'));
    expect(find.byKey(const Key('outsideCardLine')), findsOneWidget);
    expect(find.byKey(const Key('outsideCardOverNote')), findsNothing);
    expect(find.byKey(const Key('outsideCardSub')), findsNothing);
    expect(haptics.meanings, [confirmHaptic]);

    await tester.tap(find.byKey(const Key('outsideCardUndo')));
    await tester.pump();
    await tester.pump();
    expect(source.undone.single.expenseId, 'saved-tap-1');
    expect(stateOf(tester).phase, OutsideCardPhase.removed);
    // The title cross-fades (160 ms).
    await tester.pump(const Duration(milliseconds: 200));
    expect(title(tester), contains('removed'));

    // The dwell, then the card shrinks back and the window closes.
    await tester.pump(OutsideCard.undoDwell);
    await tester.pump(const Duration(milliseconds: 200));
    expect(card.closed, 1);
    expect(card.changed, isEmpty);
    semantics.dispose();
  });

  testWidgets('the countdown ends: the card leaves, the expense stays', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    final card = await pumpCard(tester, source: source);

    await tester.pump(const Duration(seconds: 3));
    expect(card.closed, 0);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 200));
    expect(card.closed, 1);
    expect(source.undone, isEmpty);
  });

  testWidgets('a finger on the card holds the countdown', (tester) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    final card = await pumpCard(tester, source: source);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('outsideCardTitle'))),
    );
    await tester.pump(const Duration(seconds: 6));
    expect(card.closed, 0);

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 200));
    expect(card.closed, 1);
  });

  testWidgets('on a tab, and with two budgets running: says where it went', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource(
      severalRunning: true,
      tabTotal: (name: 'Ravi’s canteen', owed: 1300, currency: 'INR'),
    );
    await pumpCard(
      tester,
      source: source,
      request: CardWorld.lunch(tabId: 't1'),
    );

    final sub = tester
        .widget<Text>(find.byKey(const Key('outsideCardSub')))
        .data!;
    expect(sub, contains('December'));
    expect(sub, contains('Ravi’s canteen now ₹1,300'));
  });

  testWidgets('over: the over figure, the threshold haptic, how it is shared', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final haptics = recordHaptics(tester);
    final source = FakeWindowSource(spentToday: 800);
    await pumpCard(tester, source: source);

    expect(spoken(tester), contains('51.82'));
    expect(spoken(tester), contains('over'));
    expect(find.byKey(const Key('outsideCardOverNote')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('outsideCardOverNote'))).data,
      startsWith('The overspend is shared'),
    );
    expect(haptics.meanings, [thresholdHaptic]);
    semantics.dispose();
  });

  testWidgets('ended: nothing recorded, the reason, and Open Monivo', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource(
      start: OutsideCardStart(
        state: OutsideState.ended,
        pieces: const [],
        budgetName: 'December',
        budgetStart: DateTime(2026, 11, 1),
        budgetEnd: DateTime(2026, 11, 30),
      ),
    );
    final card = await pumpCard(tester, source: source);

    expect(source.recorded, isEmpty);
    expect(stateOf(tester).phase, OutsideCardPhase.refused);
    expect(title(tester), 'Lunch ₹120 wasn’t added');
    expect(
      find.text(OutsideWindowCopy.ended('December', DateTime(2026, 11, 30))),
      findsOneWidget,
    );
    expect(find.byKey(const Key('outsideCardUndo')), findsNothing);

    await tester.tap(find.byKey(const Key('outsideCardOpenApp')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(card.opened, ['/app/home']);
    expect(card.closed, 0);
  });

  testWidgets('no budget: nothing recorded, says to set one up', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource(
      start: const OutsideCardStart(state: OutsideState.noBudget, pieces: []),
    );
    await pumpCard(tester, source: source);

    expect(source.recorded, isEmpty);
    expect(find.text(OutsideWindowCopy.noBudget), findsOneWidget);
    expect(find.byKey(const Key('outsideCardOpenApp')), findsOneWidget);
  });

  testWidgets('the save refused for another day: says why', (tester) async {
    recordHaptics(tester);
    final source = FakeWindowSource(recordStatus: OutsideStatus.staleDay);
    await pumpCard(tester, source: source);

    expect(stateOf(tester).phase, OutsideCardPhase.refused);
    expect(find.text(OutsideWindowCopy.staleDay), findsOneWidget);
  });

  testWidgets('the save failed: Try again records it', (tester) async {
    final haptics = recordHaptics(tester);
    final source = FakeWindowSource(recordStatus: OutsideStatus.failed);
    await pumpCard(tester, source: source);

    expect(stateOf(tester).phase, OutsideCardPhase.failed);
    expect(haptics.meanings, [rejectHaptic]);

    source.recordStatus = OutsideStatus.saved;
    await tester.tap(find.byKey(const Key('outsideCardRetry')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(stateOf(tester).phase, OutsideCardPhase.added);
    expect(source.recorded, hasLength(2));
  });

  testWidgets('Change takes it back, then hands it to Quick add', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    final card = await pumpCard(tester, source: source);

    await tester.tap(find.byKey(const Key('outsideCardChange')));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(source.undone, hasLength(1));
    expect(card.changed.single.$1.amount, 120);
    expect(card.changed.single.$2, 'INR');
    expect(card.closed, 0);
  });

  testWidgets('Undo that fails keeps the card with a reason', (tester) async {
    recordHaptics(tester);
    final source = FakeWindowSource(undoStatus: OutsideStatus.failed);
    final card = await pumpCard(tester, source: source);

    await tester.tap(find.byKey(const Key('outsideCardUndo')));
    await tester.pump();
    await tester.pump();
    expect(stateOf(tester).phase, OutsideCardPhase.added);
    expect(find.text(OutsideWindowCopy.undoFailed), findsOneWidget);
    expect(card.closed, 0);
  });

  testWidgets('a tap on the scrim closes it; what was added stays', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    final card = await pumpCard(tester, source: source);

    await tester.tapAt(const Offset(200, 40));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(card.closed, 1);
    expect(source.undone, isEmpty);
  });

  testWidgets('reduced motion: no scale, the card fades in 120 ms', (
    tester,
  ) async {
    recordHaptics(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final source = FakeWindowSource();
    await pumpCard(tester, source: source, settle: false);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));

    final transform = tester.widget<Transform>(
      find
          .ancestor(
            of: find.byKey(const Key('outsideCard')),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(transform.transform.storage[0], 1.0);

    await tester.pump(const Duration(milliseconds: 80));
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byKey(const Key('outsideCard')),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, 1.0);
  });

  testWidgets('full motion: grows from 0.86 towards 1', (tester) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    await pumpCard(tester, source: source, settle: false);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 40));

    final transform = tester.widget<Transform>(
      find
          .ancestor(
            of: find.byKey(const Key('outsideCard')),
            matching: find.byType(Transform),
          )
          .first,
    );
    final scale = transform.transform.storage[0];
    expect(scale, greaterThan(OutsideCard.fromScale));
    expect(scale, lessThan(1.0));
    await tester.pump(const Duration(seconds: 5));
  });
}

class _Card {
  int closed = 0;
  int shown = 0;
  final List<(OutsideRequest, String)> changed = [];
  final List<String> opened = [];
}
