import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/splash/splash_host.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_section.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../budget/presentation/widgets/active_budget_selector.dart';
import '../../../pay_later/domain/entities/tab_ledger.dart';
import '../../../pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import '../../../pay_later/presentation/widgets/pay_later_home_row.dart';
import '../../domain/entities/budget_daily_limit_entity.dart';
import '../../domain/entities/recent_expense_entity.dart';
import '../../domain/entities/today_expense.dart';
import '../bloc/dashboard_bloc.dart';
import '../bloc/dashboard_event.dart';
import '../bloc/dashboard_state.dart';
import '../widgets/dashboard_header.dart';
import '../../../expenses/presentation/quick_add/quick_add_sheet.dart';
import '../widgets/link_bills_sheet.dart';
import '../widgets/recent_expense_tile.dart';
import '../widgets/safe_spending_hero.dart';
import '../widgets/free_to_spend_summary.dart';
import '../widgets/target_ring.dart';
import '../widgets/safe_to_spend_breakdown_card.dart';
import '../widgets/safe_to_spend_notices.dart';
import '../widgets/notification_priming_card.dart';
import '../widgets/upcoming_bills_section.dart';
import '../widgets/safe_to_spend_copy.dart';
import '../line/coming_up.dart';
import '../line/home_copy.dart';
import '../line/home_day_hold.dart';
import '../line/home_sheets.dart';
import '../line/line_labels.dart';
import '../line/line_stop.dart';
import '../line/the_sum.dart';
import '../line/today_block.dart';
import '../line/today_rows.dart';
import '../line/record_again.dart';
import '../line/home_title_bar.dart';
import '../line/today_pin.dart';
import '../../../../core/theme/line_type.dart';

/// Home (Today): what can I spend today, and what is coming.
///
/// The layout (docs/design/design-spec.md §3.1): the budget chips,
/// today's amount as the platform at the start of the line through the
/// period's end, today's expenses, then the sum behind today's amount.
class DashboardScreen extends StatefulWidget {
  /// Opened from the home-screen widget's "Add expense": quick add opens
  /// over Home once, when it first shows.
  final bool openQuickAdd;

  const DashboardScreen({super.key, this.openQuickAdd = false});

  static Completer<void>? _nextLoad;

  /// Completes on the first frame Home draws a settled state (its budget,
  /// or why there is none; never the skeleton) after this was called. One
  /// shot, in the pattern of [SplashHost.finished]: onboarding's hand-off
  /// layer waits for it before it leaves the screen.
  static Future<void> nextLoad() => (_nextLoad ??= Completer<void>()).future;

  static void _signalLoaded() {
    final pending = _nextLoad;
    if (pending == null) return;
    _nextLoad = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => pending.complete());
  }

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.openQuickAdd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) QuickAddSheet.show(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<DashboardBloc, DashboardState>(
          // DashboardBloc re-emits on every expense, budget and bill change
          // from any tab. Equatable states mean an unchanged refresh is a
          // no-op here rather than a full-page rebuild.
          buildWhen: (prev, curr) => prev != curr,
          builder: (context, state) {
            if (state is! DashboardInitial && state is! DashboardLoading) {
              DashboardScreen._signalLoaded();
            }
            final child = switch (state) {
              DashboardInitial() || DashboardLoading() =>
                const DashboardSkeleton(key: ValueKey('loading')),
              // Day close and midnight (spec §5 demo 7): the day that
              // ended is held for its close before the new one arrives.
              DashboardLoaded() => HomeDayHold(
                key: const ValueKey('loaded'),
                state: state,
                builder: (context, shown, closing) =>
                    _DashboardContent(state: shown, closing: closing),
              ),
              DashboardNotRunning() => _NotRunningContent(
                key: const ValueKey('not_running'),
                state: state,
              ),
              DashboardEmpty() => const _NoBudgetState(key: ValueKey('empty')),
              DashboardError(:final message) => _DashboardError(
                key: const ValueKey('error'),
                details: message,
              ),
              _ => const SizedBox.shrink(key: ValueKey('unknown')),
            };
            return AppStateSwitcher(child: child);
          },
        ),
      ),
      // Adding is the bar's + (AppShell).
    );
  }
}

void _refresh(BuildContext context) =>
    context.read<DashboardBloc>().add(const DashboardRefresh());

