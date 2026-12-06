import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../budget/presentation/widgets/active_budget_selector.dart';
import '../../../dashboard/domain/entities/smart_insight_entity.dart';
import '../../../dashboard/presentation/widgets/home_insights.dart';
import '../../../expenses/domain/entities/expense_history_filter.dart';
import '../../../expenses/presentation/history/widgets/active_filter_chips.dart';
import '../../../expenses/presentation/history/widgets/filter_bottom_sheet.dart';
import '../../../expenses/presentation/quick_add/quick_add_sheet.dart';
import '../../domain/entities/report_data.dart';
import '../../domain/entities/report_period.dart';
import '../bloc/reports_bloc.dart';
import '../bloc/reports_event.dart';
import '../bloc/reports_state.dart';
import '../widgets/bar_chart_card.dart';
import '../widgets/category_comparison_card.dart';
import '../../../expenses/presentation/history/widgets/activity_header.dart';
import '../widgets/category_ranking.dart';
import '../widgets/category_treemap.dart';
import '../widgets/daily_columns_chart.dart';
import '../widgets/day_by_day_chart.dart';
import '../widgets/empty_reports_state.dart';
import '../widgets/period_selector.dart';
import '../widgets/planned_vs_actual.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../widgets/report_export.dart';
import '../widgets/report_copy.dart';
import '../widgets/report_headline.dart';
import '../widgets/report_section.dart';
import '../widgets/reports_error_widget.dart';
import '../widgets/weekday_rhythm.dart';

