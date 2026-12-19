import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/line/new_period_handover.dart';

import '../../../../helpers/haptics_recorder.dart';
import '../widgets/safe_to_spend_fixtures.dart';

/// The start of a new period on Home (the spec's "one line, handed over"):
/// the ended period hands its line over to the new one, and the start's
/// confirm() and notice land as the platform settles.
void main() {
  final december = safeToSpend(
    budgetId: 'dec',
    name: 'December',
    start: DateTime(2026, 12, 1),
    end: DateTime(2026, 12, 31),
    today: DateTime(2026, 12, 1),
    amount: 28000,
  );

  late List<String> beats;

  void request() => NewPeriodHandover.request(
    budgetId: 'dec',
    endedName: 'November',
    endedStart: DateTime(2026, 11, 1),
    endedEnd: DateTime(2026, 11, 30),
    start: DateTime(2026, 12, 1),
    today: DateTime(2026, 12, 1, 9),
    onConfirm: () => beats.add('confirm'),
    onNotice: () => beats.add('notice'),
  );

  setUp(() => beats = []);
  tearDown(NewPeriodHandover.reset);

  Future<void> pumpHost(WidgetTester tester, {bool reduced = false}) async {
    tester.view.physicalSize = const Size(720, 1600);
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
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: NewPeriodHandoverHost(
              entity: december,
              stops: const [],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HandoverTitle(
                    name: 'December',
                    builder: (name) => Text(name, key: ValueKey('title_$name')),
                  ),
                  const HandoverReveal(
                    part: HandoverPart.figure,
                    child: Text('₹793.33 today'),
                  ),
                  const HandoverLine(width: 320, child: SizedBox(height: 60)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  double opacityOf(WidgetTester tester, Finder f) {
    final fade = tester.widget<FadeTransition>(
      find.ancestor(of: f, matching: find.byType(FadeTransition)).first,
    );
    return fade.opacity.value;
  }

  testWidgets('it plays once Home shows the period: November hands over, '
      'the title turns, then confirm() and the notice land as it settles', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    request();
    await pumpHost(tester);
    expect(NewPeriodHandover.waiting, isFalse, reason: 'Home took it');
    // The first tick comes on the next frame.
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('handoverStrip')), findsOneWidget);
    expect(find.byKey(const ValueKey('title_November')), findsOneWidget);
    expect(opacityOf(tester, find.text('₹793.33 today')), 0);

    await tester.pump(const Duration(milliseconds: 200));
    // The title cross-fades to December with a light tick.
    expect(find.byKey(const ValueKey('title_December')), findsOneWidget);
    expect(haptics, contains('selection'));
    expect(beats, isEmpty);

    await tester.pump(const Duration(milliseconds: 650));
    expect(beats, ['confirm']);
    await tester.pump(const Duration(milliseconds: 300));
    expect(beats, ['confirm', 'notice']);
    await tester.pumpAndSettle();
    // At rest: the strip is gone, the figure in place.
    expect(find.byKey(const Key('handoverStrip')), findsNothing);
    expect(opacityOf(tester, find.text('₹793.33 today')), 1);
    expect(find.byKey(const ValueKey('title_November')), findsNothing);
    expect(beats, ['confirm', 'notice']);
  });

  testWidgets('any tap finishes it: both beats land at once, once', (
    tester,
  ) async {
    recordHaptics(tester);
    request();
    await pumpHost(tester);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 100));
    expect(beats, isEmpty);
    await tester.tapAt(const Offset(200, 600));
    await tester.pump();
    expect(beats, ['confirm', 'notice']);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('handoverStrip')), findsNothing);
    expect(beats, ['confirm', 'notice']);
  });

  testWidgets('reduced motion: confirm() at once, the handed-over line '
      'holds 400 ms, then the notice', (tester) async {
    recordHaptics(tester);
    request();
    await pumpHost(tester, reduced: true);
    await tester.pump(const Duration(milliseconds: 16));
    expect(beats, ['confirm']);
    expect(find.byKey(const ValueKey('title_December')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(beats, ['confirm']);
    await tester.pump(const Duration(milliseconds: 120));
    expect(beats, ['confirm', 'notice']);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('handoverStrip')), findsNothing);
  });

  testWidgets('when Home never shows the period, the beats land after the '
      'wait, so nothing is lost', (tester) async {
    request();
    await tester.pump(const Duration(milliseconds: 1400));
    expect(beats, isEmpty);
    await tester.pump(const Duration(milliseconds: 100));
    expect(beats, ['confirm', 'notice']);
    expect(NewPeriodHandover.waiting, isFalse);
  });

  testWidgets('a Home for another period leaves the request waiting', (
    tester,
  ) async {
    NewPeriodHandover.request(
      budgetId: 'other',
      endedName: 'November',
      start: DateTime(2026, 12, 1),
      today: DateTime(2026, 12, 1),
      onConfirm: () => beats.add('confirm'),
      onNotice: () => beats.add('notice'),
    );
    await pumpHost(tester);
    await tester.pump(const Duration(milliseconds: 16));
    expect(NewPeriodHandover.waiting, isTrue);
    expect(find.byKey(const Key('handoverStrip')), findsNothing);
    expect(find.byKey(const ValueKey('title_December')), findsOneWidget);
    // It lands on its own once the wait is over.
    await tester.pump(NewPeriodHandover.wait);
    expect(beats, ['confirm', 'notice']);
  });

  testWidgets('a period that began before today is not handed over (its '
      'first day isn’t under today’s ring): both beats land at once', (
    tester,
  ) async {
    NewPeriodHandover.request(
      budgetId: 'dec',
      endedName: 'November',
      start: DateTime(2026, 12, 1),
      today: DateTime(2026, 12, 3),
      onConfirm: () => beats.add('confirm'),
      onNotice: () => beats.add('notice'),
    );
    expect(beats, ['confirm', 'notice']);
    expect(NewPeriodHandover.waiting, isFalse);
    await pumpHost(tester);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('handoverStrip')), findsNothing);
    expect(beats, ['confirm', 'notice']);
  });
}
