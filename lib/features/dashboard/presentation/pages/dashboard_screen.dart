import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/splash/splash_host.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/app_window.dart';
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
import '../../../loans/presentation/widgets/loans_home_rows.dart';
import '../../../pay_later/presentation/widgets/pay_later_home_row.dart';
import '../../domain/entities/recent_expense_entity.dart';
import '../../domain/entities/today_expense.dart';
import '../bloc/dashboard_bloc.dart';
import '../bloc/dashboard_event.dart';
import '../bloc/dashboard_state.dart';
import '../../../expenses/presentation/quick_add/quick_add_sheet.dart';
import '../widgets/link_bills_sheet.dart';
import '../widgets/free_to_spend_summary.dart';
import '../widgets/safe_to_spend_notices.dart';
import '../widgets/notification_priming_card.dart';
import '../widgets/safe_to_spend_copy.dart';
import '../line/coming_up.dart';
import '../line/coming_up_pay.dart';
import '../line/home_copy.dart';
import '../line/day_close.dart';
import '../line/home_day_hold.dart';
import '../line/home_details_pane.dart';
import '../line/home_sheets.dart';
import '../line/line_labels.dart';
import '../line/line_stop.dart';
import '../line/the_sum.dart';
import '../line/today_block.dart';
import '../line/today_rows.dart';
import '../line/record_again.dart';
import '../line/home_title_bar.dart';
import '../line/home_ended.dart';
import '../line/home_ending.dart';
import '../line/new_period_handover.dart';
import '../line/home_no_budget.dart';
import '../line/home_not_started.dart';
import '../line/not_running_copy.dart';
import '../line/running_today.dart';
import '../line/today_pin.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';

/// Home (Today): what can I spend today, and what is coming.
///
/// The layout (docs/design/design-spec.md §3.1): the title bar, today's
/// amount over its platform, Record again, Spent today, Coming up, then
/// tomorrow's amount and how it's worked out.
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
  /// What a tablet's details pane shows (the spec's tablet Home).
  final HomeDetailsController _details = HomeDetailsController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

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
        child: HomeDetailsScope(
          controller: _details,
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
                  AppWindow.listAndDetails(context)
                      ? const HomeSplitSkeleton(key: ValueKey('loading'))
                      : const DashboardSkeleton(key: ValueKey('loading')),
                // Day close and midnight (spec §5 demo 7): the day that
                // ended is held for its close before the new one arrives.
                DashboardLoaded() => HomeDayHold(
                  key: const ValueKey('loaded'),
                  state: state,
                  builder: (context, shown, closing, look) => _DashboardContent(
                    state: shown,
                    closing: closing,
                    look: look,
                  ),
                ),
                DashboardNotRunning() => _NotRunningContent(
                  // Another ended budget is another first look: its own
                  // held day.
                  key: ValueKey('not_running_${state.activeBudgetId}'),
                  state: state,
                ),
                DashboardEmpty() => _NoBudgetState(
                  key: const ValueKey('empty'),
                  state: state,
                ),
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
      ),
      // Adding is the bar's + (AppShell).
    );
  }
}

void _refresh(BuildContext context) =>
    context.read<DashboardBloc>().add(const DashboardRefresh());

/// Home's page padding: 20 dp sides (spec §1.4), so the row is 320 dp
/// on a 360 dp phone.
const EdgeInsets _linePadding = EdgeInsets.fromLTRB(20, 2, 20, 32);

// ── Loaded content ─────────────────────────────────────────────────────────

/// Home (spec §3.1), top to bottom: the title bar (the budget and its
/// switcher); today's amount, fixed until midnight, over its platform
/// (bills unavailable: the notice under it); Record again; Spent today and
/// its rows; Coming up; then tomorrow's amount, how it's worked out and
/// the notices. The platform carries the motion, so nothing here cascades
/// in.
class _DashboardContent extends StatelessWidget {
  final DashboardLoaded state;

