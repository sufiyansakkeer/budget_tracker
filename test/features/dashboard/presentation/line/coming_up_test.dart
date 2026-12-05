import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/dashboard/presentation/line/line_labels.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/dashboard/presentation/line/stop_highlight.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';

import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';
import '../../../../helpers/pay_later_fixtures.dart';
import 'home_harness.dart';

/// December with Electricity on 15 Dec plus Water (overdue since 7 Dec)
/// and Gas (due today): option A lists the urgent two first.
final _urgent = safeToSpend(
  budgetId: 'december',
  name: 'December',
  currency: 'INR',
  amount: 30000,
  start: homeStart,
  end: homeEnd,
  today: homeToday,
  periodSpent: 6000,
  todaySpent: 300,
  commitments: [
    bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
    bill('gas', 400, homeToday, title: 'Gas'),
    bill('water', 350, DateTime(2026, 12, 7), title: 'Water', overdue: true),
  ],
  reserved: 1000,
  savings: 2000,
);

final _phoneToday = LineStop(
  day: homeToday,
  kind: LineStopKind.notLinked,
  title: 'Phone',
  amount: 499,
  id: 'phone',
);

/// December with one bill not linked (₹649) that no row accounts for, as
/// when the stops could not be built.
final _unlinkedUnlisted = safeToSpend(
  budgetId: 'december',
  name: 'December',
  currency: 'INR',
  amount: 30000,
  start: homeStart,
  end: homeEnd,
  today: homeToday,
  periodSpent: 6000,
  todaySpent: 300,
  unlinked: const UnlinkedCommitmentSummary(count: 1, total: 649),
);

TabLedger _ledger(
  String id,
  String name,
  double owed, {
  double overdue = 0,
  DateTime? settleUp,
  String currency = 'INR',
}) => TabLedger(
  tab: payLaterTab(id, name: name, currency: currency),
  purchases: const [],
  payments: const [],
  periods: const [],
  owed: owed,
  credit: 0,
  overdue: overdue,
  nextSettleUp: settleUp,
  totalAdded: owed,
  totalPaid: 0,
  asOf: homeToday,
);