/// Space between top-level sections. Sections are told apart by this and
/// by their titles, not by borders.
const double _sectionGap = AppSpacing.xl;

/// Home's page padding: 20 dp sides (spec §1.4), so the row is 320 dp
/// on a 360 dp phone.
const EdgeInsets _linePadding = EdgeInsets.fromLTRB(20, 2, 20, 32);

// ── Loaded content ─────────────────────────────────────────────────────────

/// Home (spec §3.1), top to bottom: the budget chips; today's amount,
/// fixed until midnight, as the platform at the start of the line (with
/// the stops through the period's end); over only, the ×10 strip; today's
/// expenses in the platform's order; (bills unavailable) the notice; the
/// sum, how it's worked out, the days left, tomorrow and the change since
/// yesterday. The platform carries the motion (Task 10), so nothing here
/// cascades in.
class _DashboardContent extends StatelessWidget {
  final DashboardLoaded state;

  /// The day has closed (spec §5 demo 7); see [HomeDayHold].
  final bool closing;

  const _DashboardContent({required this.state, this.closing = false});

  @override
  Widget build(BuildContext context) {
    final activeLimit = state.activeBudgetLimit;
    final e = state.activeSafeToSpend;
    if (activeLimit == null || e == null) return _withoutFigures(context);

    final expenses = _discretionaryToday(state, e);
    final byId = {for (final t in expenses) t.expense.id: t};
    final stops = state.lineStops.isNotEmpty
        ? state.lineStops
        : [
            if (e.endDate.dateOnly.isAfter(e.today.dateOnly))
              LineStop(
                day: e.endDate.dateOnly,
                kind: LineStopKind.end,
                title: '',
              ),
          ];
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final order = [for (final l in state.budgetDailyLimits) l.budgetId];
    final change = state.changeSinceYesterday;
    final changeLine = change == null
        ? null
        : HomeCopy.change(
            delta: change.delta,
            yesterdayResult: change.yesterdayResult,
            yesterday: e.today.dateOnly.addDays(-1),
            currency: e.currency,
          );

    void showWorking() =>
        SafeToSpendWorkingSheet.show(context, e, note: changeLine, map: true);

    return _DashboardScroll(
      padding: _linePadding,
      // Recording an expense or a new day: what sits under a block that
      // changed height glides to its place (spec §5 demo 1).
      glideToken: state,
      pinned: (shown) => TodayPin(entity: e, shown: shown),
      primary: [
        HomeTitleBar(
          budgetName: e.budgetName,
          budgetCount: state.budgetDailyLimits.length,
          today: e.today,
          onOpen: () => ActiveBudgetSelector.open(context),
        ),
        _PinAnchor(
          child: _BudgetAxis(
            budgetId: e.budgetId,
            order: order,
            child: TodayBlock(
              key: ValueKey('hero_${e.budgetId}'),
              entity: e,
              expenses: expenses,
              closing: closing,
              onWorking: showWorking,
              // Bills couldn't load: said right under the figure it
              // changes.
              notice: e.commitmentsAvailable
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 8),
                      child: BillsUnavailableNotice(
                        onRetry: () => _refresh(context),
                      ),
                    ),
              onExpense: (id) {
                final t = byId[id];
                if (t != null) _openExpense(context, t, e.currency);
              },
            ),
          ),
        ),
        // Under the answer it changes: one tap records something bought
        // again and again.
        RecordAgain(
          entity: e,
          items: state.repeatPurchases,
          onRecord: (p) => RecordAgain.record(context, p, e),
        ),
        // The map's key (spec §3.1): what was spent today, each expense
        // a row with the platform's spent dot.
        SpentTodayHeading(entity: e),
        // The rows fade in when they change (160 ms, spec §5 demo 1).
        _BudgetAxis(
          budgetId: e.budgetId,
          order: order,
          child: expenses.isEmpty
              ? const SizedBox.shrink()
              : FadeOnChange(
                  changeKey: Object.hashAll([
                    for (final t in expenses)
                      (t.expense.id, t.expense.amount, t.expense.note),
                  ]),
                  child: TodayRows(
                    expenses: expenses,
                    currency: e.currency,
                    onExpense: (t) => _openExpense(context, t, e.currency),
                    onEarlier: (earlier) => HomeSheets.earlier(
                      context,
                      expenses: earlier,
                      currency: e.currency,
                    ),
                  ),
                ),
        ),
        if (e.committedSpentToday > 0)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              SafeToSpendCopy.billPaymentsToday(e),
              semanticsLabel: CurrencyFormatter.speechLabel(
                SafeToSpendCopy.billPaymentsToday(e),
              ),
              style: LineType.meta.copyWith(color: muted),
            ),
          ),
        // Coming up lists each tab with what it owes, so it follows the
        // Pay later summary; only this section rebuilds when that loads.
        Builder(
          builder: (context) => ComingUpSection(
            entity: e,
            items: comingUpItems(
              e,
              stops,
              tabs: _tabs(context),
              unlinkedToday: state.unlinkedToday,
            ),
            notice: !e.commitmentsAvailable
                // The notice itself is under the figure; here, why the list
                // holds tabs only.
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      HomeCopy.billsMissingHere,
                      style: LineType.body.copyWith(color: muted),
                    ),
                  )
                : _notLinkedAllListed(e, [...state.unlinkedToday, ...stops])
                ? null
                : NotLinkedNotice(
                    message: SafeToSpendCopy.notLinked(e.unlinked, e.currency),
                    onLinkBills: () =>
                        LinkBillsSheet.open(context, budgetId: e.budgetId),
                  ),
            onOpen: (item) => HomeSheets.comingUp(
              context,
              item: item,
              entity: e,
              onOpenBill: item.id == null
                  ? null
                  : () => context.pushUnique('/app/bills/${item.id}'),
              onOpenTab: item.id == null
                  ? null
                  : () => context.pushUnique('/app/pay-later/${item.id}'),
              onLinkBills: () =>
                  LinkBillsSheet.open(context, budgetId: e.budgetId),
            ),
          ),
        ),
      ],
      secondary: [
        // The page's ending: tomorrow, then how it's worked out. The
        // budget's map lives in that sheet, so Home has one map.
        TheSum(entity: e, onWorking: showWorking),
        if (SafeToSpendNotices.hasNotices(
          e,
          includeBillsUnavailable: false,
          includeNotLinked: false,
        )) ...[
          const SizedBox(height: AppSpacing.sm),
          SafeToSpendNotices(
            safeToSpend: e,
            includeBillsUnavailable: false,
            includeNotLinked: false,
          ),
        ],
        // Pay later lives in Coming up here: each tab with what it owes,
        // so there's no separate section to repeat it.
        const NotificationPrimingCard(),
      ],
    );
  }

  /// Every bill the engine counts as not set aside is a Coming up row (a
  /// stop on the line, or due today), same bills and same total, so the
  /// rows disclose them all. When the stops could not be built they are
  /// not, and the notice under Coming up says so instead (spec §7.1:
  /// disclosed, never deducted).
  static bool _notLinkedAllListed(SafeToSpendEntity e, List<LineStop> stops) {
    if (e.unlinked.isEmpty) return true;
    final onLine = [
      for (final s in stops)
        if (s.kind == LineStopKind.notLinked) s,
    ];
    final bills = {for (final s in onLine) s.id ?? s.title};
    final money = MoneyMath.forCurrency(e.currency);
    final total = money.sumUnits([for (final s in onLine) s.amount ?? 0]);
    return bills.length >= e.unlinked.count &&
        total >= money.toUnits(e.unlinked.total);
  }

  static void _openExpense(
    BuildContext context,
    TodayExpense t,
    String currency,
  ) => HomeSheets.expense(
    context,
    expense: t,
    currency: currency,
    onEdit: () => context.pushUnique('/app/expenses/${t.expense.id}'),
  );

  /// Every tab's ledger from the Pay later summary, watched so Coming up
  /// rebuilds when it loads or changes; empty while it is loading or could
  /// not be read.
  static List<TabLedger> _tabs(BuildContext context) {
    try {
      return context.watch<PayLaterSummaryCubit>().state?.tabs ?? const [];
    } on ProviderNotFoundException {
      // Home shown without the shell's Pay later summary (tests, previews).
      return const [];
    }
  }

  /// Today's discretionary expenses, oldest first: the platform's pieces.
  /// Bill payments are counted in the bills, not in today's amount. When
  /// today's list could not be read but the engine counted spending, the
  /// recent list stands in for it.
  static List<TodayExpense> _discretionaryToday(
    DashboardLoaded state,
    SafeToSpendEntity e,
  ) {
    final listed = [
      for (final t in state.todayExpenses)
        if (t.expense.billId == null) t,
    ];
    if (listed.isNotEmpty || e.todayDiscretionary <= 0) return listed;
    return [
      for (final r in _todays(state.recentExpenses, e.today).reversed)
        if (r.billId == null) TodayExpense(expense: r),
    ];
  }

  /// [all] dated [day], newest first (as the recent list comes).
  static List<RecentExpenseEntity> _todays(
    List<RecentExpenseEntity> all,
    DateTime day,
  ) => [
    for (final e in all)
      if (e.date.year == day.year &&
          e.date.month == day.month &&
          e.date.day == day.day)
        e,
  ];

  /// No engine result for the active budget (archived, or its figures
  /// could not be computed): the selector reads the budget on its own and
  /// a card says why there is no figure.
  Widget _withoutFigures(BuildContext context) {
    return _DashboardScroll(
      primary: [
        const DashboardHeader(),
        const SizedBox(height: AppSpacing.sm),
        const ActiveBudgetSelector(),
        const SizedBox(height: AppSpacing.sm),
        SafeSpendingHeroSwitcher(
          // Archived budgets get no daily figure: a retry can't help.
          child: state.activeBudgetArchived
              ? SafeSpendingArchivedCard(
                  key: ValueKey('archived_${state.activeBudgetId}'),
                  onSwitch: () => ActiveBudgetSelector.open(context),
                  onOpenBudget: state.activeBudgetId == null
                      ? null
                      : () => context.pushUnique(
                          '/app/budgets/${state.activeBudgetId}',
                        ),
                )
              // Running (the summary loaded) but its figures could not be
              // computed: say so rather than claiming the period ended.
              : SafeSpendingUnavailableCard(
                  key: ValueKey('paused_${state.activeBudgetId}'),
                  onRetry: () => _refresh(context),
                  onSwitch: () => ActiveBudgetSelector.open(context),
                ),
        ),
      ],
      secondary: [
        ..._recentExpenses(
          context,
          state.recentExpenses,
          state.budgetSummary.currency,
        ),
        const PayLaterHomeRow(),
        const NotificationPrimingCard(),
      ],
    );
  }
}

