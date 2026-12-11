import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../budget/presentation/widgets/active_budget_selector.dart';
import '../../../dashboard/presentation/line/home_not_started.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../expenses/presentation/history/widgets/activity_header.dart';
import '../../../expenses/presentation/quick_add/quick_add_sheet.dart';
import '../../domain/entities/report_budget_days.dart';
import '../../domain/entities/report_data.dart';
import '../../domain/entities/report_period.dart';
import '../bloc/reports_bloc.dart';
import '../bloc/reports_event.dart';
import '../bloc/reports_state.dart';
import '../widgets/category_ranking.dart';
import '../widgets/daily_columns_chart.dart';
import '../widgets/day_by_day_chart.dart';
import '../widgets/day_figures.dart';
import '../widgets/empty_reports_state.dart';
import '../widgets/report_copy.dart';
import '../widgets/report_cycle.dart';
import '../widgets/report_export.dart';
import '../widgets/report_headline.dart';
import '../widgets/report_pdf.dart';
import '../widgets/report_section.dart';
import '../widgets/report_sheets.dart';
import '../widgets/reports_error_widget.dart';

/// Reports tab (spec §3.4). Reports follow the budgets: under the title
/// the budget by name ("December budget · Switch to Personal"), then its
/// periods side by side, the one that ended and the running one, and
/// "Other dates" for any other stretch (This week, Last 30 days, earlier
/// budgets, custom dates).
///
/// - An ended budget leads with its outcome ("November closed ₹1,240
///   under", its track, the facts), then the days it went over, Where it
///   went, and a hand-over to the running budget. In a new budget's first
///   days Reports opens on it.
/// - A running budget: the money so far on its track with the forecast,
///   Day by day (the latest 7 days; a row opens the day), Where it went.
/// - Other dates: the headline, Day by day, Where it went.
///
/// Export (CSV or PDF) is the app bar's one icon. A failed refresh keeps
/// the last report on screen with "Try again".
class ReportsScreen extends StatefulWidget {
  /// Opens on this budget's period instead (an archived budget's page links
  /// here); null follows the budgets as usual.
  final String? budgetId;

  const ReportsScreen({super.key, this.budgetId});

  /// Title of the range picker for custom dates.
  static const String customHelp = 'Custom dates';

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  /// The kind being exported ("PDF"), said in the status line; null when
  /// nothing is.
  String? _exporting;

  /// Shows the slim progress bar. Pull-to-refresh already has its own
  /// spinner, so a refresh does not count.
  static bool _isBusy(ReportsState state) =>
      state.status == ReportsStatus.loading;

  @override
  void initState() {
    super.initState();
    // Opens on the active budget, or in a new budget's first days on the
    // one that ended; with no budget, on this month.
    context.read<ReportsBloc>().add(const ReportsLoad(followBudget: true));
    _openOn(widget.budgetId);
  }

  @override
  void didUpdateWidget(ReportsScreen old) {
    super.didUpdateWidget(old);
    if (widget.budgetId != old.budgetId) _openOn(widget.budgetId);
  }

  /// Shows budget [id]'s period, then drops it from the link, so the next
  /// "See … in Reports" for the same budget opens it again.
  void _openOn(String? id) {
    if (id == null) return;
    context.read<ReportsBloc>().add(ReportsBudgetPeriodSelected(budgetId: id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go('/app/reports');
    });
  }