  /// The day has closed (spec §5 demo 7); see [HomeDayHold].
  final bool closing;

  /// The days closed since the last look ([HomeDayHold]).
  final DayLook? look;

  const _DashboardContent({
    required this.state,
    this.closing = false,
    this.look,
  });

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

    // On a tablet the working is in the pane: the figure header opens it
    // there with the budget's map (the spec's tablet Home).
    final details = HomeDetailsScope.of(context);
    void showWorking() {
      final pane = HomeDetailsController.paneOf(context);
      if (pane != null) return pane.openWorking();
      SafeToSpendWorkingSheet.show(context, e, note: changeLine, map: true);
    }

    // The days that closed since the last look (the spec's "closed at
    // midnight"): rows under the map until today's first expense.
    final look = this.look;
    final lookView = look == null
        ? null
        : DayLookView(
            look: look,
            days: ClosedDay.since(state, look.since),
            delta: change?.delta,
            currency: e.currency,
            showRows: expenses.isEmpty && e.todaySpent <= 0,
            onOpenDays: () => context.go(AppRouter.reportLocation(e.budgetId)),
            onAddForgotten: (day) => context.pushUnique(
              '/app/expenses/add?budget=${e.budgetId}'
              '&date=${day.toIso8601String().substring(0, 10)}',
            ),
          );