// ── Active budget not running today ────────────────────────────────────────

/// The active budget has not started or has ended: the engine's result for
/// it in place of the hero (and, before it starts, what it will set aside),
/// next to the budgets that are running today.
class _NotRunningContent extends StatelessWidget {
  final DashboardNotRunning state;

  const _NotRunningContent({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final safeToSpend = state.safeToSpend;
    return _DashboardScroll(
      primary: [
        DashboardHeader(
          budgetName: safeToSpend.budgetName,
          caption: AppDates.range(safeToSpend.startDate, safeToSpend.endDate),
          onSwitchBudget: () => ActiveBudgetSelector.open(context),
        ),
        const SizedBox(height: AppSpacing.md),
        SafeSpendingHeroSwitcher(
          child: SafeSpendingNotRunningCard(
            key: ValueKey('paused_${state.activeBudgetId}'),
            safeToSpend: safeToSpend,
            onSwitch: () => ActiveBudgetSelector.open(context),
          ),
        ),
        // Before the period starts: what it will set aside.
        if (safeToSpend.status == SafeToSpendStatus.notStarted) ...[
          const SizedBox(height: AppSpacing.sm),
          AppSurface(
            level: SurfaceLevel.sunken,
            child: SafeToSpendBreakdownCard(
              key: ValueKey('breakdown_${safeToSpend.budgetId}'),
              safeToSpend: safeToSpend,
            ),
          ),
          ..._notices(context, safeToSpend),
        ],
        const SizedBox(height: _sectionGap),
        UpcomingBillsSection(
          bills: state.upcomingBills,
          unavailable: state.upcomingBillsUnavailable,
          hasBills: state.hasBills,
          onRetry: () =>
              context.read<DashboardBloc>().add(const DashboardRefresh()),
          activeBudgetId: state.activeBudgetId,
          setAsideBillIds: {for (final o in safeToSpend.commitments) o.billId},
          budgetNames: {
            for (final limit in state.otherBudgetLimits)
              limit.budgetId: limit.budgetName,
            state.activeBudgetId: safeToSpend.budgetName,
          },
        ),
        const PayLaterHomeRow(),
      ],
      secondary: [
        ..._otherBudgets(state.otherBudgetLimits),
        ..._recentExpenses(
          context,
          state.recentExpenses,
          safeToSpend.currency,
          today: safeToSpend.today,
        ),
      ],
    );
  }
}

// ── Shared sections ────────────────────────────────────────────────────────

/// Pull-to-refresh scroll view with the dashboard's width constraint.
/// Home's scroll view. On a phone the sections stack in one column, the
/// [primary] ones (today's figure and what it depends on) first. From
/// [_twoColumnWidth] the [secondary] ones (pace, insights, other budgets,
/// recent expenses) move into a second column beside them.
class _DashboardScroll extends StatefulWidget {
  final List<Widget> primary;
  final List<Widget> secondary;
  final EdgeInsets padding;

