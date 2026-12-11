import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/presentation/line/home_copy.dart';
import 'package:monivo/features/budget/presentation/widgets/money_map.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/dashboard/presentation/line/line_labels.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';

import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';
import '../../../../helpers/pay_later_fixtures.dart';
import 'home_harness.dart';

/// December with Electricity on 15 Dec plus Water (overdue since 7 Dec)
/// and Gas (due today): the spec lists the urgent two first.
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
        unlinkedBeforeLine: [_phoneToday],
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

    test('an overdue bill not linked is an overdue row among the overdue '
        'bills, by date', () {
      final items = comingUpItems(
        _urgent,
        homeStops(HomeScenario.home),
        unlinkedBeforeLine: [
          LineStop(
            day: DateTime(2026, 12, 5),
            kind: LineStopKind.notLinked,
            title: 'Phone',
            amount: 399,
            id: 'phone',
          ),
        ],
      );
      expect([for (final i in items) i.title].take(3), [
        'Phone',
        'Water',
        'Gas',
      ]);
      final phone = items.first;
      expect(phone.kind, LineStopKind.notLinked);
      expect(phone.overdue, isTrue);
      expect(ComingUpRow.state(phone, homeToday), HomeCopy.overdue);
      expect(ComingUpRow.when(phone, homeToday), 'Sat 5 Dec, 4 days ago');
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

  group('Home, Coming up', () {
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
        (
          'comingUp_bill_electricity_2026-12-15',
          ['Electricity', '₹2,200', 'Set aside'],
        ),
        ('comingUp_tab_ravi', ["Ravi's canteen", 'Settle up']),
        (
          'comingUp_notLinked_netflix_2026-12-21',
          ['Netflix', '₹649', 'Not set aside'],
        ),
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
      final row = find.byKey(const Key('comingUp_bill_electricity_2026-12-15'));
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

    testWidgets('the not-linked row offers to link that bill alone', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      await tester.tap(
        find.byKey(const Key('comingUp_notLinked_netflix_2026-12-21')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Link Netflix to December'), findsOneWidget);
      expect(find.text('Link bills'), findsNothing);
    });

    testWidgets('overdue and due-today bills come first, named so', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home, entity: _urgent));
      final water = find.byKey(const Key('comingUp_bill_water_2026-12-07'));
      final gas = find.byKey(const Key('comingUp_bill_gas_2026-12-09'));
      final electricity = find.byKey(
        const Key('comingUp_bill_electricity_2026-12-15'),
      );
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

    testWidgets('bills unavailable: the notice sits under the figure, and '
        'Coming up says it lists tabs only', (tester) async {
      await pumpHome(tester, homeState(HomeScenario.billsUnavailable));
      final figure = tester.getTopLeft(find.byKey(const Key('todayFigure'))).dy;
      final retry = tester.getTopLeft(find.byKey(const Key('homeTryAgain'))).dy;
      final heading = tester.getTopLeft(find.text('Coming up')).dy;
      final why = tester.getTopLeft(find.text(HomeCopy.billsMissingHere)).dy;
      final ravi = tester.getTopLeft(
        find.byKey(const Key('comingUp_tab_ravi')),
      );
      expect(figure, lessThan(retry));
      expect(retry, lessThan(heading));
      expect(heading, lessThan(why));
      expect(why, lessThan(ravi.dy));
    });

    testWidgets('Spent today carries its fact; the budget map is not on '
        'Home (it is in how it\'s worked out)', (tester) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      expect(find.text('Spent today'), findsOneWidget);
      expect(find.byKey(const Key('spentTodayAside')), findsOneWidget);
      expect(find.text('₹300'), findsOneWidget);
      expect(find.text('This budget'), findsNothing);
      expect(find.byType(MoneyMap), findsNothing);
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
        find.byKey(const Key('comingUp_bill_electricity_2026-12-15')),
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
      final row = find.byKey(const Key('comingUp_notLinked_phone_2026-12-09'));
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
      final ending = tester.getTopLeft(find.byKey(const Key('whyTarget'))).dy;
      expect(heading, lessThan(notice));
      expect(notice, lessThan(ending));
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
      expect(
        find.byKey(const Key('comingUp_notLinked_gym_2026-12-14')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('comingUp_notLinked_gym_2026-12-21')),
        findsOneWidget,
      );
    });

    group('a recurring bill paid from its sheet', () {
      ComingUpItem gym(int day, {bool overdue = false}) => ComingUpItem(
        kind: LineStopKind.bill,
        title: 'Gym',
        amount: 200,
        day: DateTime(2026, 12, day),
        id: 'gym',
        overdue: overdue,
      );
      Finder rowOn(int day) => find.byKey(
        Key('comingUp_bill_gym_2026-12-${day.toString().padLeft(2, '0')}'),
      );

      /// Coming up on its own, showing [items]' value; null takes it off
      /// the screen (Home in another state).
      Future<void> pumpSection(
        WidgetTester tester,
        ValueNotifier<List<ComingUpItem>?> items,
      ) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ValueListenableBuilder(
                valueListenable: items,
                builder: (context, list, _) => list == null
                    ? const SizedBox()
                    : ComingUpSection(
                        entity: homeEntity(HomeScenario.home),
                        items: list,
                      ),
              ),
            ),
          ),
        ),
      );

      testWidgets('the paid day leaves showing Paid; the next day keeps its '
          'own row', (tester) async {
        final before = [gym(7, overdue: true), gym(14), gym(21), gym(28)];
        final items = ValueNotifier<List<ComingUpItem>?>(before);
        addTearDown(items.dispose);
        await pumpSection(tester, items);
        expect(rowOn(7), findsOneWidget);
        expect(rowOn(14), findsOneWidget);

        // Paying the 7 Dec visit moves the bill to 14 Dec.
        ComingUpSection.markPaid(before.first);
        items.value = [gym(14), gym(21), gym(28)];
        await tester.pump();
        expect(rowOn(7), findsOneWidget, reason: 'the paid row leaves');
        expect(
          find.descendant(of: rowOn(7), matching: find.text('Paid')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: rowOn(14), matching: find.text('Set aside')),
          findsOneWidget,
          reason: 'the 14 Dec row is still itself',
        );
        await tester.pumpAndSettle();
        expect(rowOn(7), findsNothing);
        expect(rowOn(14), findsOneWidget);

        // Nothing paid lingers: a later removal goes at once, not "Paid".
        items.value = [gym(21), gym(28)];
        await tester.pump();
        expect(rowOn(14), findsNothing);
        expect(find.text('Paid'), findsNothing);
      });

      testWidgets('a mark is forgotten when Coming up goes mid-leave', (
        tester,
      ) async {
        final before = [gym(7, overdue: true), gym(14)];
        final items = ValueNotifier<List<ComingUpItem>?>(before);
        addTearDown(items.dispose);
        await pumpSection(tester, items);
        ComingUpSection.markPaid(before.first);
        items.value = [gym(14)];
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(rowOn(7), findsOneWidget, reason: 'still leaving');

        // Home goes (another state) before the row has left.
        items.value = null;
        await tester.pump();
        expect(rowOn(7), findsNothing);

        // The same day back, then gone without a payment: at once.
        items.value = before;
        await tester.pump();
        expect(rowOn(7), findsOneWidget);
        items.value = [gym(14)];
        await tester.pump();
        expect(rowOn(7), findsNothing);
        expect(find.text('Paid'), findsNothing);
      });

      testWidgets('a mark no row used expires', (tester) async {
        final before = [gym(7, overdue: true), gym(14)];
        final items = ValueNotifier<List<ComingUpItem>?>(before);
        addTearDown(items.dispose);
        var now = DateTime(2026, 12, 9, 9);
        ComingUpSection.now = () => now;
        addTearDown(() => ComingUpSection.now = DateTime.now);
        await pumpSection(tester, items);
        // Marked, but the payment never reached Home in time.
        ComingUpSection.markPaid(before.first);
        now = now.add(ComingUpSection.paidFor + const Duration(seconds: 1));
        items.value = [gym(14)];
        await tester.pump();
        expect(rowOn(7), findsNothing);
        expect(find.text('Paid'), findsNothing);
      });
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
