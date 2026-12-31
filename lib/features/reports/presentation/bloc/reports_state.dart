import 'package:equatable/equatable.dart';

import '../../../../core/domain/entities/budget_entity.dart';

import '../../../dashboard/domain/entities/smart_insight_entity.dart';
import '../../../expenses/domain/entities/expense_history_filter.dart';
import '../../domain/entities/report_budget_days.dart';
import '../../domain/entities/report_comparison.dart';
import '../../domain/entities/report_data.dart';
import '../../domain/entities/report_period.dart';

/// Status of the reports screen.
enum ReportsStatus { initial, loading, loaded, refreshing, error }

/// Immutable state for the ReportsBloc.
class ReportsState extends Equatable {
  final ReportsStatus status;
  final ReportPeriod period;

  /// Custom range start used when [period] is custom.
  final DateTime? customStart;

  /// Custom range end used when [period] is custom.
  final DateTime? customEnd;

  final ExpenseHistoryFilter filter;

  /// Computed report data (null until loaded).
  final ReportData? data;

  /// Generated smart insights (null until loaded).
  final List<SmartInsight>? insights;

  /// True when the report has loaded but contains no matching expenses.
  final bool isEmpty;

  final String? errorMessage;

  /// Whether the report is a budget's own period, shown as a custom range
  /// from its start to today (or its end, once it has ended).
  final bool followsBudget;

  /// The budget followed while [followsBudget]: null follows the active
  /// one; otherwise an ended budget's id (the one before it, or an earlier
  /// one picked from "Other dates").
  final String? followedBudgetId;

  /// The budget [data] is about, null when it is a calendar stretch. It
  /// changes with [data], never before it; what was asked for meanwhile is
  /// [followsBudget], [followedBudgetId] and [period].
  final BudgetEntity? budget;

  /// The budget that ended before the active one, in its currency: the
  /// left of the two budget periods. Null for a first budget.
  final BudgetEntity? previousBudget;

  /// The budgets that ended before [previousBudget], most recent first:
  /// "Earlier budgets", one at a time.
  final List<BudgetEntity> earlierBudgets;

  /// The other budgets running today, for "Switch to Personal".
  final List<BudgetEntity> otherBudgets;

  /// The active budget's days while the report follows another budget,
  /// for the hand-over to the running one; null otherwise.
  final ReportBudgetDays? activeDays;

  /// The active budget, which every report is limited to; null when there
  /// is none or it couldn't be read.
  final BudgetEntity? activeBudget;

  /// The report budget's days from the Safe to Spend engine (each day's
  /// target, what was spent, the forecast, its result), read alongside the
  /// report: the followed budget's, else the active one's. Null when it
  /// hasn't started or they couldn't be read: those sections then step
  /// aside.
  final ReportBudgetDays? budgetDays;

  /// The other budget drawn behind this one in Day by day; null when none
  /// can be set beside it.
  final ReportComparison? comparison;

  const ReportsState({
    this.status = ReportsStatus.initial,
    this.period = ReportPeriod.thisMonth,
    this.customStart,
    this.customEnd,
    this.filter = const ExpenseHistoryFilter(),
    this.data,
    this.insights,
    this.isEmpty = false,
    this.errorMessage,
    this.followsBudget = false,
    this.followedBudgetId,
    this.budget,
    this.previousBudget,
    this.earlierBudgets = const [],
    this.otherBudgets = const [],
    this.activeDays,
    this.activeBudget,
    this.budgetDays,
    this.comparison,
  });

  ReportsState copyWith({
    ReportsStatus? status,
    ReportPeriod? period,
    DateTime? customStart,
    DateTime? customEnd,
    ExpenseHistoryFilter? filter,
    ReportData? data,
    List<SmartInsight>? insights,
    bool? isEmpty,
    String? errorMessage,
    bool clearError = false,
    bool? followsBudget,
    String? followedBudgetId,
    bool clearFollowed = false,
    BudgetEntity? budget,
    bool clearBudget = false,
    BudgetEntity? previousBudget,
    bool clearPreviousBudget = false,
    List<BudgetEntity>? earlierBudgets,
    List<BudgetEntity>? otherBudgets,
    ReportBudgetDays? activeDays,
    bool clearActiveDays = false,
    BudgetEntity? activeBudget,
    bool clearActiveBudget = false,
    ReportBudgetDays? budgetDays,
    bool clearBudgetDays = false,
    ReportComparison? comparison,
    bool clearComparison = false,

    /// Drops the report and its insights: they describe another budget.
    bool clearData = false,
  }) {
    return ReportsState(
      status: status ?? this.status,
      period: period ?? this.period,
      customStart: customStart ?? this.customStart,
      customEnd: customEnd ?? this.customEnd,
      filter: filter ?? this.filter,
      data: clearData ? null : (data ?? this.data),
      insights: clearData ? null : (insights ?? this.insights),
      isEmpty: isEmpty ?? this.isEmpty,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      followsBudget: followsBudget ?? this.followsBudget,
      followedBudgetId: clearFollowed
          ? null
          : (followedBudgetId ?? this.followedBudgetId),
      budget: clearBudget ? null : (budget ?? this.budget),
      previousBudget: clearPreviousBudget
          ? null
          : (previousBudget ?? this.previousBudget),
      earlierBudgets: earlierBudgets ?? this.earlierBudgets,
      otherBudgets: otherBudgets ?? this.otherBudgets,
      activeDays: clearData || clearActiveDays
          ? null
          : (activeDays ?? this.activeDays),
      activeBudget: clearActiveBudget
          ? null
          : (activeBudget ?? this.activeBudget),
      budgetDays: clearData || clearBudgetDays
          ? null
          : (budgetDays ?? this.budgetDays),
      comparison: clearData || clearComparison
          ? null
          : (comparison ?? this.comparison),
    );
  }

  @override
  List<Object?> get props => [
    status,
    period,
    customStart,
    customEnd,
    filter,
    data,
    insights,
    isEmpty,
    errorMessage,
    followsBudget,
    followedBudgetId,
    budget,
    previousBudget,
    earlierBudgets,
    otherBudgets,
    activeDays,
    activeBudget,
    budgetDays,
    comparison,
  ];
}

/// What the Reports page is about: an ended budget (its outcome first), a
/// running one (the money so far), or other dates (a calendar stretch).
enum ReportPageKind { ended, running, dates }

extension ReportsPageKind on ReportsState {
  /// The page's kind, from the budget reported and the engine's result.
  ReportPageKind get pageKind {
    final days = budgetDays;
    final e = days?.safeToSpend;
    if (budget == null || days == null || e == null) {
      return ReportPageKind.dates;
    }
    if (days.ended) return ReportPageKind.ended;
    if (e.isRunning) return ReportPageKind.running;
    return ReportPageKind.dates;
  }
}
