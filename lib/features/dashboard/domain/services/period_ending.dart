import '../../../../core/currency/money_math.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';

/// How a period's ending reads: the one result its verdict leads with.
enum EndingVerdict {
  /// The savings goal was kept: "Savings goal met".
  savingsMet,

  /// Not over, but less than the savings goal was left: "Savings goal
  /// ₹500 short".
  savingsShort,

  /// No savings goal, not over: "November closed ₹3,240 under".
  under,

  /// As [under], with money lent or borrowed in the balance: "November
  /// closed with ₹3,240 left".
  left,

  /// Money lent or paid back took more than was left, without overspending:
  /// "November closed ₹640 short".
  short,

  /// More was spent than the budget: "November ran ₹640 over".
  over,
}

/// How an ended budget came out, from the engine's result for it ([e]'s
/// final balance, kept aside and savings goal). Pure arithmetic on the
/// calculator's figures (CALCULATION_RULES: the ended phase); nothing is
/// worked out again.
class PeriodEnding {
  final SafeToSpendEntity e;

  const PeriodEnding(this.e);

  MoneyMath get _money => MoneyMath.forCurrency(e.currency);

  bool get over => e.isOverBudget;
  double get overBy => e.balanceAmount;
  double get left => e.availableBalance;
  double get kept => e.reservedAmount ?? 0;
  double get savings => e.savingsTarget ?? 0;

  /// What was left beyond what was kept aside and saved.
  double get notSpent => _money.toAmount(
    _money.toUnits(left) - _money.toUnits(kept) - _money.toUnits(savings),
  );

  bool get savingsMet => savings > 0 && notSpent >= 0;

  /// How much of the savings goal wasn't kept (0 when met or no goal).
  double get savingsShortBy {
    if (savings <= 0 || over || notSpent >= 0) return 0;
    final short = -notSpent;
    return short < savings ? short : savings;
  }

  EndingVerdict get verdict => over
      ? EndingVerdict.over
      : left < 0
      ? EndingVerdict.short
      : savings <= 0
      ? (e.loanEffect == 0 ? EndingVerdict.under : EndingVerdict.left)
      : savingsMet
      ? EndingVerdict.savingsMet
      : EndingVerdict.savingsShort;

  /// The amount the verdict names: over by, under by (the final balance),
  /// or the goal's shortfall; none when the goal was met.
  double get verdictAmount => switch (verdict) {
    EndingVerdict.over => overBy,
    EndingVerdict.under || EndingVerdict.left => left,
    EndingVerdict.short => -left,
    EndingVerdict.savingsShort => savingsShortBy,
    EndingVerdict.savingsMet => 0,
  };
}
