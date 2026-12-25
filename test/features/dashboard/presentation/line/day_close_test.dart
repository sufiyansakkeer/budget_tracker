import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/day_close.dart';
import 'package:monivo/features/dashboard/presentation/line/home_day_hold.dart';
import 'package:monivo/features/dashboard/presentation/line/line_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';
import 'home_harness.dart';

/// December on [day] (spec §8), from the real calculator.
SafeToSpendEntity _entity(DateTime day, {double period = 6000}) => safeToSpend(
  budgetId: 'december',
  name: 'December',
  amount: 30000,
  start: homeStart,
  end: homeEnd,
  today: day,
  periodSpent: period,
  todaySpent: 0,
  commitments: [
    bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
  ],
  unlinked: const UnlinkedCommitmentSummary(count: 1, total: 649),
  reserved: 1000,
  savings: 2000,
);

DayTarget _t(DateTime d, double target, double spent) =>
    DayTarget(date: d, target: target, spent: spent, result: target - spent);

/// Home on [e]'s day, nothing spent yet today, with [targets].
DashboardLoaded _state(
  SafeToSpendEntity e,
  Map<DateTime, DayTarget> targets, {
  List<TodayExpense> todayExpenses = const [],
}) => DashboardLoaded(
  budgetSummary: homeSummary(e),
  recentExpenses: const [],
  insights: const [],
  budgetDailyLimits: [limitFor(e)],
  activeBudgetId: e.budgetId,
  todayExpenses: todayExpenses,
  dayTargets: targets,
  lineStops: homeStops(HomeScenario.morning),
);

/// Thu 10 Dec, the first look: Wed 9 closed ₹568.18 under (₹300 of
/// ₹868.18), so today is ₹895.23, ₹27.05 more (the spec's figures). With
/// [over], Wed went ₹131.82 over (₹1,000), so today is ₹861.90, ₹6.28 less.
DashboardLoaded _thursday({bool over = false}) {
  final e = _entity(DateTime(2026, 12, 10), period: over ? 6700 : 6000);
  return _state(e, {
    DateTime(2026, 12, 9): _t(
      DateTime(2026, 12, 9),
      868.1818,
      over ? 1000 : 300,
    ),
    DateTime(2026, 12, 10): _t(DateTime(2026, 12, 10), e.dailySafeToSpend, 0),
  });
}

/// Wed 9 Dec after three nights away (last looked Sat 5): Sat 5 ₹640 of
/// ₹759.23, then nothing recorded Sun 6 – Tue 8.
DashboardLoaded _away() {
  final e = _entity(DateTime(2026, 12, 9), period: 5700);
  DateTime d(int day) => DateTime(2026, 12, day);
  return _state(e, {
    d(5): _t(d(5), 759.2307, 640),
    d(6): _t(d(6), 764, 0),
    d(7): _t(d(7), 795.8333, 0),
    d(8): _t(d(8), 830.4347, 0),
    d(9): _t(d(9), e.dailySafeToSpend, 0),
  });
}

late SharedPreferences _prefs;

Future<void> _lastLook(String value) async {
  SharedPreferences.setMockInitialValues({DayCloseStore.key: value});
  _prefs = await SharedPreferences.getInstance();
  DayCloseStore.prefs = () => _prefs;
}

Finder _text(String s) => find.textContaining(s, findRichText: true);

