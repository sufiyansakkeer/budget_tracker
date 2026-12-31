import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/reports/domain/services/report_budgets.dart';

/// Which budget a report is set beside in Day by day.
void main() {
  final today = DateTime(2026, 12, 9, 10);

  BudgetEntity budget(
    String id,
    DateTime start,
    DateTime end, {
    String currency = 'INR',
    double amount = 1000,
  }) => BudgetEntity(
    id: id,
    name: id,
    monthlyAmount: amount,
    remainingAmount: amount,
    currency: currency,
    startDate: start,
    endDate: end,
    createdAt: start,
    updatedAt: start,
  );

  final december = budget(
    'december',
    DateTime(2026, 12, 1),
    DateTime(2026, 12, 30),
  );
  final november = budget(
    'november',
    DateTime(2026, 11, 1),
    DateTime(2026, 11, 30),
  );
  final october = budget(
    'october',
    DateTime(2026, 10, 1),
    DateTime(2026, 10, 31),
  );
  final all = [december, november, october];

  String? beside(BudgetEntity shown, {String? before, List<BudgetEntity>? of}) {
    return ReportBudgets.comparison(
      shown,
      shownBeforeId: before,
      all: of ?? all,
      today: today,
    )?.id;
  }

  test('the budget shown before it, else the one that ended before it', () {
    expect(beside(december), 'november');
    expect(beside(november), 'october');
    expect(beside(november, before: 'december'), 'december');
    expect(beside(december, before: 'october'), 'october');
    expect(beside(october), isNull);
  });

  test('one shown before that does not compare gives way to the one that '
      'ended before', () {
    final trip = budget('trip', DateTime(2026, 12, 2), DateTime(2026, 12, 28));
    expect(beside(december, before: 'trip', of: [...all, trip]), 'november');
    expect(beside(december, before: 'gone'), 'november');
  });

  test('never another currency, one running beside it, one that has only '
      'just begun, or one much longer or shorter', () {
    bool compares(BudgetEntity b) => ReportBudgets.compares(december, b, today);
    BudgetEntity until(int days, {String currency = 'INR'}) => budget(
      'before',
      DateTime(2026, 11, 30 - days + 1),
      DateTime(2026, 11, 30),
      currency: currency,
    );

    expect(compares(until(30)), isTrue);
    expect(compares(until(30, currency: 'USD')), isFalse);
    expect(compares(until(20)), isTrue);
    expect(compares(until(19)), isFalse);
    expect(compares(until(45)), isTrue);
    expect(compares(until(46)), isFalse);
    expect(
      compares(
        budget('beside', DateTime(2026, 11, 20), DateTime(2026, 12, 15)),
      ),
      isFalse,
    );
    // December's first day: one day is no line.
    expect(
      ReportBudgets.compares(december, november, DateTime(2026, 12, 1, 9)),
      isFalse,
    );
    expect(ReportBudgets.compares(december, december, today), isFalse);
  });

  group('two sets of budgets for the same dates', () {
    BudgetEntity of(String id, int month, double amount, {String? currency}) =>
        budget(
          id,
          DateTime(2026, month, 1),
          DateTime(2026, month, 30),
          amount: amount,
          currency: currency ?? 'INR',
        );
    final homeDecember = of('m-home', 12, 30000);
    final personalDecember = of('c-personal', 12, 6000);
    // The id that sorts last is each time the other set's.
    final homeNovember = of('a-home', 11, 28000);
    final personalNovember = of('z-personal', 11, 6500);
    final both = [
      homeDecember,
      personalDecember,
      homeNovember,
      personalNovember,
    ];

    test('each goes with the one closest to its amount, in any order', () {
      for (final list in [both, both.reversed.toList()]) {
        for (final (shown, before) in [
          (homeDecember, 'a-home'),
          (personalDecember, 'z-personal'),
        ]) {
          expect(ReportBudgets.previous(shown, list)?.id, before);
          expect(ReportBudgets.before(shown, list).first.id, before);
          expect(beside(shown, of: list), before);
        }
      }
    });

    test('the one shown before gives way to its closer twin', () {
      // Within half, so only the set tells them apart.
      final otherNovember = of('z-other', 11, 20000);
      final list = [homeDecember, homeNovember, otherNovember];
      expect(beside(homeDecember, before: 'z-other', of: list), 'a-home');
      expect(beside(homeDecember, before: 'a-home', of: list), 'a-home');
    });

    test('the dates still come first', () {
      final later = budget(
        'later',
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 30),
        amount: 20000,
      );
      expect(
        ReportBudgets.previous(homeDecember, [...both, later])?.id,
        'later',
      );
    });

    test('equally close: the higher id, whatever the order', () {
      final low = of('b-low', 11, 29000);
      final high = of('y-high', 11, 31000);
      for (final list in [
        [homeDecember, low, high],
        [high, low, homeDecember],
      ]) {
        expect(ReportBudgets.previous(homeDecember, list)?.id, 'y-high');
      }
    });
  });

  test('no line for a budget less than half, or more than twice, as large; '
      'it is still the one before', () {
    BudgetEntity before(double amount) => budget(
      'before',
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 30),
      amount: amount,
    );
    for (final (amount, line) in [
      (499.0, false),
      (500.0, true),
      (2000.0, true),
      (2001.0, false),
    ]) {
      final other = before(amount);
      expect(
        ReportBudgets.compares(december, other, today),
        line,
        reason: '$amount',
      );
      expect(ReportBudgets.previous(december, [december, other]), other);
    }
  });
}
