import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_budget_days_usecase.dart';

void main() {
  final calculator = SafeToSpendCalculator(BudgetCalculationService());

  SafeToSpendEntity entity({DateTime? today}) => calculator.calculate(
    SafeToSpendInput(
      budgetId: 'b1',
      budgetName: 'October',
      currency: 'INR',
      startDate: DateTime(2026, 10, 1),
      endDate: DateTime(2026, 10, 30),
      today: today ?? DateTime(2026, 10, 3),
      budgetAmount: 3000,
      periodSpent: 300,
      todaySpent: 50,
      committedSpentInPeriod: 0,
      committedSpentToday: 0,
      commitments: const [],
    ),
  );

  DayTarget day(int d, double target, double spent) => DayTarget(
    date: DateTime(2026, 10, d),
    target: target,
    spent: spent,
    result: target - spent,
  );

  test('reads the targets oldest first, with the engine\'s today, end and '
      'forecast', () async {
    final e = entity();
    final asked = <String>[];
    final read = GetReportBudgetDaysUseCase(
      safeToSpend: (id, now) async {
        asked.add('sts $id $now');
        return BudgetSuccess(e);
      },
      dayTargets: (id, now) async {
        asked.add('targets $id $now');
        return {
          DateTime(2026, 10, 3): day(3, 95, 50),
          DateTime(2026, 10, 1): day(1, 100, 150),
          DateTime(2026, 10, 2): day(2, 98, 100),
        };
      },
    );
    final now = DateTime(2026, 10, 3, 9);
    final days = await read('b1', now);

    expect(days, isNotNull);
    expect(days!.days.map((d) => d.date.day), [1, 2, 3]);
    expect(days.today, e.today);
    expect(days.endDate, e.endDate);
    expect(days.forecast, e.forecast);
    expect(asked, ['sts b1 $now', 'targets b1 $now']);
  });

  test('none when the engine cannot answer', () async {
    final read = GetReportBudgetDaysUseCase(
      safeToSpend: (_, _) async => const BudgetError(
        BudgetFailure(type: BudgetErrorType.notFound, message: 'gone'),
      ),
      dayTargets: (_, _) async => fail('not read'),
    );
    expect(await read('b1', DateTime(2026, 10, 3)), isNull);
  });

  test('a budget that has not started has no days, only what it will '
      'start with', () async {
    final read = GetReportBudgetDaysUseCase(
      safeToSpend: (_, _) async =>
          BudgetSuccess(entity(today: DateTime(2026, 9, 20))),
      dayTargets: (_, _) async => fail('not read'),
    );
    final days = await read('b1', DateTime(2026, 9, 20));
    expect(days!.days, isEmpty);
    expect(days.notStarted, isTrue);
    expect(days.ended, isFalse);
    expect(days.safeToSpend!.budgetAmount, 3000);
  });

  test('an ended budget is replayed by the engine on its last day, with '
      'its final result and no forecast', () async {
    final ended = entity(today: DateTime(2026, 11, 5));
    final asked = <DateTime>[];
    final read = GetReportBudgetDaysUseCase(
      safeToSpend: (_, _) async => BudgetSuccess(ended),
      dayTargets: (_, at) async {
        asked.add(at);
        return {
          DateTime(2026, 10, 30): day(30, 90, 100),
          DateTime(2026, 10, 1): day(1, 100, 150),
        };
      },
    );
    final days = await read('b1', DateTime(2026, 11, 5));

    expect(asked, [DateTime(2026, 10, 30, 12)]);
    expect(days, isNotNull);
    expect(days!.ended, isTrue);
    expect(days.days.map((d) => d.date.day), [1, 30]);
    expect(days.today, DateTime(2026, 10, 30));
    expect(days.forecast, isNull);
    expect(days.safeToSpend, ended);
  });
}
