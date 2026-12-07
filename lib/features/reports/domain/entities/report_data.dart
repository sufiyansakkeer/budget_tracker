import 'package:equatable/equatable.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/entities/expense_history_filter.dart';
import 'category_analytics.dart';
import 'category_comparison.dart';
import 'daily_spending_point.dart';
import 'monthly_spending_bucket.dart';
import 'report_overview.dart';
import 'report_period.dart';
import 'spending_trend.dart';
import 'time_analytics.dart';

/// Complete snapshot of computed report data for one [ReportRange].
///
/// Business logic never lives in the UI; this is produced by the
/// AnalyticsService and consumed by the reports screen.
class ReportData extends Equatable {
  final ReportRange range;

  /// The filtered expenses used to compute all analytics below.
  final List<ExpenseEntity> filteredExpenses;

  /// Categories used to resolve names/colors.
  final List<ExpenseCategory> categories;

  /// Active report filter (category, date range, amount, tags, receipt).
  final ExpenseHistoryFilter filter;

  final ReportOverview overview;

  /// Daily spending line chart data.
  final List<DailySpendingPoint> dailySpending;

  /// Weekly (month view) or monthly (year view) bar chart buckets.
  final List<SpendingBucket> spendingBuckets;

  /// Ordered (highest first) category analytics.
  final List<CategoryAnalytics> categoryAnalytics;

  /// Per-category change versus the stretch compared with: see
  /// [previousStart] and [previousEnd].
  final List<CategoryComparison> categoryComparison;

  /// The stretch compared with, when it is not the days just before
  /// [range]: for "This budget", the first days of the previous budget in
  /// the same currency. Null for every other report.
  final DateTime? comparisonStart;
  final DateTime? comparisonEnd;

  /// The previous budget's name ("October") when the stretch compared with
  /// is the whole of it; null when it is part of one, or the days before.
  final String? comparisonName;

  final TimeAnalytics timeAnalytics;
  final SpendingTrend trend;

  /// ISO code of the active budget's currency. Every amount in this report
  /// is in it, whatever the period. Null only when there is no active budget.
  final String? currency;

  /// Current month Budget snapshot used for budget cards. Null when the
  /// selected range does not cover the current month.
  final BudgetEntity? currentBudget;
  final double currentMonthSpent;
  final double currentMonthBudget;

  const ReportData({
    required this.range,
    required this.filteredExpenses,
    required this.categories,
    required this.filter,
    required this.overview,
    required this.dailySpending,
    required this.spendingBuckets,
    required this.categoryAnalytics,
    this.categoryComparison = const [],
    this.comparisonStart,
    this.comparisonEnd,
    this.comparisonName,
    required this.timeAnalytics,
    required this.trend,
    this.currency,
    this.currentBudget,
    this.currentMonthSpent = 0,
    this.currentMonthBudget = 0,
  });

  bool get isEmpty => filteredExpenses.isEmpty;

  /// First day of the stretch compared with: [comparisonStart], or as many
  /// days before [range] as it has.
  DateTime get previousStart =>
      comparisonStart ?? range.start.addDays(-range.dayCount);

  /// Last day of the stretch compared with: [comparisonEnd], or the day
  /// before [range] starts.
  DateTime get previousEnd => comparisonEnd ?? range.start.addDays(-1);

  /// Whether the stretch compared with is shorter than [range]: the
  /// previous budget ended before as many days as this report covers
  /// (1 – 28 Feb for 1 – 31 Mar). Wording that says "the same number of
  /// days" must name the stretch instead.
  bool get previousClamped =>
      calendarDaysBetween(previousStart, previousEnd) + 1 < range.dayCount;

  @override
  List<Object?> get props => [
    range,
    filteredExpenses,
    categories,
    filter,
    overview,
    dailySpending,
    spendingBuckets,
    categoryAnalytics,
    categoryComparison,
    comparisonStart,
    comparisonEnd,
    comparisonName,
    timeAnalytics,
    trend,
    currency,
    currentBudget,
    currentMonthSpent,
    currentMonthBudget,
  ];
}