  /// When it changes, sections that moved glide to their place ([Glide]).
  final Object? glideToken;

  /// Pinned to the top once the [_PinAnchor] in [primary] has scrolled out
  /// of view (today's figure: [TodayPin]); given whether it shows.
  final Widget Function(bool shown)? pinned;

  const _DashboardScroll({
    required this.primary,
    required this.secondary,
    this.padding = AppSpacing.pagePadding,
    this.glideToken,
    this.pinned,
  });

  /// The Material "expanded" window width: tablets in landscape, large
  /// tablets and foldables open.
  static const double _twoColumnWidth = 840;
  static const double _twoColumnMaxWidth = 1120;

  @override
  State<_DashboardScroll> createState() => _DashboardScrollState();
}

class _DashboardScrollState extends State<_DashboardScroll> {
  final GlobalKey _anchor = GlobalKey(debugLabel: 'pin anchor');
  bool _pinShown = false;

  /// The anchor's bottom edge has gone above the top of the list.
  bool _anchorGone() {
    final anchor = _anchor.currentContext?.findRenderObject();
    final me = context.findRenderObject();
    if (anchor is! RenderBox || !anchor.attached || me is! RenderBox) {
      return false;
    }
    final bottom = anchor
        .localToGlobal(Offset(0, anchor.size.height), ancestor: me)
        .dy;
    return bottom < 8;
  }

