import 'dart:async';

import 'package:flutter/material.dart';

import '../../../loans/presentation/loan_access.dart';
import '../../../loans/domain/services/loan_ledger.dart';
import '../../../loans/domain/services/loan_budget_effect.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../start_next_period.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/usecases/manage_budget_usecase.dart';
import '../widgets/budget_list_items.dart';
import '../widgets/budget_visuals.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../l10n/l10n.dart';

/// Lists all budgets: "New budget" at the top,
/// then the budgets grouped by where they are in their period, each a row
/// with a bar at its own scale. Budgets are never added together, so there
/// is no total. Archived budgets wait behind a link.
class BudgetListScreen extends StatefulWidget {
  const BudgetListScreen({super.key});

  /// "Now" for periods and day counts; replaced in golden tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<BudgetListScreen> createState() => _BudgetListScreenState();
}

class _BudgetListScreenState extends State<BudgetListScreen> {
  late final ManageBudgetUseCase _manageBudget = getIt<ManageBudgetUseCase>();
  List<BudgetEntity>? _budgets;
  String? _activeBudgetId;
  List<LoanLedger> _loans = const [];

  /// "Archived budgets (N)" was opened.
  bool _showArchived = false;
  bool _loading = true;
  String? _error;
  StreamSubscription<void>? _refreshSubscription;
  StreamSubscription<void>? _budgetSwitchSubscription;
  StreamSubscription<void>? _loansSubscription;