    // A period started from Home plays its handover once it shows here
    // (the spec's "one line, handed over").
    return NewPeriodHandoverHost(
      entity: e,
      stops: stops,
      child: _DashboardScroll(
        padding: _linePadding,
        // Recording an expense or a new day: what sits under a block that
        // changed height glides to its place (spec §5 demo 1).
        glideToken: state,
        pinned: (shown) => TodayPin(entity: e, shown: shown),
        details: details,
        pane: (context) => HomeDetailsPane(
          controller: details!,
          isLive: (pick) =>
              _livePicks(context, state, e, stops, expenses).contains(pick),
          working: (context, view) => HomeWorkingColumn(
            entity: e,
            changeLine: changeLine,
            mapOpen: view.mapOpen,
            focusHeading: view.focus && view.pick == HomePick.working,
            after: _notices(e),
          ),
        ),
        band: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeWorkingBand(entity: e, changeLine: changeLine),
            ..._notices(e),
          ],
        ),
        primary: [
          HandoverTitle(
            name: e.budgetName,
            builder: (name) => HomeTitleBar(
              budgetName: name,
              budgetCount: state.budgetDailyLimits.length,
              today: e.today,
              onOpen: () => ActiveBudgetSelector.open(context),
            ),
          ),
          _PinAnchor(
            // Figures that come back land where "can't be worked out" was.
            child: TodaySlot(
              child: _BudgetAxis(
                budgetId: e.budgetId,
                order: order,
                child: TodayBlock(
                  key: ValueKey('hero_${e.budgetId}'),
                  entity: e,
                  expenses: expenses,
                  closing: closing,
                  look: lookView,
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
                    if (t != null) {
                      _openExpense(context, t, e.currency, fromMap: true);
                    }
                  },
                ),
              ),
            ),
          ),
          // The period before ended and was started today: its ending,
          // folded into one row, until midnight (the spec).
          if (EndingFoldRow.forHome(state.activeBudgetId, e.today)
              case final row?)
            HandoverReveal(part: HandoverPart.foldRow, child: row),
          // Under the answer it changes: one tap records something bought
          // again and again.
          RecordAgain(
            entity: e,
            items: state.repeatPurchases,
            onRecord: (p, refocus) =>
                RecordAgain.record(context, p, e, refocus: refocus),
          ),
          // The map's key (spec §3.1): what was spent today, each expense
          // a row with the platform's spent dot. Another budget's amount
          // shows at once: only spending rolls it.
          SpentTodayHeading(key: ValueKey('spent_${e.budgetId}'), entity: e),
          // The rows fade in when they change (160 ms, spec §5 demo 1), the
          // day's first one too.
          _BudgetAxis(
            budgetId: e.budgetId,
            order: order,
            child: FadeOnChange(
              changeKey: Object.hashAll([
                for (final t in expenses)
                  (t.expense.id, t.expense.amount, t.expense.note),
              ]),
              child: expenses.isEmpty
                  ? const SizedBox.shrink()
                  : TodayRows(
                      expenses: expenses,
                      currency: e.currency,
                      onExpense: (t) => _openExpense(context, t, e.currency),
                      onEarlier: (earlier) => HomeSheets.earlier(
                        context,
                        expenses: earlier,
                        currency: e.currency,
                        onExpense: (t) => _openExpense(context, t, e.currency),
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
                unlinkedBeforeLine: state.unlinkedToday,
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
                      message: SafeToSpendCopy.notLinked(
                        e.unlinked,
                        e.currency,
                      ),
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
                onOpenLoan: item.id == null
                    ? null
                    : () => context.pushUnique('/app/loans/${item.id}'),
                onLinkBills: _linkFrom(context, e, item),
                pay: ComingUpPay.instance,
              ),
            ),
          ),
          LoansHomeRows(listed: _loansListed(e)),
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
      ),
    );
  }

  /// A Coming up row's link: its own bill alone, in one tap with Undo
  /// ("Link Netflix to December"); the Link bills sheet when the row has
  /// no bill id.
  static VoidCallback _linkFrom(
    BuildContext context,
    SafeToSpendEntity e,
    ComingUpItem item,
  ) {
    final id = item.id;
    if (id == null) {
      return () => LinkBillsSheet.open(context, budgetId: e.budgetId);
    }
    return () => LinkBillsSheet.linkOne(
      context,
      budgetId: e.budgetId,
      budgetName: e.budgetName,
      billId: id,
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
    String currency, {
    bool fromMap = false,
  }) => HomeSheets.expense(
    context,
    expense: t,
    currency: currency,
    fromMap: fromMap,
    onEdit: () => context.pushUnique('/app/expenses/edit/${t.expense.id}'),
  );

  /// Home's notices and the notification offer, after the working.
  static List<Widget> _notices(SafeToSpendEntity e) => [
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
    const NotificationPrimingCard(),
  ];

  /// What the details pane may still show: the expenses and Coming up rows
  /// on Home now, and the earlier expenses' row as it stands.
  static Set<Object> _livePicks(
    BuildContext context,
    DashboardLoaded state,
    SafeToSpendEntity e,
    List<LineStop> stops,
    List<TodayExpense> expenses,
  ) {
    final earlier = HomePick.earlierOf(expenses);
    return {
      for (final t in expenses) HomePick.expense(t.expense.id),
      if (earlier.isNotEmpty) HomePick.earlier(earlier),
      for (final item in comingUpItems(
        e,
        stops,
        tabs: _tabs(context),
        unlinkedBeforeLine: state.unlinkedToday,
      ))
        HomePick.comingUp(item),
    };
  }

  /// The loans Coming up lists: those this budget sets aside for.
  static Set<String> _loansListed(SafeToSpendEntity e) => {
    for (final c in e.loanCommitments) ?c.loanId,
  };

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

  /// No engine result for the active budget (its figures couldn't be
  /// worked out), on the page it has when they can (the spec): the title
  /// bar, today's slot saying so ([TodayBlockUnavailable]), then Spent
  /// today and its rows and Pay later, which don't need the figures. When
  /// they come back the figure lands in the same slot ([TodaySlot]) and
  /// what is below glides to its place. (An archived active budget is set
  /// up again on Home: DashboardEmpty.)
  Widget _withoutFigures(BuildContext context) {
    final budget = state.activeBudget;
    final name = budget?.name ?? state.activeBudgetLimit?.budgetName;
    final currency = budget?.currency ?? state.budgetSummary.currency;
    final today = (state.today ?? DateTime.now()).dateOnly;
    // Today's expenses, bills left out, as the figure's platform has them.
    final listed = [
      for (final t in state.todayExpenses)
        if (t.expense.billId == null) t,
    ];
    final expenses = listed.isNotEmpty
        ? listed
        : [
            for (final r in _todays(state.recentExpenses, today).reversed)
              if (r.billId == null) TodayExpense(expense: r),
          ];
    final count = {
      for (final l in state.budgetDailyLimits) l.budgetId,
      ?state.activeBudgetId,
    }.length;
    // The same tree as with figures, so what comes back lands in place.
    return NewPeriodHandoverHost(
      entity: null,
      stops: const [],
      child: _DashboardScroll(
        padding: _linePadding,
        glideToken: state,
        primary: [
          if (name != null)
            HandoverTitle(
              name: name,
              builder: (name) => HomeTitleBar(
                budgetName: name,
                budgetCount: count,
                today: today,
                onOpen: () => ActiveBudgetSelector.open(context),
              ),
            ),
          _PinAnchor(
            child: TodaySlot(
              child: TodayBlockUnavailable(
                key: ValueKey('paused_${state.activeBudgetId}'),
                budgetName: name,
                onRetry: () => _reload(context),
              ),
            ),
          ),
          // Where Record again sits once the figures are back, so the
          // sections below glide by the height the figure adds.
          const _EmptySection(),
          // The bloc's figure (plain spending, bills left out), as the
          // engine's would be: the screen sums nothing.
          SpentTodayHeading.amount(
            spentToday: state.spentToday ?? 0,
            currency: currency,
          ),
          if (expenses.isEmpty)
            const _EmptySection()
          else
            TodayRows(
              expenses: expenses,
              currency: currency,
              onExpense: (t) => _openExpense(context, t, currency),
              onEarlier: (earlier) => HomeSheets.earlier(
                context,
                expenses: earlier,
                currency: currency,
                onExpense: (t) => _openExpense(context, t, currency),
              ),
            ),
          const PayLaterHomeRow(),
          const LoansHomeRows(),
        ],
        secondary: const [NotificationPrimingCard()],
      ),
    );
  }
}