  Future<void> _pickCustomRange() async {
    final bloc = context.read<ReportsBloc>();
    final now = bloc.clock();
    final today = DateTime(now.year, now.month, now.day);
    final current = bloc.state.data?.range;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: current == null
          ? null
          : DateTimeRange(
              start: current.start.isAfter(today) ? today : current.start,
              end: current.end.isAfter(today) ? today : current.end,
            ),
      helpText: ReportsScreen.customHelp,
      saveText: 'Apply',
    );
    if (picked == null || !mounted) return;
    bloc.add(
      ReportsPeriodChanged(
        ReportPeriod.custom,
        customStart: picked.start,
        customEnd: picked.end,
      ),
    );
  }

  /// "Other dates": a calendar stretch, an earlier budget, or custom
  /// dates.
  Future<void> _openOtherDates() async {
    final bloc = context.read<ReportsBloc>();
    final state = bloc.state;
    final currency = state.activeBudget?.currency ?? state.data?.currency;
    OtherDatesStretchFigures figures(ReportPeriod period) {
      final range = bloc.rangeOf(period);
      return (
        dates: ReportCopy.span(range.start, range.end),
        spent: bloc
            .spentIn(period)
            .then(
              (v) => v == null ? null : AppMoney.format(v, currency: currency),
            ),
      );
    }

    final choice = await OtherDatesSheet.show(
      context,
      week: figures(ReportPeriod.thisWeek),
      last30: figures(ReportPeriod.last30Days),
      earlier: state.earlierBudgets,
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case OtherDatesStretch(:final week):
        bloc.add(
          ReportsPeriodChanged(
            week ? ReportPeriod.thisWeek : ReportPeriod.last30Days,
          ),
        );
      case OtherDatesBudget(:final budget):
        bloc.add(ReportsBudgetPeriodSelected(budgetId: budget.id));
      case OtherDatesCustom():
        await _pickCustomRange();
    }
  }

  Future<void> _export({required bool csv, Rect? shareOrigin}) async {
    final state = context.read<ReportsBloc>().state;
    final data = state.data;
    if (data == null || _exporting != null) return;
    setState(() => _exporting = csv ? 'CSV' : 'PDF');
    await ReportExport.run(
      context,
      data,
      csv: csv,
      shareOrigin: shareOrigin,
      budgetName: ReportPdf.budgetName(state),
      pageAverage: ReportPdf.pageAverage(state),
      pdf: ReportPdf.builder(state, data),
    );
    if (mounted) setState(() => _exporting = null);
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
        // "Export CSV or PDF" (spec §3.4, §6), the one icon: only with
        // something to export (UX-089).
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
                enabled: _exporting == null,
                popUpAnimationStyle: AppMotion.menuStyle(origin),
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
      ],
      below: [
        // The export's status line (R-11): said while the file is made.
        if (_exporting != null)
          _ExportStatus(
            key: const ValueKey('reportsExportStatus'),
            kind: _exporting!,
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
              !identical(prev.activeDays, curr.activeDays) ||
              prev.period != curr.period ||
              prev.followsBudget != curr.followsBudget ||
              prev.budget != curr.budget ||
              prev.previousBudget != curr.previousBudget ||
              prev.otherBudgets != curr.otherBudgets ||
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
                    'Reports follow your budgets. Choose or create one to '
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
              // Period changes keep the previous report on screen with a
              // slim progress bar instead of dropping to a spinner.
              child = _ReportContent(
                key: const ValueKey('content'),
                header: header,
                state: state,
                data: data,
                busy: _isBusy(state),
                failed: state.status == ReportsStatus.error,
                onOtherDates: _openOtherDates,
                onRefresh: _refresh,
                onRetry: _retry,
              );
            }
            return AppStateSwitcher(
              child: child is _ReportContent
                  ? child
                  // Loading, error and no-budget states keep the header.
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

/// "Making the PDF…" under the title while an export is made (R-11): a
/// small ring and the words, said once.
class _ExportStatus extends StatelessWidget {
  final String kind;

  const _ExportStatus({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: muted),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                ReportCopy.making(kind),
                style: LineType.meta.copyWith(color: muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportContent extends StatelessWidget {
  /// The shared Activity header; it scrolls with the report.
  final Widget header;
  final ReportsState state;
  final ReportData data;
  final bool busy;
  final bool failed;
  final VoidCallback onOtherDates;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;

  const _ReportContent({
    super.key,
    required this.header,
    required this.state,
    required this.data,
    required this.busy,
    required this.failed,
    required this.onOtherDates,
    required this.onRefresh,
    required this.onRetry,
  });

  /// The page's side padding (spec §1.4).
  static const double _side = 20;

  /// Space above each section (`c-sec` padding-top 28).
  static const double _gap = 28;

  static Widget _section(Widget child) => Padding(
    padding: const EdgeInsets.fromLTRB(_side, _gap, _side, 0),
    child: child,
  );

  /// "Other dates: This week" while a calendar stretch shows.
  String? _showing() {
    if (state.followsBudget) return null;
    final range = data.range;
    return switch (state.period) {
      ReportPeriod.thisWeek => ReportCopy.thisWeek,
      ReportPeriod.last30Days => ReportCopy.last30Days,
      ReportPeriod.thisMonth => 'This month',
      _ => ReportCopy.span(range.start, range.end),
    };
  }

  /// Makes [budget] the active budget for the whole app, then says so,
  /// with Undo, which makes [was] active again.
  static Future<void> _makeActive(
    BuildContext context,
    BudgetEntity budget, {
    required BudgetEntity was,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    await ActiveBudgetSelector.select(budget.id);
    final message = ReportCopy.nowActive(budget.name);
    AppSnack.presentUndo(
      messenger,
      key: const Key('reportsActiveNotice'),
      actionKey: const Key('reportsActiveUndo'),
      message: TextSpan(text: message),
      onUndo: () => ActiveBudgetSelector.select(was.id),
    );
  }

  /// Opens [day]'s expenses, then the one picked.
  Future<void> _openDay(
    BuildContext context,
    DateTime day,
    List<DayTarget> days,
    String currency,
    DateTime? today,
  ) async {
    DayFigures? figures;
    for (final d in days) {
      if (calendarDaysBetween(d.date, day) == 0) {
        figures = DayFigures.of(
          d,
          currency: currency,
          isToday: today != null && calendarDaysBetween(d.date, today) == 0,
        );
      }
    }
    final chosen = await ReportDaySheet.show(
      context,
      day: day,
      figures: figures,
      expenses: data.filteredExpenses,
      categories: data.categories,
      currency: currency,
    );
    if (chosen != null && context.mounted) {
      context.pushUnique('/app/expenses/${chosen.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportsBloc>();
    final currency = data.currency ?? data.currentBudget?.currency ?? '';
    final active = state.activeBudget;
    final followed = state.followsBudget ? state.budget : null;
    final mode = state.pageKind;
    final change = ReportChangeFigures.of(data);
    final now = bloc.clock();

    // The budget periods: an earlier budget being reviewed, the one that
    // ended before the active one, and the active one.
    final periods = <BudgetEntity>[
      if (followed != null &&
          followed.id != active?.id &&
          followed.id != state.previousBudget?.id)
        followed,
      ?state.previousBudget,
      ?active,
    ];
    final others = state.otherBudgets;

    Widget whereItWent() => ReportSection(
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
    );

    // A budget that hasn't started has nothing to add to yet: when it
    // starts and what it will run with, and no Add expense.
    final notStarted = followed != null && state.budgetDays?.notStarted == true
        ? state.budgetDays!.safeToSpend
        : null;
    final Widget empty = notStarted != null
        ? EmptyState(
            key: const ValueKey('reportsNotStarted'),
            icon: Icons.calendar_today_rounded,
            title: ReportCopy.startsOn(followed!.name, notStarted.startDate),
            message:
                '${ReportCopy.startsWith(
                  amount: AppMoney.format(notStarted.budgetAmount, currency: notStarted.currency),
                  end: notStarted.endDate,
                  daily: LineCopy.safeShort(NotStartedFigures.firstDay(notStarted), notStarted.currency),
                  today: now,
                )}. '
                '${ReportCopy.fillsInFromThen}',
          )
        : EmptyReportsState(
            span: ReportCopy.span(data.range.start, data.range.end),
            onAddExpense: () => QuickAddSheet.show(context),
          );

    final List<Widget> body;
    switch (mode) {
      case ReportPageKind.ended:
        final days = state.budgetDays!;
        final running = state.activeDays?.safeToSpend;
        body = [
          _EndedReport(
            key: ValueKey('ended_${followed!.id}'),
            name: followed.name,
            days: days,
            change: change,
            currency: currency,
            onOpenDay: (day) =>
                _openDay(context, day, days.days, currency, null),
          ),
          if (!data.isEmpty) _section(whereItWent()),
          if (running != null &&
              active != null &&
              running.status == SafeToSpendStatus.notStarted)
            _section(
              ReportStartsHandOver(
                endedName: followed.name,
                endedBalance: days.safeToSpend!.availableBalance,
                next: running,
                nextName: active.name,
                today: now,
              ),
            ),
          if (running != null && active != null && running.isRunning)
            _section(
              ReportHandOver(
                endedName: followed.name,
                endedBalance: days.safeToSpend!.availableBalance,
                running: running,
                runningName: active.name,
                onSee: () => bloc.add(const ReportsBudgetPeriodSelected()),
              ),
            ),
        ];
      case ReportPageKind.running:
        final days = state.budgetDays!;
        final forecast = days.forecast;
        final margin = forecast?.projectedMargin;
        final average = forecast?.averageDaily;
        body = [
          ReportRunningSummary(
            e: days.safeToSpend!,
            change: change,
            forecast:
                forecast != null &&
                    forecast.isReliable &&
                    margin != null &&
                    average != null
                ? (margin: margin, average: average)
                : null,
          ),
          if (data.isEmpty)
            _section(empty)
          else ...[
            _section(
              ReportSection(
                title: ReportCopy.dayByDay,
                subtitle: ReportCopy.dayByDayIntro,
                child: DayByDay(
                  days: days.days,
                  today: days.today,
                  currency: currency,
                  budgetId: followed?.id,
                  onOpenDay: (day) =>
                      _openDay(context, day, days.days, currency, days.today),
                ),
              ),
            ),
            _section(whereItWent()),
          ],
        ];
      case ReportPageKind.dates:
        // The engine's days in this range, when it starts inside the
        // running budget; otherwise the stretch's own daily columns.
        final budgetDays = state.budgetDays;
        final range = data.range;
        final List<DayTarget> days =
            budgetDays?.daysFor(range.start, range.end) ?? const [];
        body = [
          if (data.isEmpty)
            _section(empty)
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(_side, 16, _side, 0),
              child: ReportHeadline(
                data: data,
                currency: currency,
                // The same "now" the report's range was taken from.
                today: now,
                budgetName: followed?.name,
              ),
            ),
            if (days.isNotEmpty)
              _section(
                ReportSection(
                  title: ReportCopy.dayByDay,
                  subtitle: ReportCopy.dayByDayIntro,
                  child: DayByDay(
                    days: days,
                    today: budgetDays!.today,
                    currency: currency,
                    budgetId: active?.id,
                    onOpenDay: (day) => _openDay(
                      context,
                      day,
                      days,
                      currency,
                      budgetDays.today,
                    ),
                  ),
                ),
              )
            else if (range.dayCount <= 62)
              // Outside the running budget: the report's own day columns.
              _section(
                ReportSection(
                  title: ReportCopy.dayByDay,
                  child: DailyColumnsChart(
                    points: data.dailySpending,
                    average: data.overview.averageDailySpending,
                    currency: currency,
                  ),
                ),
              ),
            _section(whereItWent()),
          ],
        ];
    }

    final showing = _showing();
    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        if (active != null)
          ReportBudgetLine(
            name: (followed ?? active).name,
            switchName: others.length == 1 ? others.single.name : null,
            onSwitch: others.isEmpty
                ? null
                : () => others.length == 1
                      ? _makeActive(context, others.single, was: active)
                      : ActiveBudgetSelector.open(context),
          ),
        if (periods.isNotEmpty)
          ReportCycleChips(
            periods: [
              for (final b in periods)
                ReportCyclePeriod(
                  id: b.id,
                  name: b.name,
                  meta: ReportCopy.periodMeta(
                    start: b.startDate,
                    end: b.endDate,
                    today: now,
                  ),
                ),
            ],
            selected: followed?.id,
            onSelected: (id) => bloc.add(
              ReportsBudgetPeriodSelected(
                budgetId: id == active?.id ? null : id,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _side - 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('reportsOtherDates'),
              onPressed: onOtherDates,
              child: Text(
                showing == null
                    ? ReportCopy.otherDates
                    : ReportCopy.otherDatesShowing(showing),
              ),
            ),
          ),
        ),
        if (failed)
          Padding(
            padding: const EdgeInsets.fromLTRB(_side, AppSpacing.sm, _side, 0),
            child: AppNotice(
              key: const ValueKey('reportStale'),
              tone: AppTone.caution,
              icon: Icons.cloud_off_rounded,
              // Said for what failed: the budget, or the report (UX-086).
              title: state.errorMessage == ReportsBloc.budgetUnreadableMessage
                  ? "Couldn't load your budget"
                  : "Couldn't update the report",
              message: 'This is the last report that loaded.',
              action: TextButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ),
          ),
        // Switching period cross-fades the page below (160 ms; reduced
        // motion swaps at once). A refresh of the same period rebuilds in
        // place.
        AppFadeSwap(
          child: Column(
            key: ValueKey(
              '${mode.name}_${followed?.id ?? state.period.name}_'
              '${data.range.start}_${data.isEmpty}',
            ),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: body,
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
                  child: page,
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

/// An ended budget's page: its outcome, the days it went over (or, after
/// "See all 30 days", Day by day with every day).
class _EndedReport extends StatefulWidget {
  final String name;
  final ReportBudgetDays days;
  final ReportChangeFigures? change;
  final String currency;
  final ValueChanged<DateTime> onOpenDay;

  const _EndedReport({
    super.key,
    required this.name,
    required this.days,
    required this.change,
    required this.currency,
    required this.onOpenDay,
  });

  @override
  State<_EndedReport> createState() => _EndedReportState();
}

class _EndedReportState extends State<_EndedReport> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportOutcome(
          name: widget.name,
          result: days.safeToSpend!,
          days: days.days,
          change: widget.change,
        ),
        _ReportContent._section(
          AppFadeSwap(
            child: _all
                ? ReportSection(
                    key: const ValueKey('allDays'),
                    title: ReportCopy.dayByDay,
                    subtitle: ReportCopy.dayByDayIntro,
                    child: DayByDay(
                      days: days.days,
                      // Ended: no day is in progress.
                      today: null,
                      currency: widget.currency,
                      tableLimit: null,
                      onOpenDay: widget.onOpenDay,
                    ),
                  )
                : ReportDaysOver(
                    key: const ValueKey('daysOver'),
                    days: days.days,
                    currency: widget.currency,
                    onOpenDay: widget.onOpenDay,
                    onSeeAll: () => setState(() => _all = true),
                  ),
          ),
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
