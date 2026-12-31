import 'package:equatable/equatable.dart';

import '../../../expenses/domain/entities/expense_history_filter.dart';
import '../../domain/entities/report_period.dart';

/// Events for the ReportsBloc.
abstract class ReportsEvent extends Equatable {
  const ReportsEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the initial report for [period].
class ReportsLoad extends ReportsEvent {
  final ReportPeriod period;
  final ExpenseHistoryFilter filter;

  /// Opens on the active budget's own period, or in a new budget's first
  /// days on the budget that ended before it; with none (or when it can't
  /// be read) the report quietly uses [period] instead.
  final bool followBudget;

  /// Sets each budget reported from now on beside another in Day by day,
  /// which reads that budget's days too. Only the Reports page draws them.
  final bool compareBudgets;

  const ReportsLoad({
    this.period = ReportPeriod.thisMonth,
    this.filter = const ExpenseHistoryFilter(),
    this.followBudget = false,
    this.compareBudgets = false,
  });

  @override
  List<Object?> get props => [period, filter, followBudget, compareBudgets];
}

/// Refreshes the report, preserving the current period and filter.
class ReportsRefresh extends ReportsEvent {
  const ReportsRefresh();

  @override
  List<Object?> get props => [];
}

/// Changes the report period and reloads.
class ReportsPeriodChanged extends ReportsEvent {
  final ReportPeriod period;

  /// Custom date range start (only used when period is custom).
  final DateTime? customStart;

  /// Custom date range end (only used when period is custom).
  final DateTime? customEnd;

  const ReportsPeriodChanged(this.period, {this.customStart, this.customEnd});

  @override
  List<Object?> get props => [period, customStart, customEnd];
}

/// Reports a budget's own period, from its start to today (or its end, if
/// that came first), and keeps following it when the budget or its dates
/// change. [budgetId] null follows the active budget, whichever it is.
class ReportsBudgetPeriodSelected extends ReportsEvent {
  final String? budgetId;

  const ReportsBudgetPeriodSelected({this.budgetId});

  @override
  List<Object?> get props => [budgetId];
}

/// Applies a full filter set and reloads.
class ReportsFilterChanged extends ReportsEvent {
  final ExpenseHistoryFilter filter;

  const ReportsFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}