/// Reloads Home; completes when the reload has finished, true when the
/// active budget's figures came back.
Future<bool> _reload(BuildContext context) async {
  final bloc = context.read<DashboardBloc>();
  final done = Completer<void>();
  bloc.add(DashboardRefresh(completion: done));
  await done.future;
  final state = bloc.state;
  return state is DashboardLoaded &&
      state.activeBudgetLimit != null &&
      state.activeSafeToSpend != null;
}

/// A section with nothing to show: holds the place a section has on the
/// running page (see [_DashboardContent._withoutFigures]).
class _EmptySection extends StatelessWidget {
  const _EmptySection();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

// ── Active budget not running today ────────────────────────────────────────

/// The active budget has not started or has ended. Before it starts:
/// its first day's figure (not for today), its line and what's coming
/// (the spec's "Preview the first day"). Once it has ended: how it went,
/// then the next period ready to start in one tap ("Same again"). Either
/// way, the budgets running today.
class _NotRunningContent extends StatefulWidget {
  final DashboardNotRunning state;

  const _NotRunningContent({super.key, required this.state});

  @override
  State<_NotRunningContent> createState() => _NotRunningContentState();
}

class _NotRunningContentState extends State<_NotRunningContent> {
  /// The ended period's last day, held in the title while it closes into
  /// the month (the spec's month close); null once the month shows.
  late final ValueNotifier<DateTime?> _heldDay = ValueNotifier(_held());

  DateTime? _held() {
    final s = widget.state;
    final e = s.safeToSpend;
    if (e.status != SafeToSpendStatus.periodEnded) return null;
    return EndedHomeEnding.playsDay(e, s.lastDay) ? e.endDate.dateOnly : null;
  }

  @override
  void dispose() {
    _heldDay.dispose();
    super.dispose();
  }

