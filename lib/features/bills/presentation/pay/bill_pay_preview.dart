import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../domain/entities/bill_entity.dart';

/// What a bill payment not yet saved does to its budget today: the
/// engine's own figures ([SafeToSpendCalculator.calculate]) on the input
/// as it will be once the expense is written. Nothing here divides or
/// rounds; it only moves the amounts where `PayBillUseCase` will write
/// them (CALCULATION_RULES.md, "Why committed payments are not added
/// back").
///
/// - A payment that settles a set-aside occurrence ([committed]): the
///   occurrence leaves the commitments, and the amount paid is period
///   spending and committed spending (today's too, when paid today). Paid
///   at the amount set aside, nothing moves; paid at more, only the extra
///   lowers the figures.
/// - Any other payment, or a plain expense: the amount is plain spending
///   on [date] (today's discretionary spending when paid today).
abstract final class BillPayPreview {
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  /// The budget today, as it is.
  static SafeToSpendEntity before(SafeToSpendInput input) =>
      _calculator.calculate(input);

  /// The budget today once [amount] of [bill] is recorded on [date].
  static SafeToSpendEntity after(
    SafeToSpendInput input, {
    required BillEntity bill,
    required double amount,
    required DateTime date,
    required bool committed,
  }) {
    final day = date.dateOnly;
    final today = input.today.dateOnly;
    final inPeriod =
        !day.isBefore(input.startDate.dateOnly) &&
        !day.isAfter(input.endDate.dateOnly);
    if (amount <= 0 || !inPeriod) return before(input);

    final money = MoneyMath.forCurrency(input.currency);
    double plus(double a) =>
        money.toAmount(money.toUnits(a) + money.toUnits(amount));
    final isToday = day == today;

    var commitments = input.commitments;
    if (committed && commitments != null) {
      // The occurrence being paid: the bill's stored due date.
      final due = bill.dueDate.dateOnly;
      final paid = commitments.indexWhere(
        (c) => c.billId == bill.id && c.dueDate.dateOnly == due,
      );
      if (paid >= 0) {
        commitments = List<CommitmentOccurrence>.of(commitments)
          ..removeAt(paid);
      }
    }

    return _calculator.calculate(
      SafeToSpendInput(
        budgetId: input.budgetId,
        budgetName: input.budgetName,
        currency: input.currency,
        startDate: input.startDate,
        endDate: input.endDate,
        today: input.today,
        budgetAmount: input.budgetAmount,
        periodSpent: plus(input.periodSpent),
        todaySpent: isToday ? plus(input.todaySpent) : input.todaySpent,
        committedSpentInPeriod: committed
            ? plus(input.committedSpentInPeriod)
            : input.committedSpentInPeriod,
        committedSpentToday: committed && isToday
            ? plus(input.committedSpentToday)
            : input.committedSpentToday,
        commitments: commitments,
        currencyExcluded: input.currencyExcluded,
        unlinked: input.unlinked,
        reservedAmount: input.reservedAmount,
        savingsTarget: input.savingsTarget,
        thresholds: input.thresholds,
      ),
    );
  }
}
