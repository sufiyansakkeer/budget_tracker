import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/domain/entities/repeat_purchase.dart';

/// An expense [daysAgo] days before 9 Dec 2026, at [hour].
RecentExpenseEntity bought(
  String id,
  String? note,
  double amount, {
  int daysAgo = 1,
  int hour = 12,
  String category = 'Food',
  String? billId,
}) {
  final at = DateTime(2026, 12, 9 - daysAgo, hour);
  return RecentExpenseEntity(
    id: id,
    amount: amount,
    categoryId: category.toLowerCase(),
    categoryName: category,
    categoryIcon: 'restaurant',
    categoryColorHex: '#FF6B6B',
    note: note,
    date: at,
    createdAt: at,
    billId: billId,
  );
}

({String id, String name})? noTab(String _) => null;

void main() {
  test('offers what was bought on two or more days, most days first', () {
    final picked = RepeatPurchase.pick(
      before: [
        bought('c1', 'Chai', 20, daysAgo: 1),
        bought('c2', 'Chai', 20, daysAgo: 2),
        bought('c3', 'Chai', 25, daysAgo: 3),
        bought('l1', 'Lunch', 120, daysAgo: 1),
        bought('l2', 'Lunch', 110, daysAgo: 4),
        // Twice on one day is one day: not offered.
        bought('s1', 'Snacks', 40, daysAgo: 2, hour: 10),
        bought('s2', 'Snacks', 40, daysAgo: 2, hour: 16),
      ],
      todays: const [],
      tabOf: noTab,
    );
    expect(picked.map((p) => p.title), ['Chai', 'Lunch']);
    // The newest amount: yesterday's chai, yesterday's lunch.
    expect(picked.map((p) => p.amount), [20, 120]);
  });

  test('ties go to the most recent, and at most three are offered', () {
    final picked = RepeatPurchase.pick(
      before: [
        for (final (i, title) in ['A', 'B', 'C', 'D'].indexed) ...[
          bought('${title}1', title, 10, daysAgo: 10),
          bought('${title}2', title, 10, daysAgo: 5 - i),
        ],
      ],
      todays: const [],
      tabOf: noTab,
    );
    expect(picked.map((p) => p.title), ['D', 'C', 'B']);
  });

  test('a note groups regardless of case; no note goes by its category', () {
    final picked = RepeatPurchase.pick(
      before: [
        bought('a', 'lunch', 100, daysAgo: 3),
        bought('b', 'Lunch ', 120, daysAgo: 1),
        bought('c', null, 300, daysAgo: 2, category: 'Fuel'),
        bought('d', '  ', 320, daysAgo: 1, category: 'Fuel'),
      ],
      todays: const [],
      tabOf: noTab,
    );
    final lunch = picked.firstWhere((p) => p.title == 'Lunch');
    expect(lunch.note, 'Lunch');
    expect(lunch.amount, 120);
    final fuel = picked.firstWhere((p) => p.title == 'Fuel');
    // Recorded again without a note, as it was.
    expect(fuel.note, isNull);
    expect(fuel.categoryId, 'fuel');
  });

  test('bill payments are never offered', () {
    final picked = RepeatPurchase.pick(
      before: [
        bought('r1', 'Rent', 9000, daysAgo: 1, billId: 'rent'),
        bought('r2', 'Rent', 9000, daysAgo: 2, billId: 'rent'),
      ],
      todays: const [],
      tabOf: noTab,
    );
    expect(picked, isEmpty);
  });

  test('today only counts: it never adds to or reorders the list', () {
    final picked = RepeatPurchase.pick(
      before: [
        bought('c1', 'Chai', 20, daysAgo: 1),
        bought('c2', 'Chai', 20, daysAgo: 2),
        bought('x', 'Cake', 90, daysAgo: 1),
      ],
      todays: [
        bought('t1', 'chai', 20, daysAgo: 0),
        bought('t2', 'Chai', 20, daysAgo: 0),
        bought('t3', 'Cake', 90, daysAgo: 0),
      ],
      tabOf: noTab,
    );
    expect(picked.map((p) => p.title), ['Chai']);
    expect(picked.single.today, 2);
  });

  test('it goes on the tab the newest one was bought on', () {
    final picked = RepeatPurchase.pick(
      before: [
        bought('l1', 'Lunch', 100, daysAgo: 3),
        bought('l2', 'Lunch', 120, daysAgo: 1),
      ],
      todays: const [],
      tabOf: (id) => id == 'l2' ? (id: 'ravi', name: "Ravi's canteen") : null,
    );
    expect(picked.single.tabId, 'ravi');
    expect(picked.single.tabName, "Ravi's canteen");
  });
}