  /// The period that sets [state]'s unpaid bills aside now: the next
  /// period, when its plan links them.
  static String? _nextFor(DashboardNotRunning state) {
    final plan = state.nextPeriod;
    if (plan == null) return null;
    final ids = {for (final o in state.endedUnpaid) o.billId};
    return plan.links.keys.any(ids.contains) ? plan.budget.name : null;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final e = state.safeToSpend;
    final ended = e.status == SafeToSpendStatus.periodEnded;
    final plan = state.nextPeriod;
    final others = state.otherBudgetLimits;
    return _DashboardScroll(
      padding: _linePadding,
      primary: [
        ValueListenableBuilder<DateTime?>(
          valueListenable: _heldDay,
          builder: (context, held, _) => FadeSwap(
            swapKey: held,
            child: HomeTitleBar(
              budgetName: e.budgetName,
              budgetCount: others.length + 1,
              today: held ?? e.today,
              onOpen: () => ActiveBudgetSelector.open(context),
            ),
          ),
        ),
        if (ended) ...[
          // The ending leads Home until it is started or its days are
          // opened, then folds into one row (the spec); "Same again" as
          // built follows it.
          EndedHomeEnding(
            key: ValueKey('ended_${state.activeBudgetId}'),
            entity: e,
            lastDay: state.lastDay,
            unpaid: state.endedUnpaid,
            nextName: _nextFor(state),
            onMonth: () {
              if (mounted) _heldDay.value = null;
            },
            child: plan != null
                ? NextPeriodReady(ended: e, plan: plan, stops: state.nextStops)
                : NextPeriodFallback(ended: e),
          ),
        ] else ...[
          NotStartedHero(
            key: ValueKey('paused_${state.activeBudgetId}'),
            entity: e,
            stops: state.lineStops,
            onWorking: () => SafeToSpendWorkingSheet.show(context, e),
          ),
          if (others.isEmpty) NoBudgetTodayNotice(entity: e),
        ],
        RunningToday(limits: others),
      ],
      secondary: [
        if (!ended) ...[
          Builder(
            builder: (context) => ComingUpSection(
              entity: e,
              items: comingUpItems(
                e,
                state.lineStops,
                tabs: _DashboardContent._tabs(context),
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
                onLinkBills: _DashboardContent._linkFrom(context, e, item),
              ),
            ),
          ),
          LoansHomeRows(listed: _DashboardContent._loansListed(e)),
          StartTodayEnding(entity: e),
        ],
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

  /// The tablet layout (the spec's tablet Home), for a running budget. In
  /// an expanded window under 1.5× text ([AppWindow.listAndDetails]) the
  /// [primary] sections are the list and [pane] is beside it, in place of
  /// [secondary]. In a medium window [band] follows them in one column of
  /// [_bandMaxWidth]. At large text on a wide window, one column, as on a
  /// phone.
  final Widget Function(BuildContext context)? pane;
  final Widget? band;
  final HomeDetailsController? details;

  const _DashboardScroll({
    required this.primary,
    required this.secondary,
    this.padding = AppSpacing.pagePadding,
    this.glideToken,
    this.pinned,
    this.pane,
    this.band,
    this.details,
  });

  /// The Material "expanded" window width: tablets in landscape, large
  /// tablets and foldables open.
  static const double _twoColumnWidth = 840;
  static const double _twoColumnMaxWidth = 1120;

  /// A portrait tablet's one column, Tomorrow beside the working at its end.
  static const double _bandMaxWidth = 680;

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
                  // A paid row leaving Coming up moves what is under it.
                  : Glide(
                      token: (glideToken, ComingUpSection.closed.value),
                      child: w,
                    ),
            ),
      ],
    );
  }

