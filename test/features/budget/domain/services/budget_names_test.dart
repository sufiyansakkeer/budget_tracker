import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/services/budget_names.dart';

void main() {
  group('forPeriod (spec §4.3)', () {
    test('one month: its name', () {
      expect(
        BudgetNames.forPeriod(DateTime(2026, 12, 9), DateTime(2026, 12, 31)),
        'December',
      );
    });

    test('35 days or less ending by the 7th: the start’s month', () {
      expect(
        BudgetNames.forPeriod(DateTime(2026, 12, 9), DateTime(2027, 1, 7)),
        'December',
      );
    });

    test('35 days or less ending later: both months', () {
      expect(
        BudgetNames.forPeriod(DateTime(2026, 12, 15), DateTime(2027, 1, 14)),
        'Dec–Jan',
      );
    });

    test('longer: Personal', () {
      expect(
        BudgetNames.forPeriod(DateTime(2026, 12, 1), DateTime(2027, 2, 28)),
        'Personal',
      );
    });
  });

  group('next', () {
    BudgetEntity named(String name) => BudgetEntity(
      id: 'b',
      name: name,
      monthlyAmount: 1,
      remainingAmount: 1,
      currency: 'INR',
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 30),
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 1),
    );
    final start = DateTime(2026, 12, 1);
    final end = DateTime(2026, 12, 31);

    test('a name its dates gave moves on with them', () {
      expect(BudgetNames.next(named('November'), start, end), 'December');
    });

    test('a name of its own stays', () {
      expect(BudgetNames.next(named('Household'), start, end), 'Household');
    });

    test('a month name rolls to the next month, never to two months', () {
      final december = named('December').copyWith(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 30),
      );
      // After December: 31 Dec – 29 Jan would be "Dec–Jan".
      expect(
        BudgetNames.next(
          december,
          DateTime(2026, 12, 31),
          DateTime(2027, 1, 29),
        ),
        'January',
      );
      // Started early, today: 28 Dec – 27 Jan.
      expect(
        BudgetNames.next(
          december,
          DateTime(2026, 12, 28),
          DateTime(2027, 1, 27),
        ),
        'January',
      );
    });

    test('a two-month name keeps naming by its dates', () {
      final midMonth = named('Oct–Nov').copyWith(
        startDate: DateTime(2026, 10, 15),
        endDate: DateTime(2026, 11, 14),
      );
      expect(
        BudgetNames.next(
          midMonth,
          DateTime(2026, 11, 15),
          DateTime(2026, 12, 14),
        ),
        'Nov–Dec',
      );
    });
  });
}
