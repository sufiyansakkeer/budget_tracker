import 'package:equatable/equatable.dart';

import '../../../../core/domain/entities/budget_entity.dart';
import 'report_budget_days.dart';

/// The budget a report's own is set beside in Day by day: its line stays
/// behind in grey, day 1 on day 1. Which one is
/// `ReportBudgets.comparison`'s choice.
class ReportComparison extends Equatable {
  final BudgetEntity budget;

  /// Its days, from the same engine as the report's own; null while they
  /// are read (the report doesn't wait for them).
  final ReportBudgetDays? days;

  const ReportComparison({required this.budget, this.days});

  @override
  List<Object?> get props => [budget, days];
}
