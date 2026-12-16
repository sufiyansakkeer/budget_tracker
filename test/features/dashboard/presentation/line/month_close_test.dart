import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/dashboard/presentation/line/month_close.dart';

import '../../../../helpers/haptics_recorder.dart';
import '../widgets/safe_to_spend_fixtures.dart';

/// The savings goal kept, as Home first shows it after the period ended
/// (the spec's "the last day closes into the month").
void main() {
  // November: ₹28,000 with a ₹2,000 savings goal; ₹24,760 spent leaves
  // ₹3,240: the goal and ₹1,240 more not spent.
  SafeToSpendEntity november({double spent = 24760}) => safeToSpend(
    budgetId: 'nov',
    name: 'November',
    start: DateTime(2026, 11, 1),
    end: DateTime(2026, 11, 30),
    today: DateTime(2026, 12, 1),
    amount: 28000,
    periodSpent: spent,
    savings: 2000,
  );

  // Mon 30 Nov: ₹1,840 for the day, ₹600 spent, ₹1,240 left.
  final lastDay = DayTarget(
    date: DateTime(2026, 11, 30),
    target: 1840,
    spent: 600,
    result: 1240,
  );

  final water = CommitmentOccurrence(
    billId: 'water',
    title: 'Water',
    amount: 350,
    dueDate: DateTime(2026, 11, 20),
    isOverdue: true,
  );

  late ValueNotifier<DateTime?> held;

  setUp(() => held = ValueNotifier(DateTime(2026, 11, 30)));
  tearDown(() => held.dispose());

  Future<void> pumpBlock(
    WidgetTester tester,
    SafeToSpendEntity e, {
    bool play = false,
    DayTarget? day,
    List<CommitmentOccurrence> unpaid = const [],
    String? next,
    bool reduced = false,
    ValueNotifier<bool>? onScreen,
  }) async {
    tester.view.physicalSize = const Size(720, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    if (reduced) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: _OnScreen(
              onScreen: onScreen,
              child: MonthCloseBlock(
                entity: e,
                play: play,
                lastDay: day,
                unpaid: unpaid,
                nextName: next,
                onMonth: () => held.value = null,
                child: const Text('December is ready to start'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double opacityOf(WidgetTester tester, Finder f) {
    var o = 1.0;
    for (final fade in tester.widgetList<FadeTransition>(
      find.ancestor(of: f, matching: find.byType(FadeTransition)),
    )) {
      o *= fade.opacity.value;
    }
    return o;
  }

  testWidgets('at rest: the verdict, what was left at the close, each '
      'piece with its label, then Spent of the amount', (tester) async {
    await pumpBlock(tester, november());
    expect(find.text('Savings goal met'), findsOneWidget);
    expect(find.text('November ended Mon 30 Nov'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'₹3,240 left at the close')),
      findsOneWidget,
    );
    expect(
      find.text('₹1,240 more not spent', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('₹2,000 savings goal', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Spent'), findsOneWidget);
    expect(find.text('of ₹28,000'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'November’s ₹28,000 drawn to scale')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('monthCloseUnpaid')), findsNothing);
    expect(held.value, DateTime(2026, 11, 30), reason: 'nothing played');
  });

  testWidgets('a goal not kept: "Savings goal ₹600 short", the row is the '
      'goal itself, ₹600 of it spent', (tester) async {
    await pumpBlock(tester, november(spent: 26600));
    expect(find.text('Savings goal ₹600 short'), findsOneWidget);
    expect(find.text('₹600 spent', findRichText: true), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'₹1,400 left at the close')),
      findsOneWidget,
    );
    expect(find.textContaining('more not spent'), findsNothing);
  });

  testWidgets('an unpaid bill counts as left: one line says why, and who '
      'sets it aside now', (tester) async {
    await pumpBlock(
      tester,
      november(spent: 24410),
      unpaid: [water],
      next: 'December',
    );
    expect(
      find.text(
        'Water (₹350) wasn’t marked paid, so it counts as left. It’s still '
        'owed, so December sets it aside.',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'₹3,590 left at the close')),
      findsOneWidget,
    );
  });

  testWidgets('first look: the last day closes, holds, then the month '
      'closes in the same row; confirm() as the ring closes', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpBlock(tester, november(), play: true, day: lastDay);
    await tester.pump(const Duration(milliseconds: 16));
    // The day as Home left it: its figure, its row, the title held.
    expect(find.byKey(const Key('monthCloseDay')), findsOneWidget);
    expect(opacityOf(tester, find.byKey(const Key('monthCloseDay'))), 1);
    expect(held.value, DateTime(2026, 11, 30));
    expect(opacityOf(tester, find.text('Savings goal met')), 0);

    // Still the day through the hold.
    await tester.pump(const Duration(milliseconds: 1000));
    expect(held.value, DateTime(2026, 11, 30));
    expect(haptics.meanings, isEmpty);

    // The month: the date turns, the day leaves, the verdict comes in.
    await tester.pump(const Duration(milliseconds: 120));
    expect(held.value, isNull);
    await tester.pump(const Duration(milliseconds: 320));
    expect(opacityOf(tester, find.byKey(const Key('monthCloseDay'))), 0);
    expect(opacityOf(tester, find.text('Savings goal met')), 1);
    expect(haptics.meanings, isEmpty);

    await tester.pump(const Duration(milliseconds: 330));
    expect(haptics.meanings, [confirmHaptic]);
    await tester.pumpAndSettle();
    // At rest: the day's layer has left the layout.
    expect(find.byKey(const Key('monthCloseDay')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(r'₹3,240 left at the close')),
      findsOneWidget,
    );
    expect(haptics.meanings, [confirmHaptic]);
  });

  testWidgets('any tap during it goes to the end at once', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpBlock(tester, november(), play: true, day: lastDay);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(const Offset(40, 40));
    await tester.pump();
    expect(held.value, isNull);
    expect(haptics.meanings, [confirmHaptic]);
    expect(opacityOf(tester, find.text('Savings goal met')), 1);
    await tester.pump();
    expect(find.byKey(const Key('monthCloseDay')), findsNothing);
    await tester.pumpAndSettle();
    expect(haptics.meanings, [confirmHaptic]);
  });

  testWidgets('reduced motion: the closed day holds 400 ms, then the month '
      'at once', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpBlock(
      tester,
      november(),
      play: true,
      day: lastDay,
      reduced: true,
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(opacityOf(tester, find.byKey(const Key('monthCloseDay'))), 1);
    await tester.pump(const Duration(milliseconds: 300));
    expect(held.value, DateTime(2026, 11, 30));
    expect(opacityOf(tester, find.text('Savings goal met')), 0);
    await tester.pump(const Duration(milliseconds: 120));
    expect(held.value, isNull);
    expect(opacityOf(tester, find.text('Savings goal met')), 1);
    expect(haptics.meanings, [confirmHaptic]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('monthCloseDay')), findsNothing);
  });

  testWidgets('a goal not kept closes with a selection tick, no confirm()', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    final shortDay = DayTarget(
      date: DateTime(2026, 11, 30),
      target: 1840,
      spent: 2440,
      result: -600,
    );
    await pumpBlock(tester, november(spent: 26600), play: true, day: shortDay);
    await tester.pumpAndSettle();
    expect(haptics.meanings, ['selection']);
    expect(find.text('Savings goal ₹600 short'), findsOneWidget);
  });

  testWidgets('covered by another page, it waits: taps there never finish '
      'it or confirm; it plays once Home is uncovered', (tester) async {
    final haptics = recordHaptics(tester);
    final onScreen = ValueNotifier(false);
    addTearDown(onScreen.dispose);
    await pumpBlock(
      tester,
      november(),
      play: true,
      day: lastDay,
      onScreen: onScreen,
    );
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.tapAt(const Offset(40, 40));
    await tester.pump(const Duration(milliseconds: 2000));
    expect(haptics.meanings, isEmpty);
    expect(held.value, DateTime(2026, 11, 30));
    // Held at the last day underneath.
    expect(opacityOf(tester, find.byKey(const Key('monthCloseDay'))), 1);

    onScreen.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(opacityOf(tester, find.text('Savings goal met')), 0);
    // The whole sequence, from its start: still the day at 1 s.
    await tester.pump(const Duration(milliseconds: 1000));
    expect(held.value, DateTime(2026, 11, 30));
    await tester.pumpAndSettle();
    expect(held.value, isNull);
    expect(haptics.meanings, [confirmHaptic]);
  });

  testWidgets('spending that ate into what was kept aside: only what was '
      'left is kept aside, and the bracket says the same figure', (
    tester,
  ) async {
    // ₹28,000, ₹2,000 kept aside, a ₹3,000 goal; ₹27,000 spent leaves
    // ₹1,000: the goal is gone and ₹1,000 of the kept aside with it.
    final e = safeToSpend(
      budgetId: 'nov',
      name: 'November',
      start: DateTime(2026, 11, 1),
      end: DateTime(2026, 11, 30),
      today: DateTime(2026, 12, 1),
      amount: 28000,
      periodSpent: 27000,
      reserved: 2000,
      savings: 3000,
    );
    await pumpBlock(tester, e);
    expect(
      find.bySemanticsLabel(RegExp(r'₹1,000 left at the close')),
      findsOneWidget,
    );
    expect(find.text('₹1,000 kept aside', findRichText: true), findsOneWidget);
    expect(find.text('₹2,000 kept aside', findRichText: true), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'₹1,000 kept aside')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp(r'₹2,000 kept aside')), findsNothing);
  });

  testWidgets('a bill due more than once is named once; the sum is all of '
      'it', (tester) async {
    await pumpBlock(
      tester,
      november(spent: 22760),
      unpaid: [
        for (final d in [3, 10, 17, 24])
          CommitmentOccurrence(
            billId: 'gym',
            title: 'Gym',
            amount: 500,
            dueDate: DateTime(2026, 11, d),
            isOverdue: true,
          ),
      ],
    );
    expect(
      find.text('Gym (₹2,000) wasn’t marked paid, so it counts as left.'),
      findsOneWidget,
    );
  });
}

/// Home under another page ([onScreen] false) mutes its tickers.
class _OnScreen extends StatelessWidget {
  final ValueNotifier<bool>? onScreen;
  final Widget child;

  const _OnScreen({required this.onScreen, required this.child});

  @override
  Widget build(BuildContext context) {
    final v = onScreen;
    if (v == null) return TickerMode(enabled: true, child: child);
    return ValueListenableBuilder<bool>(
      valueListenable: v,
      builder: (context, on, child) => TickerMode(enabled: on, child: child!),
      child: child,
    );
  }
}