  /// A check is waiting for the frame's layout.
  bool _checkQueued = false;

  /// A scroll is told before the list is laid out at its new offset, so
  /// the anchor is measured once that frame has laid out (else the last
  /// frame of a fling would be missed).
  bool _onScroll(ScrollNotification n) {
    if (widget.pinned != null && n.depth == 0 && !_checkQueued) {
      _checkQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkQueued = false;
        if (!mounted) return;
        final gone = _anchorGone();
        if (gone != _pinShown) setState(() => _pinShown = gone);
      });
    }
    return false;
  }

  List<Widget> get primary => widget.primary;
  List<Widget> get secondary => widget.secondary;
  EdgeInsets get padding => widget.padding;
  Object? get glideToken => widget.glideToken;

  /// Each section settles in at the end of the launch animation, in
  /// reading order ([SplashSettle]: the chips, Today's figure and map,
  /// Spent today, its rows, then the rest together).
  Widget _column(List<Widget> children) {
    var group = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final w in inReadingOrder(children))
          if (w is SizedBox)
            w
          else
            SplashSettle(
              index: group++,
              child: glideToken == null
                  ? w
                  : Glide(token: glideToken, child: w),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pinned = widget.pinned;
    final list = _PinScope(
      anchor: _anchor,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: _list(context),
      ),
    );
    if (pinned == null) return list;
    return Stack(
      children: [
        list,
        Positioned(top: 0, left: 0, right: 0, child: pinned(_pinShown)),
      ],
    );
  }

  Widget _list(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () {
        // Resolves when the reload finishes, even when nothing changed (an
        // unchanged Equatable state is never re-emitted, so the stream
        // alone could not tell us).
        final completion = Completer<void>();
        context.read<DashboardBloc>().add(
          DashboardRefresh(completion: completion),
        );
        return completion.future;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final twoColumns =
              constraints.maxWidth >= _DashboardScroll._twoColumnWidth;
          // The second column starts level with the first, without the gap
          // that separates it from the sections above on a phone.
          final side = secondary.skipWhile((w) => w is SizedBox).toList();
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: twoColumns
                        ? _DashboardScroll._twoColumnMaxWidth
                        : AppSizes.contentMaxWidth,
                  ),
                  child: twoColumns
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _column(primary)),
                            const SizedBox(width: AppSpacing.xl),
                            Expanded(child: _column(side)),
                          ],
                        )
                      : _column([...primary, ...secondary]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Hands [_DashboardScroll]'s anchor key down to the [_PinAnchor] in it.
class _PinScope extends InheritedWidget {
  final GlobalKey anchor;

  const _PinScope({required this.anchor, required super.child});

  static GlobalKey? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PinScope>()?.anchor;

  @override
  bool updateShouldNotify(_PinScope old) => old.anchor != anchor;
}

/// Marks what the pinned bar stands in for once it scrolls away.
class _PinAnchor extends StatelessWidget {
  final Widget child;

  const _PinAnchor({required this.child});

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _PinScope.of(context), child: child);
}