  /// Which tablet layout applies; null: the phone's, or the two columns
  /// of a page without a pane.
  _Tablet? _tablet(BuildContext context) {
    if (widget.pane == null || widget.details == null) return null;
    final window = AppWindow.widthOf(context);
    if (window == WindowWidth.compact) return null;
    if (AppWindow.listAndDetails(context)) return _Tablet.split;
    if (window == WindowWidth.medium &&
        !AppWindow.largeText(context) &&
        widget.band != null) {
      return _Tablet.band;
    }
    return _Tablet.column;
  }

  @override
  Widget build(BuildContext context) {
    final pinned = widget.pinned;
    final tablet = _tablet(context);
    Widget list = _PinScope(
      anchor: _anchor,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ValueListenableBuilder<int>(
          valueListenable: ComingUpSection.closed,
          builder: (context, _, _) => _list(context, tablet),
        ),
      ),
    );
    if (pinned != null) {
      list = Stack(
        children: [
          list,
          Positioned(top: 0, left: 0, right: 0, child: pinned(_pinShown)),
        ],
      );
    }
    if (tablet != _Tablet.split) return list;
    return HomeSplit(
      controller: widget.details!,
      list: list,
      pane: widget.pane!(context),
    );
  }

  /// The sections inside the page's width, for [tablet].
  Widget _body(BuildContext context, _Tablet? tablet) {
    switch (tablet) {
      case _Tablet.split:
        // The list: today and what it depends on; the rest is the pane's.
        return HomePickBar(
          controller: widget.details!,
          child: _column(primary),
        );
      case _Tablet.band:
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: _DashboardScroll._bandMaxWidth,
            ),
            child: _column([...primary, widget.band!]),
          ),
        );
      case _Tablet.column:
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.contentMaxWidth,
            ),
            child: _column([...primary, ...secondary]),
          ),
        );
      case null:
        return LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns =
                constraints.maxWidth >= _DashboardScroll._twoColumnWidth;
            // The second column starts level with the first, without the
            // gap that separates it from the sections above on a phone.
            final side = secondary.skipWhile((w) => w is SizedBox).toList();
            return Center(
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
            );
          },
        );
    }
  }

  Widget _list(BuildContext context, _Tablet? tablet) {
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
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        children: [_body(context, tablet)],
      ),
    );
  }
}

/// The tablet layouts of a running budget's Home ([_DashboardScroll.pane]).
enum _Tablet { split, band, column }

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

// ── Empty / error ──────────────────────────────────────────────────────────

/// No active budget, or an archived one (the spec's "Set it up here"): the
/// figure leads, over the two questions that decide it, and one tap starts
/// the budget. With budgets running today the title bar switches to one,
/// and they are listed after.
class _NoBudgetState extends StatelessWidget {
  final DashboardEmpty state;

  const _NoBudgetState({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final others = state.otherBudgetLimits;
    return _DashboardScroll(
      padding: _linePadding,
      primary: [
        if (others.isNotEmpty)
          HomeTitleBar(
            budgetName: NotRunningCopy.noneActive,
            budgetCount: 0,
            today: state.today ?? DateTime.now(),
            onOpen: () => ActiveBudgetSelector.open(context),
            semanticsLabel: NotRunningCopy.noneActiveSpoken([
              for (final l in others) l.budgetName,
            ]),
          ),
        NoBudgetSetUp(
          state: state,
          onMoreOptions: () async {
            await context.pushUnique('/app/budgets/create');
            if (context.mounted) _refresh(context);
          },
        ),
      ],
      secondary: [
        RunningToday(
          limits: others,
          title: NotRunningCopy.useOne,
          withAside: false,
        ),
      ],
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
            title: context.l10n.homeLoadFailedTitle,
            message: context.l10n.homeLoadFailedMessage,
            onRetry: () => _refresh(context),
          ),
          TextButton(
            onPressed: () => setState(() => _showDetails = !_showDetails),
            child: Text(
              _showDetails
                  ? context.l10n.homeHideDetails
                  : context.l10n.homeShowDetails,
            ),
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

/// Home's budget switch, like changing tabs: the old budget's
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