  @override
  void initState() {
    super.initState();
    _load();
    _refreshSubscription = RefreshBuses.expenses.changes.listen((_) {
      if (mounted) _load(silent: true);
    });
    _budgetSwitchSubscription = RefreshBuses.budgets.changes.listen((_) {
      if (mounted) _load(silent: true);
    });
    _loansSubscription = RefreshBuses.loans.changes.listen((_) {
      if (mounted) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _refreshSubscription?.cancel();
    _budgetSwitchSubscription?.cancel();
    _loansSubscription?.cancel();
    super.dispose();
  }

  /// [silent] refreshes keep the current list on screen instead of flashing
  /// the skeleton.
  Future<void> _load({bool silent = false}) async {
    if (!silent || _budgets == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final budgets = await _manageBudget.getAll();
      final activeId = await _manageBudget.activeBudgetId();
      final loans = await LoanAccess.read();
      if (loans == null) throw StateError('Loans could not be read');
      if (!mounted) return;

      setState(() {
        _budgets = budgets;
        _loans = loans;
        _activeBudgetId = activeId;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('[error] Loading budgets: $e');
      if (!mounted) return;
      setState(() {
        _error = L10n.current.budgetListStillOnDevice;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.planAllBudgets)),
      body: SafeArea(
        bottom: false,
        child: AppStateSwitcher(child: _buildBody()),
      ),
    );
  }

  /// Ended and archived budgets show this many until "Show all".
  static const _pastRowCap = 5;

  /// Past groups the user opened in full.
  final Set<BudgetPhase> _showAll = {};

  Widget _buildBody() {
    if (_loading) {
      return Shimmer(
        key: const ValueKey('loading'),
        semanticsLabel: context.l10n.budgetLoading,
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: AppSpacing.pagePadding,
          children: const [
            SkeletonBox(height: 64, radius: AppSpacing.radiusLg),
            SizedBox(height: AppSpacing.md),
            SkeletonBox(height: 168, radius: AppSpacing.radiusLg),
            SizedBox(height: AppSpacing.smd),
            SkeletonBox(height: 168, radius: AppSpacing.radiusLg),
          ],
        ),
      );
    }
    if (_error != null) {
      return ErrorState(
        key: const ValueKey('error'),
        title: context.l10n.budgetListLoadFailed,
        message: _error!,
        onRetry: _load,
      );
    }

    final budgets = _budgets ?? const <BudgetEntity>[];
    if (budgets.isEmpty) {
      return EmptyState(
        key: const ValueKey('empty'),
        icon: Icons.account_balance_wallet_rounded,
        title: context.l10n.budgetListEmptyTitle,
        message: context.l10n.budgetListEmptyMessage,
        actionLabel: context.l10n.budgetFormCreate,
        actionIcon: Icons.add_rounded,
        onAction: () => context.pushUnique('/app/budgets/create'),
      );
    }

    final now = BudgetListScreen.clock();
    BudgetEntity? active;
    final groups = <BudgetPhase, List<BudgetEntity>>{};
    for (final b in budgets) {
      if (b.id == _activeBudgetId) active = b;
      groups.putIfAbsent(b.phaseOn(now), () => []).add(b);
    }
    // What runs or is to come reads in date order; what is over, newest
    // first, so last month's budget isn't under years of old ones.
    for (final MapEntry(key: phase, value: list) in groups.entries) {
      final past = phase == BudgetPhase.ended || phase == BudgetPhase.archived;
      list.sort(
        past
            ? (a, b) => b.endDate.compareTo(a.endDate)
            : (a, b) => a.startDate.compareTo(b.startDate),
      );
      // Blueprint: no raised card; the active budget leads its group.
      final i = list.indexWhere((b) => b.id == _activeBudgetId);
      if (i > 0) list.insert(0, list.removeAt(i));
    }

    // The latest to end, which "Start new budget period" carries on from;
    // offered only while nothing carries on from it yet.
    final ended = groups[BudgetPhase.ended];
    final latest = ended == null || ended.isEmpty
        ? null
        : ended.reduce((a, b) => b.endDate.isAfter(a.endDate) ? b : a);
    final lastEnded =
        latest == null || StartNextPeriod.carriedOnBy(latest, budgets) != null
        ? null
        : latest;
    final order = [
      (BudgetPhase.running, context.l10n.budgetListRunningToday, null),
      (BudgetPhase.upcoming, context.l10n.budgetListStartingLater, null),
      (BudgetPhase.ended, context.l10n.budgetListEnded, null),
    ];
    final archived = groups[BudgetPhase.archived] ?? const [];

    var index = 0;
    return RefreshIndicator(
      key: const ValueKey('list'),
      onRefresh: () => _load(silent: true),
      child: AppPageBody(
        builder: (context, padding) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: LineOutlineButton(
                key: const Key('budgetsNewBudget'),
                label: context.l10n.budgetFormNewTitle,
                icon: Icons.add_rounded,
                semanticLabel: context.l10n.budgetCreateNewSpoken,
                onPressed: () => context.pushUnique('/app/budgets/create'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (active != null && active.phaseOn(now) == BudgetPhase.ended) ...[
              FadeSlideIn(
                index: index++,
                child: EndedBudgetNotice(
                  budget: active,
                  isActive: true,
                  carriedOnBy: StartNextPeriod.carriedOnBy(active, budgets),
                  now: now,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            for (final (phase, title, _) in order)
              if (groups[phase] case final list? when list.isNotEmpty) ...[
                FadeSlideIn(
                  index: index++,
                  child: _group(phase, title, list, now, lastEnded),
                ),
                const SizedBox(height: 28),
              ],
            // "Archived budgets (N)" opens into the group in place: the
            // space unfolds over the rows, which don't cascade.
            if (archived.isNotEmpty)
              _unfold(
                _showArchived
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _group(
                            BudgetPhase.archived,
                            context.l10n.budgetArchivedLabel,
                            archived,
                            now,
                            lastEnded,
                          ),
                          const SizedBox(height: 28),
                        ],
                      )
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: LineTextLink(
                          key: const Key('budgetsShowArchived'),
                          label: context.l10n.budgetListArchivedCount(
                            archived.length,
                          ),
                          onTap: () => setState(() => _showArchived = true),
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  /// Opens a part of the list in place: the space unfolds over 200 ms on
  /// [AppMotion.lineOut] and the rows are revealed as it does, all at
  /// once. At once with reduced motion.
  static Widget _unfold(Widget child) => AppAnimatedSize(
    duration: AppMotion.standard,
    curve: AppMotion.lineOut,
    alignment: Alignment.topCenter,
    child: child,
  );

  /// One group: its title, its rows and, for a long past group, the first
  /// five with "Show all N", which unfolds into the rest.
  Widget _group(
    BudgetPhase phase,
    String title,
    List<BudgetEntity> list,
    DateTime now,
    BudgetEntity? lastEnded,
  ) {
    final line = context.line;
    final capped =
        (phase == BudgetPhase.ended || phase == BudgetPhase.archived) &&
        list.length > _pastRowCap;
    Widget row(int i, BudgetEntity budget) => DecoratedBox(
      decoration: BoxDecoration(
        border: i == 0 ? null : Border(top: BorderSide(color: line.hair)),
      ),
      child: BudgetRow(
        budget: budget,
        now: now,
        isActive: budget.id == _activeBudgetId,
        loanEffect: LoanBudgetEffect.cash(
          _loans,
          budgetId: budget.id,
          currency: budget.currency,
          start: budget.startDate,
          end: budget.endDate,
        ),
        onTap: () => context.pushUnique('/app/budgets/${budget.id}'),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              height: 1.25,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 4),
        for (final (i, budget)
            in (capped ? list.take(_pastRowCap) : list).indexed)
          row(i, budget),
        if (capped)
          _unfold(
            _showAll.contains(phase)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, budget) in list.indexed.skip(_pastRowCap))
                        row(i, budget),
                    ],
                  )
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: LineTextLink(
                      key: ValueKey('budgetsShowAll_${phase.name}'),
                      label: context.l10n.budgetListShowAll(list.length),
                      onTap: () => setState(() => _showAll.add(phase)),
                    ),
                  ),
          ),
        if (phase == BudgetPhase.ended && lastEnded != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: LineOutlineButton(
                key: const Key('budgetsStartNext'),
                label: _startNextLabel(lastEnded, now),
                icon: Icons.add_rounded,
                onPressed: () => StartNextPeriod.open(context, lastEnded.id),
              ),
            ),
          ),
      ],
    );
  }

  /// "Start December from November" when the next period is a calendar
  /// month; otherwise "Start new budget period".
  static String _startNextLabel(BudgetEntity ended, DateTime now) {
    final next = StartNextPeriod.datesFor(ended, now);
    final wholeMonth =
        next.passed == null &&
        next.start.day == 1 &&
        next.end.month == next.start.month &&
        next.end.add(const Duration(days: 1)).month != next.start.month;
    return wholeMonth
        ? L10n.current.budgetStartMonthFrom(
            PlanCopy.month(next.start),
            ended.name,
          )
        : L10n.current.planStartNewPeriod;
  }
}
