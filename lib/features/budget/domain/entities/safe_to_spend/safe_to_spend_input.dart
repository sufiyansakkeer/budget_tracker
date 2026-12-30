import 'package:equatable/equatable.dart';

import 'commitment_occurrence.dart';
import 'currency_excluded_summary.dart';
import 'safe_to_spend_thresholds.dart';
import 'unlinked_commitment_summary.dart';

/// Everything the safe-to-spend engine needs for one budget on one day.
///
/// All amounts are in [currency]. Spending totals are SQL sums bounded to
/// the budget period; "committed" spending is bill payments recorded against
/// this budget for occurrences it had set aside (expenses with a bill id).
class SafeToSpendInput extends Equatable {
  final String budgetId;
  final String budgetName;
  final String currency;
  final DateTime startDate;
  final DateTime endDate;

  /// The day being evaluated; only its date is used.
  final DateTime today;

  final double budgetAmount;

  /// All spending in the period, including committed bill payments.
  final double periodSpent;

  /// All spending today, including committed bill payments. Ignored when
  /// today is outside the period.
  final double todaySpent;

  /// The part of [periodSpent] that settled set-aside bill occurrences.
  final double committedSpentInPeriod;

  /// The part of [todaySpent] that settled set-aside bill occurrences.
  final double committedSpentToday;

  /// Unpaid bill occurrences to set aside. `null` = bills could not be read
  /// (unavailable), which is different from an empty list (no bills due).
  final List<CommitmentOccurrence>? commitments;

  /// Loan movements in the period, signed: money borrowed or paid back to
  /// the user adds, money lent or paid back by the user takes away. Neither
  /// spending nor income.
  final double loanEffect;

  /// How far today's loan movements changed what is free to spend, signed:
  /// the part of [loanEffect] dated today, less what it set aside.
  final double loansToday;

  /// Borrowed money still to be paid back from this budget
  /// ([CommitmentOccurrence.loan]). Kept apart from [commitments], so bills
  /// that could not be read don't drop it.
  final List<CommitmentOccurrence> loanCommitments;

  final CurrencyExcludedSummary currencyExcluded;
  final UnlinkedCommitmentSummary unlinked;

  /// Money kept aside in this budget. `null` = not set.
  final double? reservedAmount;

  /// Money the user wants left at the end of the period. `null` = not set.
  final double? savingsTarget;

  final SafeToSpendThresholds thresholds;

  const SafeToSpendInput({
    required this.budgetId,
    required this.budgetName,
    required this.currency,
    required this.startDate,
    required this.endDate,
    required this.today,
    required this.budgetAmount,
    required this.periodSpent,
    required this.todaySpent,
    this.committedSpentInPeriod = 0,
    this.committedSpentToday = 0,
    required this.commitments,
    this.loanEffect = 0,
    this.loansToday = 0,
    this.loanCommitments = const [],
    this.currencyExcluded = CurrencyExcludedSummary.none,
    this.unlinked = UnlinkedCommitmentSummary.none,
    this.reservedAmount,
    this.savingsTarget,
    this.thresholds = const SafeToSpendThresholds(),
  });

  /// This input with some figures changed; everything else is carried over,
  /// so a preview can't drop a figure the budget has. [clearReservedAmount]
  /// and [clearSavingsTarget] set those two back to "not set".
  SafeToSpendInput copyWith({
    DateTime? endDate,
    double? budgetAmount,
    double? periodSpent,
    double? todaySpent,
    double? committedSpentInPeriod,
    double? committedSpentToday,
    List<CommitmentOccurrence>? commitments,
    double? loanEffect,
    double? loansToday,
    List<CommitmentOccurrence>? loanCommitments,
    double? reservedAmount,
    bool clearReservedAmount = false,
    double? savingsTarget,
    bool clearSavingsTarget = false,
  }) => SafeToSpendInput(
    budgetId: budgetId,
    budgetName: budgetName,
    currency: currency,
    startDate: startDate,
    endDate: endDate ?? this.endDate,
    today: today,
    budgetAmount: budgetAmount ?? this.budgetAmount,
    periodSpent: periodSpent ?? this.periodSpent,
    todaySpent: todaySpent ?? this.todaySpent,
    committedSpentInPeriod:
        committedSpentInPeriod ?? this.committedSpentInPeriod,
    committedSpentToday: committedSpentToday ?? this.committedSpentToday,
    commitments: commitments ?? this.commitments,
    loanEffect: loanEffect ?? this.loanEffect,
    loansToday: loansToday ?? this.loansToday,
    loanCommitments: loanCommitments ?? this.loanCommitments,
    currencyExcluded: currencyExcluded,
    unlinked: unlinked,
    reservedAmount: clearReservedAmount
        ? null
        : reservedAmount ?? this.reservedAmount,
    savingsTarget: clearSavingsTarget
        ? null
        : savingsTarget ?? this.savingsTarget,
    thresholds: thresholds,
  );

  @override
  List<Object?> get props => [
    budgetId,
    budgetName,
    currency,
    startDate,
    endDate,
    today,
    budgetAmount,
    periodSpent,
    todaySpent,
    committedSpentInPeriod,
    committedSpentToday,
    commitments,
    loanEffect,
    loansToday,
    loanCommitments,
    currencyExcluded,
    unlinked,
    reservedAmount,
    savingsTarget,
    thresholds,
  ];
}
