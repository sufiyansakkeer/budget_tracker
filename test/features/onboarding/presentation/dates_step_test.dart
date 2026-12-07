import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/widgets/dates_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/end_ruler.dart';

import 'onboarding_fakes.dart';

/// The Dates screen (the spec, `design-artifacts/onboarding/HANDOVER.md`
/// §2.3 and the Dates pins in §6), on Saturday 5 December 2026 with
/// ₹30,000: by default 31 days to Mon 4 Jan 2027.
void main() {
  final today = DateTime(2026, 12, 5, 9);
  const screenW = 400.0;
  // The ruler's track: the screen less the content padding and the ruler's.
  const trackW = screenW - 40 - EndRuler.padStart - EndRuler.padEnd;

  late List<String> announced;

  setUp(() {
    DatesStepWidget.clock = () => today;
    announced = [];
  });
  tearDown(() => DatesStepWidget.clock = DateTime.now);

  void listen(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final map = message as Map;
        if (map['type'] == 'announce') {
          announced.add((map['data'] as Map)['message'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          ),
    );
  }

  Future<OnboardingBloc> pumpDates(
    WidgetTester tester, {
    List<OnboardingEvent> events = const [],
    String amount = '30000',
    double textScale = 1,
    bool playEntrance = false,
    VoidCallback? onContinue,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(screenW, 820);
    addTearDown(tester.view.reset);
    listen(tester);
    final bloc = buildOnboardingBloc(clock: () => today);
    if (amount.isNotEmpty) bloc.add(OnboardingBudgetInputChangedEvent(amount));
    for (final e in events) {
      bloc.add(e);
    }
    // Closing inside a widget test hangs; let it close on its own.
    addTearDown(() => bloc.close());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: BlocProvider.value(
              value: bloc,
              child: Scaffold(
                body: SafeArea(
                  child: DatesStepWidget(
                    onContinue: onContinue ?? () {},
                    playEntrance: playEntrance,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  Finder knob() => find.byKey(const Key('datesEndKnob'));

  testWidgets('the knob is a slider: "Mon 4 Jan 2027, 31 days", increase '
      'and decrease', (tester) async {
    final handle = tester.ensureSemantics();
    final bloc = await pumpDates(tester);
    final node = tester.getSemantics(knob());
    expect(
      node,
      containsSemantics(
        label: 'End date',
        value: 'Mon 4 Jan 2027, 31 days',
        increasedValue: 'Tue 5 Jan 2027, 32 days',
        decreasedValue: 'Sun 3 Jan 2027, 30 days',
        isSlider: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 32);
    expect(
      tester.getSemantics(knob()),
      containsSemantics(value: 'Tue 5 Jan 2027, 32 days'),
    );
    final again = tester.getSemantics(knob());
    again.owner!.performAction(again.id, SemanticsAction.decrease);
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 31);
    handle.dispose();
  });

  testWidgets('− at 2 days says "2 days is the shortest." and stays', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final bloc = await pumpDates(
      tester,
      events: const [OnboardingPeriodLengthChangedEvent(2)],
    );
    expect(find.text('2 days is the shortest.'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('datesEarlier'))),
      containsSemantics(label: 'A day earlier', isButton: true),
    );
    expect(
      tester
          .getSemantics(find.byKey(const Key('datesEarlier')))
          .getSemanticsData()
          .hasFlag(SemanticsFlag.isEnabled),
      isFalse,
    );
    await tester.ensureVisible(find.byKey(const Key('datesEarlier')));
    await tester.tap(find.byKey(const Key('datesEarlier')));
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 2);
    expect(announced, contains('2 days is the shortest.'));
    handle.dispose();
  });

  testWidgets('+ at 366 says "A year is the longest." and stays', (
    tester,
  ) async {
    final bloc = await pumpDates(
      tester,
      events: const [OnboardingPeriodLengthChangedEvent(366)],
    );
    expect(find.text('A year is the longest.'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('datesLater')));
    await tester.tap(find.byKey(const Key('datesLater')));
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 366);
    expect(announced, contains('A year is the longest.'));
  });

  testWidgets('named ends: "A month" is picked, each row shows its end; '
      'the payday row opens a sheet', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpDates(tester);
    Finder row(String name) => find.byKey(Key('datesEnd_$name'));
    expect(find.text('Pick an end, or drag the line'), findsOneWidget);
    expect(
      tester.getSemantics(row('monthEnd')),
      containsSemantics(
        label: 'End of December, Thu 31 Dec, 27 days',
        isChecked: false,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    expect(
      tester.getSemantics(row('month')),
      containsSemantics(
        label: 'A month, Mon 4 Jan, 31 days',
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    expect(
      tester.getSemantics(row('threeMonths')),
      containsSemantics(label: 'Three months, Thu 4 Mar, 90 days'),
    );
    expect(row('payday'), findsNothing);
    expect(
      tester.getSemantics(find.byKey(const Key('datesSetPayday'))),
      containsSemantics(
        label: 'Day before payday, set your payday',
        hint: 'Opens a sheet',
        isButton: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('a pick moves the end and fits the view; − / + clears it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final bloc = await pumpDates(tester);
    await tester.ensureVisible(find.byKey(const Key('datesEnd_threeMonths')));
    await tester.tap(find.byKey(const Key('datesEnd_threeMonths')));
    await tester.pumpAndSettle();
    expect(bloc.state.endDate, DateTime(2027, 3, 4));
    expect(bloc.state.periodDays, 90);
    expect(tester.widget<EndRuler>(find.byType(EndRuler)).daysInView, 98);
    expect(
      tester.getSemantics(knob()),
      containsSemantics(value: 'Thu 4 Mar 2027, 90 days'),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('datesEnd_threeMonths'))),
      containsSemantics(isChecked: true),
    );
    // Back to the end of the month: the view narrows to fit.
    await tester.tap(find.byKey(const Key('datesEnd_monthEnd')));
    await tester.pumpAndSettle();
    expect(bloc.state.endDate, DateTime(2026, 12, 31));
    expect(tester.widget<EndRuler>(find.byType(EndRuler)).daysInView, 42);
    expect(find.text('End of December'), findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('datesLater')));
    await tester.tap(find.byKey(const Key('datesLater')));
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 28);
    expect(bloc.state.endPick, isNull);
    for (final k in ['monthEnd', 'month', 'threeMonths']) {
      expect(
        tester.getSemantics(find.byKey(Key('datesEnd_$k'))),
        containsSemantics(isChecked: false),
      );
    }
    handle.dispose();
  });

  testWidgets('a pick glides the knob there in 200 ms', (tester) async {
    final bloc = await pumpDates(tester);
    final ruler = tester.state<EndRulerState>(find.byType(EndRuler));
    await tester.ensureVisible(find.byKey(const Key('datesEnd_monthEnd')));
    await tester.tap(find.byKey(const Key('datesEnd_monthEnd')));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(bloc.state.periodDays, 27);
    expect(ruler.debugKnobX, lessThan(31 * trackW / 42));
    expect(ruler.debugKnobX, greaterThan(27 * trackW / 42));
    await tester.pump(const Duration(milliseconds: 101));
    expect(ruler.debugKnobX, closeTo(27 * trackW / 42, 0.01));
  });

  testWidgets('payday: tomorrow is too soon, so it runs to the payday after; '
      'once set, the row is picked and names the rule', (tester) async {
    final bloc = await pumpDates(tester);
    await tester.ensureVisible(find.byKey(const Key('datesSetPayday')));
    await tester.tap(find.byKey(const Key('datesSetPayday')));
    await tester.pumpAndSettle();
    expect(find.text('Day before payday'), findsWidgets);
    // Paid on the 6th: Sun 6 Dec is tomorrow.
    await tester.tap(find.byKey(const Key('paydayDay_6')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'is tomorrow, too soon for a budget, so it runs to the payday '
        'after: ends',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('32\u00a0days, ₹937.50 a day.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('End on Tue 5 Jan'), findsOneWidget);
    // The last working day: Thu 31 Dec, so it ends Wed 30 Dec.
    await tester.tap(find.byKey(const Key('paydayLastWorkingDay')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'the last working day of December',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Holidays aren’t known', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('End on Wed 30 Dec'), findsOneWidget);
    await tester.tap(find.byKey(const Key('paydayDay_6')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('paydaySheetConfirm')));
    await tester.pumpAndSettle();
    expect(bloc.state.payday, const OnboardingPayday.on(6));
    expect(bloc.state.endPick, OnboardingEnd.payday);
    expect(bloc.state.endDate, DateTime(2027, 1, 5));
    expect(bloc.state.periodDays, 32);
    expect(find.text('Paid on the 6th'), findsOneWidget);
    expect(find.byKey(const Key('datesSetPayday')), findsNothing);
    expect(find.byKey(const Key('datesChangePayday')), findsOneWidget);
    // A drag or − / + clears the pick; the payday stays a choice.
    await tester.ensureVisible(find.byKey(const Key('datesEarlier')));
    await tester.tap(find.byKey(const Key('datesEarlier')));
    await tester.pumpAndSettle();
    expect(bloc.state.endPick, isNull);
    expect(bloc.state.payday, const OnboardingPayday.on(6));
    await tester.ensureVisible(find.byKey(const Key('datesEnd_payday')));
    await tester.tap(find.byKey(const Key('datesEnd_payday')));
    await tester.pumpAndSettle();
    expect(bloc.state.endPick, OnboardingEnd.payday);
    expect(bloc.state.periodDays, 32);
  });

  testWidgets('the payday sheet\'s Close keeps the draft as it was', (
    tester,
  ) async {
    final bloc = await pumpDates(tester);
    await tester.ensureVisible(find.byKey(const Key('datesSetPayday')));
    await tester.tap(find.byKey(const Key('datesSetPayday')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('paydayDay_20')));
    await tester.tap(find.byKey(const Key('sheetClose')));
    await tester.pumpAndSettle();
    expect(bloc.state.payday, isNull);
    expect(bloc.state.endPick, OnboardingEnd.month);
    expect(bloc.state.periodDays, 31);
  });

  testWidgets('a drag let go at the edge of the view widens it', (
    tester,
  ) async {
    final bloc = await pumpDates(tester);
    const p = trackW / 42;
    await tester.drag(knob(), const Offset(14 * p, 0));
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 42);
    expect(bloc.state.endPick, isNull);
    expect(tester.widget<EndRuler>(find.byType(EndRuler)).daysInView, 98);
    final ruler = tester.state<EndRulerState>(find.byType(EndRuler));
    expect(ruler.debugKnobX, closeTo(42 * trackW / 98, 0.01));
  });

  testWidgets('a past start shows "spread over the 27 days left"', (
    tester,
  ) async {
    await pumpDates(
      tester,
      events: [OnboardingStartDateChangedEvent(DateTime(2026, 12, 1))],
    );
    expect(
      find.text('₹30,000 spread over the 27 days left, today included'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Started Tue 1 Dec', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a drag on the knob writes the length and catches at a month '
      'end', (tester) async {
    final bloc = await pumpDates(tester);
    const p = trackW / 42;
    // 5 px short of 27 days (the end on 31 Dec): the month end catches it.
    await tester.drag(knob(), const Offset(27 * p - 5 - 31 * p, 0));
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 27);
    expect(bloc.state.endDate, DateTime(2026, 12, 31));
    // The note between − and +, and the row's name (not picked: a drag).
    expect(find.text('End of December'), findsNWidgets(2));
    expect(bloc.state.endPick, isNull);
  });

  testWidgets('the result digits follow the length, from the engine', (
    tester,
  ) async {
    await pumpDates(tester);
    final result = find.byKey(const Key('datesResult'));
    expect(
      find.descendant(
        of: result,
        matching: find.textContaining('967', findRichText: true),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('datesLater')));
    await tester.tap(find.byKey(const Key('datesLater')));
    await tester.pumpAndSettle();
    // ₹30,000 over 32 days.
    expect(
      find.descendant(
        of: result,
        matching: find.textContaining('937', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.text('₹30,000 spread over 32 days, today included'),
      findsOneWidget,
    );
  });

  testWidgets('the result is spoken 650 ms after the last change', (
    tester,
  ) async {
    await pumpDates(tester);
    announced.clear();
    await tester.ensureVisible(find.byKey(const Key('datesLater')));
    await tester.tap(find.byKey(const Key('datesLater')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(announced, isEmpty);
    await tester.pump(const Duration(milliseconds: 100));
    expect(announced, hasLength(1));
    expect(
      announced.single,
      endsWith('a day. Sat 5 Dec to Tue 5 Jan 2027, 32 days.'),
    );
  });

  testWidgets('held, + speeds up: days, then weeks', (tester) async {
    final bloc = await pumpDates(tester);
    await tester.ensureVisible(find.byKey(const Key('datesLater')));
    await tester.pumpAndSettle();
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('datesLater'))),
    );
    // 420 ms, then 12 repeats 80 ms apart: 10 days and 2 weeks.
    await tester.pump(const Duration(milliseconds: 420));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(bloc.state.periodDays, 31 + 10 + 14);
  });

  testWidgets('without an amount Continue is blocked and says why', (
    tester,
  ) async {
    var continued = 0;
    await pumpDates(tester, amount: '', onContinue: () => continued++);
    expect(find.text('Go back and set an amount first.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('datesContinueButton')));
    await tester.pumpAndSettle();
    expect(continued, 0);
    expect(announced, contains('Go back and set an amount first.'));
  });

  testWidgets('a valid draft continues', (tester) async {
    var continued = 0;
    await pumpDates(tester, onContinue: () => continued++);
    await tester.tap(find.byKey(const Key('datesContinueButton')));
    await tester.pumpAndSettle();
    expect(continued, 1);
  });

  testWidgets('reduced motion: no entrance, the knob rests at the end at '
      'once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final bloc = await pumpDates(tester, playEntrance: true);
    final ruler = tester.state<EndRulerState>(find.byType(EndRuler));
    expect(ruler.debugKnobX, closeTo(31 * trackW / 42, 0.01));
    await tester.ensureVisible(find.byKey(const Key('datesLater')));
    await tester.tap(find.byKey(const Key('datesLater')));
    await tester.pump();
    await tester.pump();
    expect(bloc.state.periodDays, 32);
    expect(ruler.debugKnobX, closeTo(32 * trackW / 42, 0.01));
  });

  testWidgets('the entrance stretches the line to the end', (tester) async {
    await pumpDates(tester, playEntrance: true);
    final ruler = tester.state<EndRulerState>(find.byType(EndRuler));
    expect(ruler.debugKnobX, closeTo(31 * trackW / 42, 0.01));
  });

  testWidgets('at 2.0 text the result is pinned above Continue, nothing '
      'overflows', (tester) async {
    await pumpDates(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    final result = tester.getRect(find.byKey(const Key('datesResult')));
    final cta = tester.getRect(find.byKey(const Key('datesContinueButton')));
    expect(result.bottom, lessThanOrEqualTo(cta.top));
    expect(result.top, greaterThan(0));
    // The sub line is left out (still spoken with the figure).
    expect(find.textContaining('spread over'), findsNothing);
    // The controls are reachable by scrolling.
    await tester.scrollUntilVisible(
      find.byKey(const Key('datesSetPayday')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