/// Notices for anything today's amount leaves out (bills unavailable, not
/// linked, or in another currency); nothing when everything is included.
List<Widget> _notices(BuildContext context, SafeToSpendEntity safeToSpend) => [
  if (SafeToSpendNotices.hasNotices(safeToSpend)) ...[
    const SizedBox(height: AppSpacing.sm),
    SafeToSpendNotices(
      safeToSpend: safeToSpend,
      onLinkBills: () =>
          LinkBillsSheet.open(context, budgetId: safeToSpend.budgetId),
      onRetry: () => _refresh(context),
    ),
  ],
];

List<Widget> _otherBudgets(List<BudgetDailyLimitEntity> others) => [
  if (others.isNotEmpty) ...[
    const SizedBox(height: _sectionGap),
    AppSection(
      title: 'Other budgets today',
      subtitle: 'Each budget has its own safe amount',
      child: AppGroupedList(
        dividerIndent: AppSizes.avatarSm + AppSpacing.md,
        children: [
          for (final limit in others)
            OtherBudgetLimitTile(
              key: ValueKey('other_${limit.budgetId}'),
              limit: limit,
            ),
        ],
      ),
    ),
  ],
];

/// The latest expenses. With [todayOnly] (a running budget), only today's,
/// under "Today": the ring above is today's story, and the rest of the
/// history is one tap away in Activity.
List<Widget> _recentExpenses(
  BuildContext context,
  List<RecentExpenseEntity> all,
  String currency, {
  DateTime? today,
  bool todayOnly = false,
}) {
  final theme = Theme.of(context);
  final day = todayOnly ? today : null;
  final expenses = day == null
      ? all
      : [
          for (final e in all)
            if (e.date.year == day.year &&
                e.date.month == day.month &&
                e.date.day == day.day)
              e,
        ];
  final muted = theme.textTheme.bodySmall?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
  return [
    const SizedBox(height: _sectionGap),
    AppSection(
      title: day == null ? 'Recent' : 'Today',
      subtitle: day == null || expenses.isEmpty
          ? null
          : '${expenses.length} ${expenses.length == 1 ? 'expense' : 'expenses'} · '
                '${AppMoney.format(expenses.fold<double>(0, (sum, e) => sum + e.amount), currency: currency)}',
      action: all.isEmpty || day != null
          ? null
          : TextButton(
              onPressed: () => context.go('/app/expenses'),
              child: const Text('See all'),
            ),
      child: expenses.isEmpty && all.isNotEmpty
          ? Text('Nothing spent today yet.', style: muted)
          : expenses.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No expenses yet', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  "Add your first expense and today's spending will "
                  'update here.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.tonalIcon(
                  style: AppTheme.tonal(context),
                  onPressed: () => QuickAddSheet.show(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add expense'),
                ),
              ],
            )
          : AppGroupedList(
              dividerIndent: AppSizes.avatarSm + AppSpacing.md,
              children: [
                for (final expense in expenses)
                  RecentExpenseTile(
                    key: ValueKey('recent_${expense.id}'),
                    expense: expense,
                    currency: currency,
                    today: today,
                    onTap: () =>
                        context.pushUnique('/app/expenses/${expense.id}'),
                  ),
              ],
            ),
    ),
  ];
}

