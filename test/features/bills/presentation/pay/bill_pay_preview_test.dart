import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/presentation/pay/bill_pay_preview.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';

// The spec's world: December ₹30,000, 1–30 Dec, today Wed 9 Dec 2026.
// ₹6,000 spent, ₹300 of it today; Electricity ₹1,850 (15 Dec) and Water
// ₹350 (20 Dec) set aside; ₹1,000 kept aside; ₹2,000 savings goal.
DateTime _day(int d) => DateTime(2026, 12, d);

final _input = SafeToSpendInput(
  budgetId: 'december',
  budgetName: 'December',
  currency: 'INR',
  startDate: _day(1),
  endDate: _day(30),
  today: _day(9),
  budgetAmount: 30000,
  periodSpent: 6000,
  todaySpent: 300,
  commitments: [
    CommitmentOccurrence(
      billId: 'power',
      title: 'Electricity',
      amount: 1850,
      dueDate: _day(15),
    ),
    CommitmentOccurrence(
      billId: 'water',
      title: 'Water',
      amount: 350,
      dueDate: _day(20),
    ),
  ],
  reservedAmount: 1000,
  savingsTarget: 2000,
);

BillEntity _bill(String id, double amount, DateTime due, {String? budgetId}) =>
    BillEntity(
      id: id,
      title: id,
      amount: amount,
      currency: 'INR',
      category: BillCategory.other,
      dueDate: due,
      budgetId: budgetId,
      createdAt: _day(1),
      updatedAt: _day(1),
    );

void main() {
  final power = _bill('power', 1850, _day(15), budgetId: 'december');
  final phone = _bill('phone', 399, _day(5));

  test("today's amount before paying is ₹868.18", () {
    final before = BillPayPreview.before(_input);
    expect(before.dailySafeToSpend, closeTo(868.18, 0.005));
    expect(before.remainingToday, closeTo(568.18, 0.005));
  });

  test('paying a set-aside bill at the amount set aside changes nothing', () {
    final after = BillPayPreview.after(
      _input,
      bill: power,
      amount: 1850,
      date: _day(9),
      committed: true,
    );
    expect(after.dailySafeToSpend, closeTo(868.18, 0.005));
    expect(after.remainingToday, closeTo(568.18, 0.005));
  });

  test('paying it at ₹1,912: only the extra ₹62 lowers today, to ₹865.36', () {
    final after = BillPayPreview.after(
      _input,
      bill: power,
      amount: 1912,
      date: _day(9),
      committed: true,
    );
    expect(after.dailySafeToSpend, closeTo(865.36, 0.005));
  });

  test('paying an unlinked bill today is spending today: ₹169.18 left', () {
    final after = BillPayPreview.after(
      _input,
      bill: phone,
      amount: 399,
      date: _day(9),
      committed: false,
    );
    expect(after.remainingToday, closeTo(169.18, 0.005));
  });

  test('a day outside the budget, or no amount, changes nothing', () {
    final before = BillPayPreview.before(_input);
    for (final (amount, date) in [(399.0, _day(31)), (0.0, _day(9))]) {
      final after = BillPayPreview.after(
        _input,
        bill: phone,
        amount: amount,
        date: date,
        committed: false,
      );
      expect(after.dailySafeToSpend, before.dailySafeToSpend);
      expect(after.remainingToday, before.remainingToday);
    }
  });
}
