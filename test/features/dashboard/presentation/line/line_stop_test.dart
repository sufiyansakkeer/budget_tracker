import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';

import '../widgets/safe_to_spend_fixtures.dart';

/// Spec §8: "December" ₹30,000, 1–30 Dec 2026, today Wed 9 Dec. Electricity
/// ₹2,200 linked (15 Dec), Netflix ₹649 not linked (21 Dec), Ravi's canteen
/// settles up on 15 Dec.
final _today = DateTime(2026, 12, 9);
final _start = DateTime(2026, 12, 1);
final _end = DateTime(2026, 12, 30);

BillEntity _bill(
  String id,
  String title,
  double amount,
  DateTime due, {
  String currency = 'INR',
  String? budgetId,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: currency,
  category: BillCategory.electricity,
  dueDate: due,
  budgetId: budgetId,
  createdAt: DateTime(2026, 11, 1),
  updatedAt: DateTime(2026, 11, 1),
);

PayLaterTab _tab(String id, String name, {String currency = 'INR'}) =>
    PayLaterTab(
      id: id,
      name: name,
      category: PayLaterTabCategory.foodDining,
      currency: currency,
      rhythm: const MonthlyDay(day: 15),
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 1),
    );

final _electricity = _bill(
  'electricity',
  'Electricity',
  2200,
  DateTime(2026, 12, 15),
  budgetId: 'b1',
);
final _netflix = _bill('netflix', 'Netflix', 649, DateTime(2026, 12, 21));
final _ravi = _tab('ravi', 'Ravi’s canteen');

SafeToSpendEntity _entity({bool billsUnavailable = false}) => safeToSpend(
  name: 'December',
  amount: 30000,
  today: _today,
  start: _start,
  end: _end,
  periodSpent: 6000,
  todaySpent: 300,
  commitments: [
    bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
  ],
  billsUnavailable: billsUnavailable,
  reserved: 1000,
  savings: 2000,
);

List<LineStop> _build({
  bool billsUnavailable = false,
  List<(DateTime, BillEntity)>? unlinked,
  List<(PayLaterTab, DateTime)>? settleUps,
}) => buildLineStops(
  entity: _entity(billsUnavailable: billsUnavailable),
  billsById: {'electricity': _electricity, 'netflix': _netflix},
  unlinkedOccurrences: unlinked ?? [(DateTime(2026, 12, 21), _netflix)],
  settleUps: settleUps ?? [(_ravi, DateTime(2026, 12, 15))],
);

void main() {
  test('default_stops', () {
    final stops = _build();

    expect(stops, [
      LineStop(
        day: DateTime(2026, 12, 15),
        kind: LineStopKind.bill,
        title: 'Electricity',
        amount: 2200,
        id: 'electricity',
      ),
      LineStop(
        day: DateTime(2026, 12, 15),
        kind: LineStopKind.tab,
        title: 'Ravi’s canteen',
        id: 'ravi',
      ),
      LineStop(
        day: DateTime(2026, 12, 21),
        kind: LineStopKind.notLinked,
        title: 'Netflix',
        amount: 649,
        id: 'netflix',
      ),
      LineStop(day: DateTime(2026, 12, 30), kind: LineStopKind.end, title: ''),
    ]);
  });

  test('bills_unavailable_drops_bills_and_notLinked', () {
    final stops = _build(billsUnavailable: true);

    expect(stops.map((s) => s.kind), [LineStopKind.tab, LineStopKind.end]);
    expect(stops.first.day, DateTime(2026, 12, 15));
  });

  test('tab_stops_never_change_safe', () {
    final before = _entity();
    final entity = _entity();
    final safe = entity.dailySafeToSpend;

    buildLineStops(
      entity: entity,
      billsById: {'electricity': _electricity},
      unlinkedOccurrences: const [],
      settleUps: [
        (_ravi, DateTime(2026, 12, 15)),
        (_tab('sharma', 'Sharma General Store'), DateTime(2026, 12, 28)),
      ],
    );

    expect(entity, before);
    expect(entity.dailySafeToSpend, safe);
  });

  test('only_stops_after_today_and_on_or_before_the_end', () {
    final stops = _build(
      unlinked: [
        (_today, _netflix), // today: not after today
        (DateTime(2026, 12, 31), _netflix), // after the end
        (DateTime(2026, 12, 21), _netflix),
      ],
      settleUps: [
        (_ravi, DateTime(2026, 12, 8)), // before today
        (_ravi, DateTime(2026, 12, 31)), // after the end
        (_ravi, DateTime(2026, 12, 30)),
      ],
    );

    expect(stops.map((s) => (s.day.day, s.kind)), [
      (15, LineStopKind.bill),
      (21, LineStopKind.notLinked),
      (30, LineStopKind.tab),
      (30, LineStopKind.end),
    ]);
  });

  test('not_linked_stops_only_in_the_budget_currency', () {
    final stops = _build(
      unlinked: [
        (
          DateTime(2026, 12, 20),
          _bill('aws', 'AWS', 40, DateTime(2026, 12, 20), currency: 'USD'),
        ),
      ],
      settleUps: const [],
    );

    expect(stops.map((s) => s.kind), [LineStopKind.bill, LineStopKind.end]);
  });

  test('overdue_commitments_are_not_stops', () {
    final entity = safeToSpend(
      amount: 30000,
      today: _today,
      start: _start,
      end: _end,
      commitments: [
        bill('rent', 5000, DateTime(2026, 12, 2), overdue: true),
        bill('electricity', 2200, DateTime(2026, 12, 15)),
      ],
    );

    final stops = buildLineStops(
      entity: entity,
      billsById: const {},
      unlinkedOccurrences: const [],
      settleUps: const [],
    );

    expect(stops.map((s) => (s.day.day, s.kind)), [
      (15, LineStopKind.bill),
      (30, LineStopKind.end),
    ]);
  });

  test('foreign_currency_tab_not_on_line', () {
    final stops = _build(
      settleUps: [
        (_tab('dubai', 'Dubai café', currency: 'AED'), DateTime(2026, 12, 18)),
        (_ravi, DateTime(2026, 12, 15)),
      ],
    );

    expect(stops.where((s) => s.kind == LineStopKind.tab).map((s) => s.id), [
      'ravi',
    ]);
  });

  group('unlinkedBeforeLine', () {
    final water = _bill('water', 'Water', 350, _today);
    final phone = _bill('phone', 'Phone', 399, DateTime(2026, 12, 5));
    final occurrences = [
      (_today, water),
      (DateTime(2026, 12, 21), _netflix),
      (_today, _bill('aws', 'AWS', 40, _today, currency: 'USD')),
      (DateTime(2026, 12, 5), phone),
    ];

    test('overdue and today, oldest first, only the budget currency', () {
      expect(
        unlinkedBeforeLine(entity: _entity(), unlinkedOccurrences: occurrences),
        [
          LineStop(
            day: DateTime(2026, 12, 5),
            kind: LineStopKind.notLinked,
            title: 'Phone',
            amount: 399,
            id: 'phone',
          ),
          LineStop(
            day: _today,
            kind: LineStopKind.notLinked,
            title: 'Water',
            amount: 350,
            id: 'water',
          ),
        ],
      );
    });

    test('none when bills could not be read', () {
      expect(
        unlinkedBeforeLine(
          entity: _entity(billsUnavailable: true),
          unlinkedOccurrences: occurrences,
        ),
        isEmpty,
      );
    });
  });
}