void main() {
  group('comingUpItems', () {
    test('overdue, then due today, then the line stops without the end', () {
      final items = comingUpItems(
        _urgent,
        homeStops(HomeScenario.home),
        tabs: [_ledger('ravi', "Ravi's canteen", 1240)],
      );
      expect(
        [for (final i in items) i.title],
        ['Water', 'Gas', 'Electricity', "Ravi's canteen", 'Netflix'],
      );
      expect(items.first.overdue, isTrue);
      expect(items[3].kind, LineStopKind.tab);
      expect(items[3].amount, 1240);
      expect(items.any((i) => i.kind == LineStopKind.end), isFalse);
    });

    test('a not-linked bill due today comes after the linked ones due '
        'today, before the line', () {
      final items = comingUpItems(
        _urgent,
        homeStops(HomeScenario.home),
        unlinkedToday: [_phoneToday],
      );
      expect([for (final i in items) i.title].take(4), [
        'Water',
        'Gas',
        'Phone',
        'Electricity',
      ]);
      expect(items[2].kind, LineStopKind.notLinked);
      expect(items[2].day, homeToday);
    });

    test('pay later: every tab that owes is a row, the line ones in date '
        'order, the rest at the end, overdue ones first', () {
      final items = comingUpItems(
        homeEntity(HomeScenario.home),
        homeStops(HomeScenario.home),
        tabs: [
          _ledger('ravi', "Ravi's canteen", 1240, overdue: 400),
          _ledger('kirana', 'Kirana', 300),
          _ledger('jan', 'Book club', 150, settleUp: DateTime(2027, 1, 5)),
          _ledger('cafe', 'Cafe', 4.5, currency: 'OMR', overdue: 4.5),
          _ledger('paid', 'Paid up', 0),
        ],
      );
      expect(
        [for (final i in items) i.title],
        [
          'Cafe',
          'Electricity',
          "Ravi's canteen",
          'Netflix',
          'Kirana',
          'Book club',
        ],
      );
      final ravi = items[2];
      expect(ravi.amount, 1240);
      expect(ravi.overdue, isTrue);
      expect(items.first.currency, 'OMR');
      expect(items.first.overdue, isTrue);
      expect(items[4].day, isNull);
      expect(items[5].day, DateTime(2027, 1, 5));
    });

    test('a tab with no known amount owed has none', () {
      final items = comingUpItems(
        homeEntity(HomeScenario.home),
        homeStops(HomeScenario.home),
      );
      final tab = items.singleWhere((i) => i.kind == LineStopKind.tab);
      expect(tab.amount, isNull);
    });

    test('bills unavailable: only the settle-up', () {
      final items = comingUpItems(
        homeEntity(HomeScenario.billsUnavailable),
        homeStops(HomeScenario.billsUnavailable),
      );
      expect([for (final i in items) i.kind], [LineStopKind.tab]);
    });
  });

  group('Home, option A', () {
    testWidgets('the line has no labels; Coming up names each stop', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      expect(find.byType(ThenBlock), findsNothing);
      expect(find.byType(AboveLabel), findsNothing);
      expect(find.byType(BelowGroup), findsNothing);
      expect(lineStops(), findsNothing);

      expect(find.text('Coming up'), findsOneWidget);
      expect(find.text('3 by 30 Dec'), findsOneWidget);
      final rows = [
        ('comingUp_bill_electricity', ['Electricity', '₹2,200', 'Set aside']),
        ('comingUp_tab_ravi', ["Ravi's canteen", 'Settle up']),
        ('comingUp_notLinked_netflix', ['Netflix', '₹649', 'Not set aside']),
      ];
      for (final (key, texts) in rows) {
        final row = find.byKey(Key(key));
        expect(row, findsOneWidget, reason: key);
        for (final t in texts) {
          expect(
            find.descendant(of: row, matching: find.text(t)),
            findsOneWidget,
            reason: '$key: $t',
          );
        }
        expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      }
      expect(find.text('Tue 15 Dec, in 6 days'), findsNWidgets(2));
    });

    testWidgets('each row is one button with its whole sentence', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpHome(tester, homeState(HomeScenario.home));
      expect(
        find.bySemanticsLabel(
          'Electricity, ₹2,200, Tue 15 Dec, in 6 days, set aside. '
          'Open details',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('a row opens its sheet; Close returns focus to the row', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      final row = find.byKey(const Key('comingUp_bill_electricity'));
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Upcoming bill. Set aside, so today’s amount already allows for it',
        ),
        findsOneWidget,
      );
      expect(find.text('Open bill'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(focusInside(tester, row), isTrue);
    });

    testWidgets('the not-linked row offers Link bills', (tester) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      await tester.tap(find.byKey(const Key('comingUp_notLinked_netflix')));
      await tester.pumpAndSettle();
      expect(find.text('Link bills'), findsOneWidget);
    });

    testWidgets('focusing a row lights its stop on the line', (tester) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      final lit = StopHighlight.maybeOf(
        tester.element(find.byKey(const Key('comingUp'))),
      )!;
      expect(lit.value, isNull);
      // Keyboard focus: Tab until the Electricity row has it.
      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        if (focusInside(
          tester,
          find.byKey(const Key('comingUp_bill_electricity')),
        )) {
          break;
        }
      }
      expect(lit.value, DateTime(2026, 12, 15));
    });

    testWidgets('overdue and due-today bills come first, named so', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home, entity: _urgent));
      final water = find.byKey(const Key('comingUp_bill_water'));
      final gas = find.byKey(const Key('comingUp_bill_gas'));
      final electricity = find.byKey(const Key('comingUp_bill_electricity'));
      expect(
        find.descendant(of: water, matching: find.text('Overdue')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: gas, matching: find.text('Due today')),
        findsOneWidget,
      );
      expect(tester.getTopLeft(water).dy, lessThan(tester.getTopLeft(gas).dy));
      expect(
        tester.getTopLeft(gas).dy,
        lessThan(tester.getTopLeft(electricity).dy),
      );
      expect(find.text('5 by 30 Dec'), findsOneWidget);
    });

    testWidgets('bills unavailable: the notice sits under Coming up', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.billsUnavailable));
      final heading = tester.getTopLeft(find.text('Coming up')).dy;
      final retry = tester.getTopLeft(find.byKey(const Key('homeTryAgain'))).dy;
      final ravi = tester.getTopLeft(
        find.byKey(const Key('comingUp_tab_ravi')),
      );
      expect(heading, lessThan(retry));
      expect(retry, lessThan(ravi.dy));
    });

    testWidgets('Today and December headings carry their facts', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('₹300 spent'), findsOneWidget);
      expect(find.text('This budget'), findsOneWidget);
      expect(find.text('22 days left, today included'), findsOneWidget);
    });

    testWidgets('200% text: rows still hold and nothing overflows', (
      tester,
    ) async {
      await pumpHome(
        tester,
        homeState(HomeScenario.home),
        textScale: 2,
        size: const Size(360, 3200),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('comingUp_bill_electricity')),
        findsOneWidget,
      );
    });

    testWidgets('a not-linked bill due today is a row, and no notice', (
      tester,
    ) async {
      await pumpHome(
        tester,
        homeState(
          HomeScenario.home,
          entity: _unlinkedUnlisted,
          stops: [LineStop(day: homeEnd, kind: LineStopKind.end, title: '')],
          unlinkedToday: [
            LineStop(
              day: homeToday,
              kind: LineStopKind.notLinked,
              title: 'Phone',
              amount: 649,
              id: 'phone',
            ),
          ],
        ),
      );
      final row = find.byKey(const Key('comingUp_notLinked_phone'));
      expect(row, findsOneWidget);
      for (final t in ['Phone', 'Today', '₹649', 'Not set aside']) {
        expect(
          find.descendant(of: row, matching: find.text(t)),
          findsOneWidget,
        );
      }
      expect(find.text('Bills not linked'), findsNothing);
      expect(find.textContaining('Nothing due'), findsNothing);
    });

    testWidgets('bills not linked that no row lists: the notice sits under '
        'Coming up and "Nothing due" is not said', (tester) async {
      await pumpHome(
        tester,
        homeState(
          HomeScenario.home,
          entity: _unlinkedUnlisted,
          stops: [LineStop(day: homeEnd, kind: LineStopKind.end, title: '')],
        ),
      );
      expect(find.textContaining('Nothing due'), findsNothing);
      final heading = tester.getTopLeft(find.text('Coming up')).dy;
      final notice = tester.getTopLeft(find.text('Bills not linked')).dy;
      final today = tester.getTopLeft(find.text('Today')).dy;
      expect(heading, lessThan(notice));
      expect(notice, lessThan(today));
    });

    testWidgets('nothing due and nothing to disclose says so', (tester) async {
      await pumpHome(
        tester,
        homeState(
          HomeScenario.home,
          entity: safeToSpend(
            budgetId: 'december',
            name: 'December',
            currency: 'INR',
            amount: 30000,
            start: homeStart,
            end: homeEnd,
            today: homeToday,
            periodSpent: 6000,
            todaySpent: 300,
          ),
          stops: [LineStop(day: homeEnd, kind: LineStopKind.end, title: '')],
        ),
      );
      expect(find.text('Nothing due by 30 Dec.'), findsOneWidget);
    });

    testWidgets('a bill due twice in the period gets two rows', (tester) async {
      final twice = [
        LineStop(
          day: DateTime(2026, 12, 14),
          kind: LineStopKind.notLinked,
          title: 'Gym',
          amount: 200,
          id: 'gym',
        ),
        LineStop(
          day: DateTime(2026, 12, 21),
          kind: LineStopKind.notLinked,
          title: 'Gym',
          amount: 200,
          id: 'gym',
        ),
        LineStop(day: homeEnd, kind: LineStopKind.end, title: ''),
      ];
      await pumpHome(tester, homeState(HomeScenario.home, stops: twice));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('comingUp_notLinked_gym')), findsOneWidget);
      expect(
        find.byKey(const Key('comingUp_notLinked_gym_2026-12-21')),
        findsOneWidget,
      );
    });

    testWidgets('pay later folds into Coming up: no separate section', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      expect(find.byKey(const Key('payLaterHomeRow')), findsNothing);
    });

    testWidgets('a tab with no settle-up day reads "any time" and "Owed"', (
      tester,
    ) async {
      final e = homeEntity(HomeScenario.home);
      final items = comingUpItems(
        e,
        homeStops(HomeScenario.home),
        tabs: [_ledger('kirana', 'Kirana', 300)],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ComingUpSection(entity: e, items: items),
            ),
          ),
        ),
      );
      final row = find.byKey(const Key('comingUp_tab_kirana'));
      for (final t in ['Kirana', 'Pay later, any time', '₹300', 'Owed']) {
        expect(
          find.descendant(of: row, matching: find.text(t)),
          findsOneWidget,
        );
      }
      // Counted in the heading: only what falls due by 30 Dec.
      expect(find.text('3 by 30 Dec'), findsOneWidget);
    });
  });
}