void main() {
  setUp(() => HomeDayHold.clock = () => DateTime(2026, 12, 10, 7, 40));
  tearDown(() {
    HomeDayHold.clock = DateTime.now;
    DayCloseStore.prefs = () => null;
  });

  testWidgets('the first look of a new day holds yesterday closed, then '
      'shrinks it into the Yesterday row', (tester) async {
    await _lastLook('2026-12-09|');
    await pumpHome(tester, _thursday(), settle: false);

    // Held: Wednesday closed, today's row not drawn yet.
    expect(_text('Wed closed ₹568.18 under'), findsOneWidget);
    // The figure rolls at once.
    expect(find.byKey(const Key('figureRollDigit')), findsWidgets);
    await tester.pump(const Duration(milliseconds: 600));
    expect(_text('Wed closed ₹568.18 under'), findsOneWidget);

    // After the dwell it moves into the row and today's words come in.
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(_text('Wed closed'), findsNothing);
    expect(_text('₹895.23 left today'), findsOneWidget);
    expect(find.text('Yesterday closed ₹568.18 under'), findsOneWidget);
    expect(find.text('So today is ₹27.05 more.'), findsOneWidget);
    // Stored: today seen, and the look before it.
    expect(_prefs.getString(DayCloseStore.key), '2026-12-10|2026-12-09');
  });

  testWidgets('a later look the same day shows the row at rest', (
    tester,
  ) async {
    await _lastLook('2026-12-10|2026-12-09');
    await pumpHome(tester, _thursday(), settle: false);
    expect(_text('Wed closed'), findsNothing);
    expect(find.text('Yesterday closed ₹568.18 under'), findsOneWidget);
    expect(find.byKey(const Key('figureRollDigit')), findsNothing);
  });

  testWidgets('a day that went over closes too', (tester) async {
    await _lastLook('2026-12-09|');
    await pumpHome(tester, _thursday(over: true), settle: false);
    expect(_text('Wed closed ₹131.82 over'), findsOneWidget);
    await tester.pump(LineMotion.closeDwell);
    await tester.pumpAndSettle();
    expect(find.text('Yesterday closed ₹131.82 over'), findsOneWidget);
    expect(find.text('So today is ₹6.28 less.'), findsOneWidget);
  });

  testWidgets('any tap finishes the close', (tester) async {
    await _lastLook('2026-12-09|');
    await pumpHome(tester, _thursday(), settle: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_text('Wed closed'), findsOneWidget);
    await tester.tapAt(const Offset(10, 700));
    await tester.pump();
    await tester.pump();
    expect(_text('Wed closed'), findsNothing);
    expect(find.text('Yesterday closed ₹568.18 under'), findsOneWidget);
  });

  testWidgets('reduced motion: the dwell, then an instant swap', (
    tester,
  ) async {
    await _lastLook('2026-12-09|');
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures.allOn;
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpHome(tester, _thursday(), settle: false);
    expect(_text('Wed closed ₹568.18 under'), findsOneWidget);
    expect(find.byKey(const Key('figureRollDigit')), findsNothing);
    await tester.pump(LineMotion.closeDwellReduced);
    await tester.pump(const Duration(milliseconds: 2));
    await tester.pump();
    expect(_text('Wed closed'), findsNothing);
    expect(find.text('Yesterday closed ₹568.18 under'), findsOneWidget);
  });

  testWidgets('the row goes with today\'s first expense', (tester) async {
    await _lastLook('2026-12-10|2026-12-09');
    final bloc = await pumpHome(tester, _thursday());
    expect(find.byKey(const Key('yesterdayRow')), findsOneWidget);
    final e = _thursday().activeSafeToSpend!;
    final spent = safeToSpend(
      budgetId: 'december',
      name: 'December',
      amount: 30000,
      start: homeStart,
      end: homeEnd,
      today: e.today,
      periodSpent: 6060,
      todaySpent: 60,
      commitments: [
        bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
      ],
      unlinked: const UnlinkedCommitmentSummary(count: 1, total: 649),
      reserved: 1000,
      savings: 2000,
    );
    // ignore: invalid_use_of_protected_member
    bloc.emit(
      _state(
        spent,
        _thursday().dayTargets,
        todayExpenses: [
          TodayExpense(expense: homeExpense('chai', 'Chai', 60, 8, 40)),
        ],
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('yesterdayRow')), findsNothing);
  });

  testWidgets('after days away, each day since the last look is named', (
    tester,
  ) async {
    HomeDayHold.clock = () => DateTime(2026, 12, 9, 8);
    await _lastLook('2026-12-05|');
    await pumpHome(tester, _away());
    expect(find.text('Since you last looked, Sat 5 Dec'), findsOneWidget);
    expect(find.text('Sun 6, Mon 7 and Tue 8 Dec'), findsOneWidget);
    expect(
      find.text('Nothing recorded, so each closed with nothing spent.'),
      findsOneWidget,
    );
    expect(find.text('Sat 5 Dec closed ₹119.23 under'), findsOneWidget);
    expect(find.text('₹640 of ₹759.23'), findsOneWidget);
    expect(find.text('Add an expense from those days'), findsOneWidget);
    // No held close after days away.
    expect(_text('closed ₹'), findsOneWidget);
  });

  testWidgets('after two days away each row fades in over its full 200 ms, '
      '30 ms apart, within the reveal\'s 260 ms', (tester) async {
    HomeDayHold.clock = () => DateTime(2026, 12, 9, 8);
    await _lastLook('2026-12-07|');
    final e = _entity(DateTime(2026, 12, 9), period: 5700);
    DateTime d(int day) => DateTime(2026, 12, day);
    await pumpHome(
      tester,
      _state(e, {
        d(7): _t(d(7), 795.8333, 640),
        d(8): _t(d(8), 830.4347, 0),
        d(9): _t(d(9), e.dailySafeToSpend, 0),
      }),
      settle: false,
    );
    double opacity(Finder f) => tester
        .widget<FadeTransition>(
          find.ancestor(of: f, matching: find.byType(FadeTransition)).first,
        )
        .opacity
        .value;
    final newest = find.byKey(ValueKey('closedDay_${d(8).toIso8601String()}'));
    final older = find.byKey(ValueKey('closedDay_${d(7).toIso8601String()}'));
    final link = find.byKey(const Key('addForgotten'));
    expect(newest, findsOneWidget);
    expect(opacity(newest), 0);

    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(newest), closeTo(AppMotion.lineOut.transform(0.5), 0.01));
    expect(opacity(older), closeTo(AppMotion.lineOut.transform(0.35), 0.01));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(newest), closeTo(1, 0.001));
    expect(opacity(link), lessThan(1));
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity(link), closeTo(1, 0.001));
    await tester.pumpAndSettle();
  });

  /// The row's bar sits above its words and both start at the row's edge,
  /// so the words get the row's width.
  void expectBarAbove(WidgetTester tester, Finder row, String title) {
    final bar = tester.getRect(
      find.descendant(of: row, matching: find.byType(MiniDayPlatform)),
    );
    final words = tester.getRect(find.text(title));
    expect(bar.left, tester.getRect(row).left);
    expect(words.left, bar.left);
    expect(words.top, greaterThan(bar.bottom));
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('a closed day\'s bar is above its words, not beside them, at '
        '${scale}x text', (tester) async {
      await _lastLook('2026-12-10|2026-12-09');
      await pumpHome(tester, _thursday(), textScale: scale);
      expectBarAbove(
        tester,
        find.byKey(const Key('yesterdayRow')),
        'Yesterday closed ₹568.18 under',
      );

      HomeDayHold.clock = () => DateTime(2026, 12, 9, 8);
      await _lastLook('2026-12-09|2026-12-05');
      await tester.pumpWidget(const SizedBox());
      await pumpHome(tester, _away(), textScale: scale);
      expectBarAbove(
        tester,
        find.byKey(
          ValueKey('closedDay_${DateTime(2026, 12, 8).toIso8601String()}'),
        ),
        'Sun 6, Mon 7 and Tue 8 Dec',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('never looked before: nothing is named', (tester) async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
    DayCloseStore.prefs = () => _prefs;
    await pumpHome(tester, _thursday());
    expect(find.byKey(const Key('yesterdayRow')), findsNothing);
    expect(_prefs.getString(DayCloseStore.key), '2026-12-10|');
  });

  test('quiet days are named oldest first, the month once', () {
    expect(
      DayCloseCopy.quietTitle([
        DateTime(2026, 11, 29),
        DateTime(2026, 11, 30),
        DateTime(2026, 12, 1),
      ]),
      'Sun 29, Mon 30 Nov and Tue 1 Dec',
    );
    expect(DayCloseCopy.quietTitle([DateTime(2026, 12, 7)]), 'Mon 7 Dec');
  });
}
