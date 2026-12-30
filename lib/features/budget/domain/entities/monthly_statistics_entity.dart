import 'package:equatable/equatable.dart';

/// Aggregated expense statistics for a budget's period.
class MonthlyStatisticsEntity extends Equatable {
  final double totalSpent;
  final int expenseCount;
  final double todaySpending;

  /// Money lent, borrowed and paid back in the period, signed. Never part
  /// of [totalSpent].
  final double loanEffect;

  const MonthlyStatisticsEntity({
    required this.totalSpent,
    required this.expenseCount,
    required this.todaySpending,
    this.loanEffect = 0,
  });

  static const empty = MonthlyStatisticsEntity(
    totalSpent: 0,
    expenseCount: 0,
    todaySpending: 0,
  );

  @override
  List<Object?> get props => [
    totalSpent,
    expenseCount,
    todaySpending,
    loanEffect,
  ];
}