/// Reports tab (spec §3.4). The spec's sections first: the headline with
/// what changed, "Day by day" in the platform grammar with its table of
/// mini platforms, the forecast, "Where it went"; then the app's other
/// sections, restyled (decision D5): the shares, categories against the
/// stretch before, planned vs actual, spending by week or month, the
/// weekly rhythm and the few insights that add something.
///
/// Dates are chosen in one place, the period chips and range above the
/// report; the filter sheet narrows by category, amount, tags and receipts
/// only. Export (CSV or PDF) is the app bar's icon. A failed refresh keeps
/// the last report on screen with a retry.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  /// Title of the range picker when "This Budget" is chosen: a new range
  /// becomes Custom, and Planned vs actual goes with it (UX-085).
  static const String leavesBudgetHelp = 'Custom period (leaves This Budget)';

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _exporting = false;

  /// Shows the slim progress bar. Pull-to-refresh already has its own
  /// spinner, so a refresh does not count.
  static bool _isBusy(ReportsState state) =>
      state.status == ReportsStatus.loading;

  @override
  void initState() {
    super.initState();
    // Opens on "This budget" when one is active, else "This month".
    context.read<ReportsBloc>().add(const ReportsLoad(followBudget: true));
  }

  Future<void> _openFilterSheet() async {
    final bloc = context.read<ReportsBloc>();
    final result = await showFilterBottomSheet(
      context,
      current: bloc.state.filter,
      categories: bloc.state.data?.categories ?? const [],
      showDates: false,
    );
    if (result == null || !mounted) return;
    // Dates come from the period alone, so the range shown is the range
    // used (review: the sheet's dates overrode the period silently).
    bloc.add(
      ReportsFilterChanged(result.copyWithDateFrom(null).copyWithDateTo(null)),
    );
  }

  Future<void> _pickCustomRange() async {
    final bloc = context.read<ReportsBloc>();
    final now = DateTime.now();
    final current = bloc.state.data?.range;
    final followsBudget = bloc.state.followsBudget;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: current == null
          ? null
          : DateTimeRange(
              start: current.start,
              end: current.end.isAfter(now) ? now : current.end,
            ),
      helpText: followsBudget
          ? ReportsScreen.leavesBudgetHelp
          : 'Report period',
      saveText: 'Apply',
    );
    if (picked == null || !mounted) return;
    // The budget's own dates applied again: stay on "This Budget" rather
    // than switch to Custom and lose Planned vs actual.
    if (followsBudget &&
        current != null &&
        calendarDaysBetween(current.start, picked.start) == 0 &&
        calendarDaysBetween(current.end, picked.end) == 0) {
      return;
    }
    bloc.add(
      ReportsPeriodChanged(
        ReportPeriod.custom,
        customStart: picked.start,
        customEnd: picked.end,
      ),
    );
  }

  void _onPeriodSelected(ReportPeriod period) {
    if (period == ReportPeriod.custom) {
      _pickCustomRange();
    } else {
      context.read<ReportsBloc>().add(ReportsPeriodChanged(period));
    }
  }

  Future<void> _export({required bool csv, Rect? shareOrigin}) async {
    final state = context.read<ReportsBloc>().state;
    final data = state.data;
    if (data == null || _exporting) return;
    setState(() => _exporting = true);
    await ReportExport.run(
      context,
      data,
      csv: csv,
      shareOrigin: shareOrigin,
      budgetName: (state.budget ?? state.activeBudget)?.name,
    );
    if (mounted) setState(() => _exporting = false);
  }

  Future<void> _refresh() async {
    final bloc = context.read<ReportsBloc>();
    final done = bloc.stream
        .firstWhere(
          (s) =>
              s.status == ReportsStatus.loaded ||
              s.status == ReportsStatus.error,
        )
        .timeout(const Duration(seconds: 8), onTimeout: () => bloc.state);
    bloc.add(const ReportsRefresh());
    await done;
  }

  void _retry() => context.read<ReportsBloc>().add(const ReportsRefresh());

  @override
  Widget build(BuildContext context) {
    // Reports is its own dock tab (decision D3); it shares Activity's
    // header layout so the title and icons sit in the same places.
    final theme = Theme.of(context);
    final header = ActivityHeader(
      title: 'Reports',
      start: 20,
      // App bar h1: 22/700 (spec §1.3), as Activity's.
      titleStyle: theme.textTheme.titleLarge?.copyWith(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.33,
        color: theme.colorScheme.onSurface,
      ),
      actions: [
        // "Export CSV or PDF" (spec §3.4, §6): only with something to
        // export (UX-089).
        BlocBuilder<ReportsBloc, ReportsState>(
          buildWhen: (a, b) =>
              (a.data?.isEmpty ?? true) != (b.data?.isEmpty ?? true),
          builder: (context, state) {
            if (state.data?.isEmpty ?? true) return const SizedBox.shrink();
            return Builder(
              builder: (origin) => PopupMenuButton<bool>(
                key: const Key('reportsExport'),
                tooltip: ReportCopy.export,
                position: PopupMenuPosition.under,
                enabled: !_exporting,
                icon: const Icon(Icons.ios_share_rounded),
                onSelected: (csv) => _export(
                  csv: csv,
                  shareOrigin: FileDeliveryService.originOf(origin),
                ),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: true,
                    child: ListTile(
                      leading: Icon(Icons.table_chart_outlined),
                      title: Text(ReportCopy.exportCsv),
                    ),
                  ),
                  PopupMenuItem(
                    value: false,
                    child: ListTile(
                      leading: Icon(Icons.picture_as_pdf_outlined),
                      title: Text(ReportCopy.exportPdf),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        BlocBuilder<ReportsBloc, ReportsState>(
          buildWhen: (a, b) => a.filter != b.filter,
          builder: (context, state) => IconButton(
            key: const Key('reportsFilter'),
            tooltip: state.filter.isActive
                ? 'Filters on · tap to change'
                : 'Filter report',
            onPressed: _openFilterSheet,
            // Primary, not M3's default error red: a filter is a choice,
            // not a problem (UX-053).
            icon: Badge(
              isLabelVisible: state.filter.isActive,
              smallSize: 8,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: const Icon(Icons.filter_list_rounded),
            ),
          ),
        ),
        // The budget is switched where Stream switches it: the menu.
        PopupMenuButton<int>(
          key: const Key('insightsMenu'),
          tooltip: 'More options',
          position: PopupMenuPosition.under,
          onSelected: (_) => ActiveBudgetSelector.open(context),
          itemBuilder: (menuContext) {
            final name = context.read<ReportsBloc>().state.activeBudget?.name;
            return [
              PopupMenuItem(
                key: const Key('insightsSwitchBudget'),
                value: 0,
                child: ListTile(
                  leading: const Icon(Icons.swap_horiz_rounded),
                  title: const Text('Switch budget'),
                  subtitle: name == null ? null : Text('Showing $name'),
                ),
              ),
            ];
          },
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<ReportsBloc, ReportsState>(
          // Rebuilding on every status flip reconstructed the charts; they
          // only depend on the report itself, and on whether it is busy or
          // failed. A refresh (loaded → refreshing → loaded) changes neither,
          // so it rebuilds once, for its data (UX-065).
          buildWhen: (prev, curr) =>
              !identical(prev.data, curr.data) ||
              !identical(prev.insights, curr.insights) ||
              !identical(prev.budgetDays, curr.budgetDays) ||
              prev.period != curr.period ||
              prev.followsBudget != curr.followsBudget ||
              prev.budget != curr.budget ||
              prev.filter != curr.filter ||
              _isBusy(prev) != _isBusy(curr) ||
              (prev.status == ReportsStatus.error) !=
                  (curr.status == ReportsStatus.error),
          builder: (context, state) {
            final data = state.data;
            final Widget child;
            if (data == null &&
                state.status == ReportsStatus.error &&
                state.errorMessage == ReportsBloc.noBudgetMessage) {
              // Not a failure to retry: there is nothing to report on until a
              // budget is active (UX-086).
              child = EmptyState(
                key: const ValueKey('noBudget'),
                icon: Icons.account_balance_wallet_outlined,
                title: 'No active budget',
                message:
                    'Reports cover the active budget. Choose or create one to '
                    'see where its money went.',
                actionLabel: 'Choose a budget',
                onAction: () => ActiveBudgetSelector.open(context),
                secondaryActionLabel: 'Show this month',
                onSecondaryAction: () => context.read<ReportsBloc>().add(
                  const ReportsPeriodChanged(ReportPeriod.thisMonth),
                ),
              );
            } else if (data == null && state.status == ReportsStatus.error) {
              // The bloc's budget messages are written for people; any other
              // failure text is not.
              final message = state.errorMessage;
              final isBudgetMessage =
                  message == ReportsBloc.noBudgetMessage ||
                  message == ReportsBloc.budgetUnreadableMessage;
              child = ReportsErrorWidget(
                key: const ValueKey('error'),
                message: isBudgetMessage
                    ? message!
                    : 'Your expenses are still on this device. Try again in '
                          'a moment.',
                onRetry: _retry,
              );
            } else if (data == null) {
              child = const _ReportsSkeleton(key: ValueKey('loading'));
            } else {
              // Period and filter changes keep the previous report on screen
              // with a slim progress bar instead of dropping to a spinner.
              child = _ReportContent(
                key: const ValueKey('content'),
                header: header,
                state: state,
                data: data,
                busy: _isBusy(state),
                failed: state.status == ReportsStatus.error,
                onPeriodSelected: _onPeriodSelected,
                // No budget, no "This Budget" (UX-086).
                onBudget: state.followsBudget || state.activeBudget != null
                    ? () => context.read<ReportsBloc>().add(
                        const ReportsBudgetPeriodSelected(),
                      )
                    : null,
                onEditRange: _pickCustomRange,
                onRefresh: _refresh,
                onRetry: _retry,
              );
            }
            return AppStateSwitcher(
              child: child is _ReportContent
                  ? child
                  // Loading, error and no-budget states keep the header, so
                  // the switch back to Stream is always there.
                  : Column(
                      key: child.key,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        Expanded(child: child),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

/// Which report insights to show: only those that say something the
/// screen does not already show as a figure or chart.
abstract final class ReportInsightFilter {
  /// Said by the total and its comparison, the ranking, the weekday chart,
  /// planned versus actual, or Home.
  static const Set<String> _shownElsewhere = {
    'no_data',
    'overview',
    'spending_decreased',
    'spending_increased',
    'top_category',
    'highest_spending_day',
    'projected_savings',
    'budget_exceeded',
  };

  /// The weekend insight needs [wholeWeeks]: otherwise some weekdays
  /// occur more often than others and the share is skewed.
  static List<SmartInsight> visible(
    List<SmartInsight> insights, {
    required bool rhythmShown,
    required bool wholeWeeks,
  }) => [
    for (final i in insights)
      if (!_shownElsewhere.contains(i.id) &&
          !((rhythmShown || !wholeWeeks) && i.id == 'weekend_spending'))
        i,
  ];
}

class _ReportContent extends StatelessWidget {
  /// The shared Activity header; it scrolls with the report, as on Stream.
  final Widget header;
  final ReportsState state;
  final ReportData data;
  final bool busy;
  final bool failed;
  final ValueChanged<ReportPeriod> onPeriodSelected;
  final VoidCallback? onBudget;
  final VoidCallback onEditRange;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;

  const _ReportContent({
    super.key,
    required this.header,
    required this.state,
    required this.data,
    required this.busy,
    required this.failed,
    required this.onPeriodSelected,
    required this.onBudget,
    required this.onEditRange,
    required this.onRefresh,
    required this.onRetry,
  });

  /// The page's side padding (spec §1.4).
  static const double _side = 20;

  /// Space above each section (`c-sec` padding-top 28).
  static const double _gap = 28;

  @override
  Widget build(BuildContext context) {
    final currency = data.currency ?? data.currentBudget?.currency ?? '';
    final range = data.range;
    final isWeek =
        !state.followsBudget &&
        (state.period == ReportPeriod.thisWeek ||
            state.period == ReportPeriod.lastWeek);
    final budget = state.budget;
    final filtered = state.filter.isActive;
    final showPlan = state.followsBudget && budget != null && !filtered;
    // The plan covers every expense, so a filtered total can't be set
    // against it; say so rather than drop the section silently (UX-053).
    final planFiltered = state.followsBudget && budget != null && filtered;
    final showDaily = range.dayCount <= 62;
    final showBuckets =
        !isWeek && range.dayCount > 14 && data.spendingBuckets.length > 1;
    final showRhythm =
        range.dayCount >= 7 && WeekdayRhythm.hasRhythm(data.timeAnalytics);
    // Until the week can start on another day, a weekend share is only
    // fair over whole weeks (UX-050).
    final wholeWeeks = range.dayCount % 7 == 0;
    final insights = ReportInsightFilter.visible(
      state.insights ?? const [],
      rhythmShown: showRhythm,
      wholeWeeks: wholeWeeks,
    );
    var index = 0;
    // Every report is limited to the active budget's expenses: the
    // headline names it, and a period wholly outside it says why it is
    // empty.
    final active = state.activeBudget;
    final scoped = !state.followsBudget && active != null;
    final startsAfter = scoped && range.end.isBefore(active.startDate.dateOnly);
    final endedBefore = scoped && range.start.isAfter(active.endDate.dateOnly);
    final scopeName = (budget ?? active)?.name;

    // The engine's days in this range. Their targets and the forecast
    // cover every expense, so a filter sets them aside, as it does the
    // plan.
    final budgetDays = filtered ? null : state.budgetDays;
    final List<DayTarget> days = budgetDays == null
        ? const []
        : [
            for (final d in budgetDays.days)
              if (!d.date.isBefore(range.start.dateOnly) &&
                  !d.date.isAfter(range.end.dateOnly))
                d,
          ];
    // The forecast and its average are the running budget's: shown when
    // the report is that budget up to today.
    final forecast = budgetDays?.forecast;
    final margin = forecast?.projectedMargin;
    final average = forecast?.averageDaily;
    final showForecast =
        state.followsBudget &&
        budgetDays != null &&
        forecast != null &&
        forecast.isReliable &&
        margin != null &&
        average != null &&
        calendarDaysBetween(range.end, budgetDays.today) == 0;
    final change = ReportChangeFigures.of(data);

    Widget section(Widget child) => Padding(
      padding: const EdgeInsets.only(top: _gap),
      child: FadeSlideIn(index: index++, child: child),
    );

    final report = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          index: index++,
          child: ReportHeadline(
            data: data,
            currency: currency,
            // The same "now" the report's range was taken from.
            today: context.read<ReportsBloc>().clock(),
            budgetName: scopeName,
            average: showForecast
                ? (amount: average, finishedDays: forecast.completedDays)
                : null,
          ),
        ),
        if (days.isNotEmpty)
          section(
            ReportSection(
              title: ReportCopy.dayByDay,
              subtitle: ReportCopy.dayByDayIntro,
              child: DayByDay(
                days: days,
                today: budgetDays!.today,
                currency: currency,
                // The days are the active budget's (ReportsBloc).
                budgetId: state.activeBudget?.id,
              ),
            ),
          )
        else if (showDaily)
          // No engine days for this range (outside the running budget, or
          // filtered): the report's own day columns.
          section(
            ReportSection(
              title: ReportCopy.dayByDay,
              child: DailyColumnsChart(
                points: data.dailySpending,
                average: data.overview.averageDailySpending,
                currency: currency,
              ),
            ),
          ),
        if (showForecast)
          section(
            ReportForecast(
              margin: margin,
              average: average,
              endDate: budgetDays.endDate,
              currency: currency,
            ),
          ),
        section(
          ReportSection(
            title: ReportCopy.whereItWent,
            subtitle: ReportCopy.whereSub(change?.previous),
            child: CategoryRanking(
              analytics: data.categoryAnalytics,
              categories: data.categories,
              expenses: data.filteredExpenses,
              currency: currency,
              changes: change?.byCategory,
              previous: change?.previous,
              onOpenExpense: (expense) =>
                  context.pushUnique('/app/expenses/${expense.id}'),
            ),
          ),
        ),
        // ── Kept below the spec's sections, restyled (decision D5) ──
        if (data.categoryAnalytics.length > 1)
          section(
            ReportSection(
              title: ReportCopy.shares,
              child: CategoryTreemap(analytics: data.categoryAnalytics),
            ),
          ),
        if (CategoryComparisonCard.hasComparison(data.categoryComparison))
          section(
            CategoryComparisonCard(
              comparison: data.categoryComparison,
              categories: data.categories,
              range: range,
              currency: currency,
              previousStart: data.previousStart,
              previousEnd: data.previousEnd,
              previousBudget: data.comparisonStart != null,
            ),
          ),
        if (showPlan)
          section(
            PlannedVsActual(
              budget: budget,
              spent: data.overview.totalSpending,
              // The same "now" the report's range was taken from.
              now: context.read<ReportsBloc>().clock(),
            ),
          ),
        if (planFiltered)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(
              'Planned vs actual is hidden while a filter is on: the plan '
              'covers every expense.',
              style: ReportSection.subtitleStyle(context),
            ),
          ),
        if (showBuckets)
          section(
            BarChartCard(
              buckets: data.spendingBuckets,
              currency: currency,
              range: range,
            ),
          ),
        if (showRhythm)
          section(
            ReportSection(
              title: 'Weekly rhythm',
              subtitle: 'Spending by day of the week',
              child: WeekdayRhythm(
                analytics: data.timeAnalytics,
                currency: currency,
                wholeWeeks: wholeWeeks,
              ),
            ),
          ),
        if (insights.isNotEmpty)
          section(
            ReportSection(
              title: 'Worth knowing',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final insight in insights) InsightRow(insight: insight),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.contentMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          _side,
                          AppSpacing.xs,
                          _side,
                          0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PeriodSelector(
                              selected: state.period,
                              followsBudget: state.followsBudget,
                              onSelected: onPeriodSelected,
                              onBudget: onBudget,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            ReportRangeLabel(range: range, onEdit: onEditRange),
                            // The totals below describe only what the filter
                            // keeps, so it is shown, not just a dot (UX-053).
                            if (filtered)
                              ActiveFilterChips(
                                filter: state.filter,
                                categories: data.categories,
                                onChanged: (filter) => context
                                    .read<ReportsBloc>()
                                    .add(ReportsFilterChanged(filter)),
                              ),
                            if (failed) ...[
                              const SizedBox(height: AppSpacing.sm),
                              AppNotice(
                                key: const ValueKey('reportStale'),
                                tone: AppTone.caution,
                                icon: Icons.cloud_off_rounded,
                                // Said for what failed: the budget, or the
                                // report (UX-086).
                                title:
                                    state.errorMessage ==
                                        ReportsBloc.budgetUnreadableMessage
                                    ? "Couldn't load your budget"
                                    : "Couldn't update the report",
                                message: 'This is the last report that loaded.',
                                action: TextButton(
                                  onPressed: onRetry,
                                  child: const Text('Retry'),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),

                            // Sections stay mounted across period and filter
                            // changes so amounts and bars animate to their
                            // new values; only "nothing here" and a
                            // populated report cross-fade.
                            AnimatedSwitcher(
                              duration: AppMotion.respectReducedMotion(
                                context,
                                AppMotion.standard,
                              ),
                              switchInCurve: AppMotion.enter,
                              switchOutCurve: AppMotion.exit,
                              layoutBuilder: (current, previous) => Stack(
                                alignment: Alignment.topCenter,
                                children: [...previous, ?current],
                              ),
                              child: KeyedSubtree(
                                key: ValueKey(
                                  data.isEmpty ? 'empty' : 'report',
                                ),
                                child: data.isEmpty
                                    ? ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 420,
                                        ),
                                        child: EmptyReportsState(
                                          filtered: filtered,
                                          budgetStartsOn: startsAfter
                                              ? active.startDate
                                              : null,
                                          budgetEndedOn: endedBefore
                                              ? active.endDate
                                              : null,
                                          onSwitchBudget: () =>
                                              ActiveBudgetSelector.open(
                                                context,
                                              ),
                                          onAddExpense: () =>
                                              QuickAddSheet.show(context),
                                          onClearFilters: () =>
                                              context.read<ReportsBloc>().add(
                                                const ReportsFilterChanged(
                                                  ExpenseHistoryFilter(),
                                                ),
                                              ),
                                        ),
                                      )
                                    : report,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Built only while busy: an always-mounted indeterminate bar keeps
        // its ticker running for the life of the screen.
        if (busy)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: AppSizes.progressThin),
          ),
      ],
    );
  }
}

class _ReportsSkeleton extends StatelessWidget {
  const _ReportsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Shimmer(
      semanticsLabel: 'Loading reports',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSpacing.pagePadding,
        children: [
          const SkeletonBox(height: 56, radius: AppSpacing.radiusMd),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBox(height: 32, radius: AppSpacing.radiusSm),
          const SizedBox(height: AppSpacing.lg),
          SkeletonText(style: theme.textTheme.labelMedium, width: 60),
          const SizedBox(height: AppSpacing.xs),
          const SkeletonBox(width: 180, height: 36),
          const SizedBox(height: AppSpacing.xl),
          SkeletonText(style: theme.textTheme.titleMedium, width: 140),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < 4; i++)
            const SkeletonListTile(leadingSize: AppSizes.avatarSm),
        ],
      ),
    );
  }
}