// ── Empty / error ──────────────────────────────────────────────────────────

class _NoBudgetState extends StatelessWidget {
  const _NoBudgetState({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Blueprint: the empty ring and one line explain the whole app.
    return SingleChildScrollView(
      padding: AppSpacing.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: TargetRing(
              spent: 0,
              target: 1,
              diameter: 180,
              stroke: 14,
              semanticsLabel: 'No target yet',
              child: Text(
                'No target yet',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(
              'Set a daily target',
              style: theme.textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'A budget gives you a daily safe-spending amount and keeps every '
            'expense in context.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () async {
              await context.pushUnique('/app/budgets/create');
              if (context.mounted) {
                context.read<DashboardBloc>().add(const DashboardRefresh());
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create budget'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => context.pushUnique('/app/budgets/all'),
            child: const Text('Open budgets'),
          ),
        ],
      ),
    );
  }
}

/// A calm failure: what happened and what to do, with the technical detail
/// behind a disclosure for anyone reporting a problem.
class _DashboardError extends StatefulWidget {
  final String details;

  const _DashboardError({super.key, required this.details});

  @override
  State<_DashboardError> createState() => _DashboardErrorState();
}

class _DashboardErrorState extends State<_DashboardError> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: AppSpacing.pagePadding,
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.xxl),
          ErrorState(
            title: "Couldn't load your dashboard",
            message:
                'Your budgets and expenses are still on this device. '
                'Try again in a moment.',
            onRetry: () => _refresh(context),
          ),
          TextButton(
            onPressed: () => setState(() => _showDetails = !_showDetails),
            child: Text(_showDetails ? 'Hide details' : 'Show details'),
          ),
          if (_showDetails)
            SelectableText(
              widget.details,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Home's budget switch (option B), like changing tabs: the old budget's
/// figures move 16 dp away and fade over [AppMotion.navOut] on
/// [AppMotion.lineIn], then the new budget's arrive from the side of the
/// chip that was tapped over [AppMotion.navIn] on [AppMotion.lineOut].
/// Transform and opacity only; reduced motion swaps at once.
class _BudgetAxis extends StatefulWidget {
  final String budgetId;

  /// The chips' order, for the direction.
  final List<String> order;
  final Widget child;

  const _BudgetAxis({
    required this.budgetId,
    required this.order,
    required this.child,
  });

  @override
  State<_BudgetAxis> createState() => _BudgetAxisState();
}

class _BudgetAxisState extends State<_BudgetAxis> {
  /// 1: the new budget's chip is after the old one's; -1: before it.
  double _direction = 1;

  @override
  void didUpdateWidget(_BudgetAxis old) {
    super.didUpdateWidget(old);
    if (old.budgetId == widget.budgetId) return;
    final from = widget.order.indexOf(old.budgetId);
    final to = widget.order.indexOf(widget.budgetId);
    _direction = from >= 0 && to >= 0 && to < from ? -1 : 1;
  }

  @override
  Widget build(BuildContext context) {
    final keyed = KeyedSubtree(
      key: ValueKey(widget.budgetId),
      child: widget.child,
    );
    if (AppMotion.isReduced(context)) return keyed;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final shift = AppMotion.navShift * _direction * (rtl ? -1 : 1);
    final total = AppMotion.navOut + AppMotion.navIn;
    final split = AppMotion.navOut.inMicroseconds / total.inMicroseconds;
    return AnimatedSwitcher(
      duration: total,
      reverseDuration: AppMotion.navOut,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(widget.budgetId);
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final double e;
            final double dx;
            if (incoming) {
              final t = ((animation.value - split) / (1 - split)).clamp(
                0.0,
                1.0,
              );
              e = AppMotion.lineOut.transform(t);
              dx = shift * (1 - e);
            } else {
              // Runs 1 → 0 over navOut as it leaves.
              final out = AppMotion.lineIn.transform(1 - animation.value);
              e = 1 - out;
              dx = -shift * out;
            }
            return Opacity(
              opacity: e,
              child: Transform.translate(offset: Offset(dx, 0), child: child),
            );
          },
        );
      },
      child: keyed,
    );
  }
}
