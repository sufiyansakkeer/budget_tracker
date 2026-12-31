import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/info_content.dart';
import '../../../../core/widgets/info_icon.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../domain/entities/bill_entity.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../widgets/bill_list_motion.dart';
import '../../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../pay/bill_pay_sheet.dart';
import '../widgets/bill_parts.dart';
import '../bloc/bill_bloc.dart';
import '../bloc/bill_event.dart';
import '../bloc/bill_state.dart';
import 'bill_payment_dialogs.dart';
import 'bill_widgets.dart';
import '../../../../core/widgets/app_fab.dart';
import '../../../../core/widgets/app_window.dart';
import '../../../../core/theme/line_tokens.dart';
import 'bill_details_screen.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../l10n/l10n.dart';

/// Bills & reminders as one list: overdue, due soon (the next
/// [BillVisuals.dueSoonDays] days), later and paid. Each group says how many
/// and what they add up to per currency, so amounts in different currencies
/// are never summed.
///
/// On a wide window (the spec's list and details): from 840 dp at under
/// 1.5× text the list is a 400 dp pane and the picked bill's details fill
/// the pane beside it; the first bill (overdue first) is picked on
/// arrival, and tapping a row picks it instead of opening a screen. Beside
/// the rail at other widths and text sizes there is one pane, and a tapped
/// row's details replace the list in it, with Back. On a phone a row opens
/// the bill's screen, as before.
class BillsListScreen extends StatefulWidget {
  /// Inside Plan, whose app bar heads it: no app bar of its own.
  final bool embedded;

  /// The details pane's own bloc; the app's by default.
  final BillBloc Function()? createDetailsBloc;

  const BillsListScreen({
    super.key,
    this.embedded = false,
    this.createDetailsBloc,
  });

  /// "Now", for what is overdue and due soon; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// What the bills list shows and how its groups and totals work. Shown
  /// from the list's own app bar, or from Plan's while the Bills tab is
  /// open (the list is embedded there without one).
  static InfoContent get info {
    final t = L10n.current;
    return InfoContent(
      title: t.billsInfoTitle,
      whatIsThis: t.billsInfoWhat,
      howIsItCalculated: t.billsInfoHow,
      additionalNotes: t.billsInfoNotes,
    );
  }

  @override
  State<BillsListScreen> createState() => _BillsListScreenState();
}

class _BillsListScreenState extends State<BillsListScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  /// Search replaces the tools row while it is open.
  bool _searching = false;

  /// Paid shows its first [_paidShown] bills until "Show all" is tapped.
  bool _allPaid = false;
  static const _paidShown = 5;

  /// Folds the add button to its icon while the list scrolls down.
  final AppFabCollapse _fabCollapse = AppFabCollapse();

  // ── Wide windows: the list and the picked bill's details ──────────────

  /// The bill the details pane shows; the first row when none is picked or
  /// the picked one is no longer listed.
  String? _pickedId;

  /// The row drawn as picked in this build (two panes only).
  String? _shownPickId;

  /// A bill the pane let go of (deleted) while the list may still show it:
  /// never picked again until it leaves the list.
  String? _goneId;

  /// While a tapped row's details replace the list in a single pane: Back
  /// (the system's too) takes this entry off the route and the list
  /// returns.
  LocalHistoryEntry? _detailsEntry;

  /// The list keeps its state (scroll, search) when the layout changes
  /// around it.
  final GlobalKey _listKey = GlobalKey(debugLabel: 'billsList');

  /// A row was tapped: a phone opens its screen; a wide window picks it.
  void _openBill(String id) {
    if (AppWindow.widthOf(context) == WindowWidth.compact) {
      context.pushUnique('/app/bills/$id');
      return;
    }
    setState(() => _pickedId = id);
    if (!AppWindow.listAndDetails(context)) _showDetailsAlone();
  }

  void _showDetailsAlone() {
    if (_detailsEntry != null) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    final entry = LocalHistoryEntry(
      onRemove: () {
        _detailsEntry = null;
        if (mounted) setState(() {});
      },
    );
    _detailsEntry = entry;
    route.addLocalHistoryEntry(entry);
  }

  /// Back from the details to the list.
  void _closeDetailsAlone() => _detailsEntry?.remove();

  /// The details pane let go of its bill (deleted, or gone).
  void _onDetailsClosed(String id) {
    setState(() {
      _pickedId = null;
      _goneId = id;
    });
    _closeDetailsAlone();
  }

  Map<String, BudgetEntity> _budgetsById = const {};
  BudgetEntity? _active;

  /// The budgets, and the day: Plan keeps the Bills tab alive off screen,
  /// so a new day must redraw what "today" decides (Overdue, Today, the
  /// sections and their order).
  final List<StreamSubscription<void>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _timeline = AnimationController(
      vsync: this,
      // The dwells are timing, not motion: they keep their length when
      // animations are turned off.
      animationBehavior: AnimationBehavior.preserve,
    )..addListener(_onTimeline);
    _travel = AnimationController(
      vsync: this,
      duration: BillTravelLayer.duration,
    );
    final bloc = context.read<BillBloc>();
    _listed = bloc.state.allBills;
    bloc.add(const BillLoadAll());
    _loadBudgets();
    _subscriptions
      ..add(bloc.stream.listen(_onBills))
      ..add(
        RefreshBuses.budgets.changes.listen((_) {
          if (mounted) _loadBudgets();
        }),
      )
      ..add(
        RefreshBuses.day.changes.listen((_) {
          if (!mounted) return;
          // A budget may have started or ended with the day.
          _loadBudgets();
          context.read<BillBloc>().add(const BillRefresh());
          // The bills may be unchanged (no new state): redraw on the
          // new day regardless.
          setState(() {});
        }),
      );
  }

  /// The bills the list was last given.
  List<BillEntity> _listed = const [];

  /// A bill that joins the list on screen (Undo after a delete) fades in at
  /// its place while the pieces it moves glide to theirs, as they do when a
  /// bill is paid. Told before the frame that lists it.
  void _onBills(BillState state) {
    final before = {for (final b in _listed) b.id};
    _listed = state.allBills;
    if (!mounted || before.isEmpty) return;
    if (state.allBills.every((b) => before.contains(b.id))) return;
    _board
      ..capture()
      ..arm(reduced: AppMotion.isReduced(context));
  }

  @override
  void dispose() {
    // Left before its ending finished: the notice (and its Undo) still
    // comes, on the messenger the ending kept.
    // (After the frame: the tree is locked while it is torn down.)
    if (_ending case final e? when !e.noticeShown) {
      e.noticeShown = true;
      scheduleMicrotask(() => _presentNotice(e));
    }
    for (final s in _subscriptions) {
      s.cancel();
    }
    _searchController.dispose();
    _searchFocus.dispose();
    _fabCollapse.dispose();
    _timeline.dispose();
    _travel.dispose();
    _movedFocus.dispose();
    super.dispose();
  }

  /// The budgets, for each bill's set-aside state, and the active one,
  /// whose end splits the list. A failure keeps what we had.
  Future<void> _loadBudgets() async {
    try {
      final useCase = getIt<ManageBudgetUseCase>();
      final budgets = await useCase.getAll();
      final active = await useCase.getActive();
      if (!mounted) return;
      setState(() {
        _budgetsById = {for (final b in budgets) b.id: b};
        _active = active;
      });
    } catch (e) {
      debugPrint('[error] Loading budgets for bills: $e');
    }
  }

  Future<void> _refresh() async {
    final bloc = context.read<BillBloc>();
    final done = bloc.stream
        .firstWhere(
          (s) =>
              s.status == BillBlocStatus.loaded ||
              s.status == BillBlocStatus.error,
        )
        .timeout(const Duration(seconds: 8), onTimeout: () => bloc.state);
    bloc.add(const BillRefresh());
    await done;
  }

  void _openSearch() {
    _settleAll();
    setState(() => _searching = true);
    _searchFocus.requestFocus();
  }

  void _closeSearch() {
    _searchController.clear();
    context.read<BillBloc>().add(const BillSearchChanged(''));
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(context.l10n.commonBills),
              actions: [InfoIcon(content: BillsListScreen.info)],
            ),
      body: BlocConsumer<BillBloc, BillState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status &&
            (curr.status == BillBlocStatus.success ||
                curr.status == BillBlocStatus.error) &&
            curr.message != null,
        listener: (context, state) {
          // A change that failed (an Undo, say) shows the data as it is.
          if (state.status == BillBlocStatus.error && _overrides.isNotEmpty) {
            _settleAll();
            setState(_overrides.clear);
          }
          // Only surface messages while the list is visible (the error view
          // handles the empty-and-failed case itself).
          if (state.status == BillBlocStatus.error && state.allBills.isEmpty) {
            return;
          }
          final bloc = context.read<BillBloc>();
          final messenger = ScaffoldMessenger.of(context);
          final undo = state.undo;
          // A bill paid from this list: the paid ending plays, and its
          // notice comes at the end of it.
          if (state.status == BillBlocStatus.success &&
              undo != null &&
              !undo.deleted &&
              undo.settled != null) {
            _startEnding(
              _PaidEnding(
                undo: undo,
                settled: undo.settled!,
                message: undo.notice == null
                    ? _paidMessage(undo.before.bill, undo.settled!.amount)
                    : state.message!,
                bloc: bloc,
                messenger: messenger,
              ),
            );
            bloc.add(const BillClearMessage());
            return;
          }
          // Any other change from the list lands as it does in the bill's
          // details.
          if (state.status == BillBlocStatus.success) AppHaptics.confirm();
          if (undo == null) {
            AppSnack.present(messenger, AppSnack.bar(state.message!));
          } else {
            BillPaymentDialogs.presentUndo(
              message: state.message!,
              bloc: bloc,
              undo: undo,
              messenger: messenger,
            );
          }
          bloc.add(const BillClearMessage());
        },
        builder: (context, state) {
          final Widget child;
          if (state.status == BillBlocStatus.loading &&
              state.allBills.isEmpty) {
            child = const _BillsSkeleton(key: ValueKey('loading'));
          } else if (state.status == BillBlocStatus.error &&
              state.allBills.isEmpty) {
            child = ErrorState(
              key: const ValueKey('error'),
              title: context.l10n.billsLoadFailedTitle,
              message: context.l10n.billsLoadFailedMessage,
              onRetry: () => context.read<BillBloc>().add(const BillRefresh()),
            );
          } else if (state.allBills.isEmpty) {
            child = EmptyState(
              key: const ValueKey('empty'),
              // A due date that comes round: Bills' own mark, not the
              // receipt Pay later's tabs use.
              icon: Icons.event_repeat_rounded,
              title: context.l10n.billsEmptyTitle,
              message: context.l10n.billsEmptyMessage,
              actionLabel: context.l10n.billsNewBill,
              actionIcon: Icons.add_rounded,
              onAction: () => context.pushUnique('/app/bills/add'),
              // Inside Plan the dock's + stays the one filled action.
            );
          } else {
            // One wrapper for every layout, so the switcher never runs
            // two of them (and the list's key) at once.
            child = KeyedSubtree(
              key: const ValueKey('panes'),
              child: _buildPanes(context, state),
            );
          }
          // The list's scrolling folds the add button.
          return _fabCollapse.listen(child: AppStateSwitcher(child: child));
        },
      ),
      // Inside Plan the dock's + is the screen's one filled action, so
      // "New bill" is an outline button at the top of the list instead.
      floatingActionButton: widget.embedded
          ? null
          : AppFab(
              heroTag: 'bills_fab',
              onPressed: () => context.pushUnique('/app/bills/add'),
              icon: Icons.add_rounded,
              label: context.l10n.billsAddBill,
              tooltip: context.l10n.billsAddBillTooltip,
              collapse: _fabCollapse,
            ),
    );
  }

  /// The list alone, the list beside the picked bill's details, or (in a
  /// single pane beside the rail) a tapped bill's details.
  Widget _buildPanes(BuildContext context, BillState state) {
    final window = AppWindow.widthOf(context);
    final twoPanes = AppWindow.listAndDetails(context);
    // Details alone make sense only in a single pane beside the rail.
    final alone = window != WindowWidth.compact && !twoPanes;
    if (!alone && _detailsEntry != null) {
      // The list is on screen again (turned, or text made smaller).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _closeDetailsAlone();
      });
    }

    if (alone && _detailsEntry != null && _pickedId != null) {
      _shownPickId = null;
      return Stack(
        children: [
          // Kept, out of sight, so the list comes back where it was.
          Offstage(
            child: TickerMode(enabled: false, child: _list(context, state)),
          ),
          _detailsPane(_pickedId!, onBack: _closeDetailsAlone),
        ],
      );
    }
    if (!twoPanes) {
      _shownPickId = null;
      return _list(context, state);
    }

    // The rows in the order the list draws them: overdue first.
    final now = BillsListScreen.clock();
    final shown = [
      for (final section in _sections(state.filteredBills, now))
        ...section.paid && !_allPaid
            ? section.bills.take(_paidShown)
            : section.bills,
    ];
    if (_goneId != null && !shown.any((b) => b.id == _goneId)) _goneId = null;
    String? pick;
    for (final b in shown) {
      if (b.id == _goneId) continue;
      pick ??= b.id;
      if (b.id == _pickedId) {
        pick = b.id;
        break;
      }
    }
    _shownPickId = pick;
    final width = MediaQuery.sizeOf(context).width;
    const listWidth = AppWindow.listPaneWidth;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: listWidth,
          child: AppPaneMedia(
            width: listWidth,
            atEnd: false,
            child: _list(context, state),
          ),
        ),
        ColoredBox(color: context.line.hair, child: const SizedBox(width: 1)),
        Expanded(
          child: AppPaneMedia(
            width: width - listWidth - 1,
            atStart: false,
            // Nothing listed (a search with no match): the pane stays
            // empty.
            child: pick == null ? const SizedBox.expand() : _detailsPane(pick),
          ),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, BillState state) =>
      KeyedSubtree(key: _listKey, child: _buildContent(context, state));

  /// The details of [id] in a pane, with their own bloc; Back when they
  /// replace the list.
  Widget _detailsPane(String id, {VoidCallback? onBack}) {
    return BlocProvider<BillBloc>(
      key: ValueKey(onBack == null ? 'billDetailsBeside' : 'billDetailsAlone'),
      create: (_) => (widget.createDetailsBloc ?? getIt.call<BillBloc>)(),
      child: BillDetailsScreen(
        billId: id,
        pane: BillDetailsPane(
          onBack: onBack,
          onClosed: () => _onDetailsClosed(id),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, BillState state) {
    final now = BillsListScreen.clock();
    final shown = _shownBills(state.filteredBills);
    final sections = _sections(shown, now);
    final query = state.searchQuery.trim();
    var index = 0;
    // Lifting off: the totals and sentences already say what the list will
    // be, while the rows stay where they are.
    final ending = _ending;
    final Map<String, _BillSection>? next = ending?.phase == _Phase.lifting
        ? {
            for (final s in _sections(
              _shownBills(state.filteredBills, settledFor: ending),
              now,
            ))
              s.id: s,
          }
        : null;
    // Sections enter once, with the list; later ones come in with the
    // pieces' own motion.
    final entrance = !_listShown;
    if (!_listShown) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _listShown = true);
    }

    final list = RefreshIndicator(
      key: const ValueKey('content'),
      onRefresh: _refresh,
      child: AppPageBody(
        padding: widget.embedded
            ? AppSpacing.pagePadding
            : AppSpacing.pagePaddingWithFab,
        builder: (context, padding) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: [
            AppFadeSwap(
              alignment: AlignmentDirectional.topStart,
              child: _searching
                  ? _searchField(context, state, shown, query)
                  : _tools(context),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (shown.isEmpty && query.isNotEmpty)
              EmptyState.compact(
                icon: Icons.search_off_rounded,
                title: context.l10n.billsNoMatchTitle,
                message: context.l10n.billsNoMatchMessage(query),
                actionLabel: context.l10n.billsClearSearch,
                actionIcon: Icons.clear_all_rounded,
                onAction: _closeSearch,
              )
            else
              for (final section in sections)
                FadeSlideIn(
                  key: ValueKey('section_${section.id}'),
                  index: index++,
                  animate: entrance,
                  child: _section(
                    context,
                    section,
                    now,
                    next: next?[section.id],
                  ),
                ),
          ],
        ),
      ),
    );
    final trip = _trip;
    return NotificationListener<ScrollStartNotification>(
      // A scroll of the person's own lands any ending at once.
      onNotification: (n) {
        if (n.dragDetails != null) _settleAll();
        return false;
      },
      child: Stack(
        children: [
          list,
          if (trip != null)
            Positioned.fill(
              child: BillTravelLayer(
                key: const Key('billsTravel'),
                board: _board,
                id: 'bill_${trip.bill.id}',
                from: trip.from,
                animation: _travel,
                child: BillListRow(
                  bill: trip.bill,
                  link: trip.link,
                  now: now,
                  paid: trip.paid,
                  onPay: trip.payable ? () {} : null,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// "New bill" and Search, above the list.
  Widget _tools(BuildContext context) {
    return Row(
      key: const ValueKey('billsTools'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (widget.embedded)
          // Flexible, so at large text its words wrap instead of pushing
          // Search off the edge.
          Flexible(
            child: LineOutlineButton(
              key: const Key('billsAddButton'),
              label: context.l10n.billsNewBill,
              icon: Icons.add_rounded,
              onPressed: () => context.pushUnique('/app/bills/add'),
            ),
          )
        else
          const SizedBox.shrink(),
        IconButton(
          key: const Key('billsSearchButton'),
          tooltip: context.l10n.billsSearch,
          icon: const Icon(Icons.search_rounded),
          onPressed: _openSearch,
        ),
      ],
    );
  }

  /// One underline field in place of the tools, and a spoken count.
  Widget _searchField(
    BuildContext context,
    BillState state,
    List<BillEntity> shown,
    String query,
  ) {
    final theme = Theme.of(context);
    final total = state.allBills.length;
    final toPay = shown.where((b) => !b.isPaid).length;
    final paid = shown.length - toPay;
    final count = query.isEmpty
        ? null
        : shown.isEmpty
        ? context.l10n.billsSearchCount(total, shown.length, query)
        : context.l10n.billsSearchCountSplit(
            total,
            shown.length,
            query,
            toPay,
            paid,
          );
    return Column(
      key: const ValueKey('billsSearch'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('billsSearchField'),
          controller: _searchController,
          focusNode: _searchFocus,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: context.l10n.billsSearch,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              key: const Key('billsSearchClose'),
              tooltip: context.l10n.billsCloseSearch,
              icon: const Icon(Icons.close_rounded),
              onPressed: _closeSearch,
            ),
          ),
          onChanged: (q) => context.read<BillBloc>().add(BillSearchChanged(q)),
        ),
        if (count != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Semantics(
              liveRegion: true,
              child: Text(
                count,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Due by the active budget's end (overdue first), after it, and paid;
  /// with no running active budget, unpaid then paid. Empty sections are
  /// left out.
  List<_BillSection> _sections(List<BillEntity> bills, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    List<BillEntity> byDue(Iterable<BillEntity> list) =>
        list.toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final unpaid = bills.where((b) => !b.isPaid);
    final paid = bills.where((b) => b.isPaid).toList()
      ..sort(
        (a, b) => (b.paidDate ?? b.dueDate).compareTo(a.paidDate ?? a.dueDate),
      );

    final t = L10n.current;
    final active = _active;
    final running =
        active != null && !active.isArchived && active.isActiveOn(today);
    if (!running) {
      final open = byDue(unpaid);
      return [
        if (open.isNotEmpty)
          _BillSection(
            id: 'unpaid',
            title: t.billsSectionUnpaid,
            bills: open,
            summary: _totals(open, today),
            linkOf: (b) => _dueLink(b, today),
          ),
        if (paid.isNotEmpty)
          _BillSection(
            id: 'paid',
            title: t.billsFilterPaid,
            bills: paid,
            linkOf: (_) => BillRowLink.linked,
            paid: true,
          ),
      ];
    }

    final end = DateTime(
      active.endDate.year,
      active.endDate.month,
      active.endDate.day,
    );
    final start = DateTime(
      active.startDate.year,
      active.startDate.month,
      active.startDate.day,
    );
    final endText = AppDates.day(end, now: today);
    bool dueBy(BillEntity b) =>
        !DateTime(b.dueDate.year, b.dueDate.month, b.dueDate.day).isAfter(end);
    final dueSoon = byDue(unpaid.where(dueBy));
    final after = byDue(unpaid.where((b) => !dueBy(b)));
    bool paidInPeriod(BillEntity b) {
      final d = b.paidDate;
      if (d == null) return false;
      final day = DateTime(d.year, d.month, d.day);
      return !day.isBefore(start) && !day.isAfter(end);
    }

    final paidIn = paid.where(paidInPeriod).toList();
    final paidBefore = paid.where((b) => !paidInPeriod(b)).toList();
    final allLinked = after.every((b) => b.budgetId != null);
    return [
      if (dueSoon.isNotEmpty)
        _BillSection(
          id: 'due',
          title: t.billsDueBy(endText),
          bills: dueSoon,
          summary: _totals(dueSoon, today),
          linkOf: (b) => _dueLink(b, today),
        ),
      if (after.isNotEmpty)
        _BillSection(
          id: 'after',
          title: t.billsAfterBudget(active.name),
          bills: after,
          plain: allLinked
              ? t.billsAfterLinked(endText)
              : t.billsAfterNotLinked(endText),
          linkOf: (b) =>
              b.budgetId != null ? BillRowLink.linked : BillRowLink.notLinked,
        ),
      if (paidIn.isNotEmpty)
        _BillSection(
          id: 'paid',
          title: t.billsPaidIn(active.name),
          bills: paidIn,
          linkOf: (_) => BillRowLink.linked,
          paid: true,
        ),
      if (paidBefore.isNotEmpty)
        _BillSection(
          id: 'paidBefore',
          title: paidIn.isEmpty ? t.billsFilterPaid : t.billsPaidBefore,
          bills: paidBefore,
          linkOf: (_) => BillRowLink.linked,
          paid: true,
        ),
    ];
  }

  static bool _isOverdue(BillEntity bill, DateTime today) =>
      !bill.isPaid && calendarDaysBetween(today, bill.dueDate) < 0;

  /// Whether [bill]'s own budget sets its current occurrence aside today.
  BillRowLink _dueLink(BillEntity bill, DateTime today) {
    final id = bill.budgetId;
    if (id == null) return BillRowLink.notLinked;
    return BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
          bill,
          _budgetsById[id],
          today,
        )
        ? BillRowLink.setAside
        : BillRowLink.notSetAside;
  }

  /// "**₹2,200** set aside · **₹1,048** not linked" and, under it, "**₹399**
  /// overdue": sums of the rows below, per currency, never added across
  /// currencies.
  _Totals _totals(List<BillEntity> bills, DateTime today) {
    final held = bills
        .where((b) => _dueLink(b, today) == BillRowLink.setAside)
        .toList();
    final open = bills
        .where((b) => _dueLink(b, today) != BillRowLink.setAside)
        .toList();
    final overdue = bills.where((b) => _isOverdue(b, today)).toList();
    final openWord = open.every((b) => b.budgetId == null)
        ? BillRowLink.notLinked.label
        : BillRowLink.notSetAside.label;
    return _Totals(
      parts: [
        if (held.isNotEmpty) (_sum(held), BillRowLink.setAside.label),
        if (open.isNotEmpty) (_sum(open), openWord),
      ],
      overdue: overdue.isEmpty ? null : _sum(overdue),
    );
  }

  static String _sum(List<BillEntity> bills) => [
    for (final MapEntry(key: code, value: amount)
        in BillVisuals.totalsByCurrency(bills).entries)
      AppMoney.format(amount, currency: code),
  ].join(' + ');

  Widget _section(
    BuildContext context,
    _BillSection section,
    DateTime now, {
    _BillSection? next,
  }) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final meta = LineType.meta.copyWith(color: muted, fontSize: 14);
    final strong = TextStyle(color: ink, fontWeight: FontWeight.w700);
    // Paid lists its first [_paidShown]; the rest unfold under them.
    final folds = section.paid && section.bills.length > _paidShown;
    final rows = folds
        ? section.bills.take(_paidShown).toList()
        : section.bills;
    final rest = folds && _allPaid
        ? section.bills.skip(_paidShown).toList()
        : const <BillEntity>[];
    // While an ending lifts off, the totals say what the list will be.
    final totals = next?.summary ?? section.summary;
    final overdue = next?.summary?.overdue ?? section.summary?.overdue;
    final plain = next?.plain ?? section.plain;
    final leaving = _ending?.leaving ?? const <String>{};
    Widget piece(String id, Widget child) => BillFlip(
      board: _board,
      id: id,
      leaving: leaving.contains(id),
      child: child,
    );
    Widget billRow(BillEntity bill) => KeyedSubtree(
      key: ValueKey('bill_${bill.id}'),
      child: piece(
        'bill_${bill.id}',
        _row(context, bill, section.linkOf(bill), now),
      ),
    );
    final id = section.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          piece(
            'h_$id',
            Semantics(
              header: true,
              child: Text(
                section.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
          ),
          if (totals != null && totals.parts.isNotEmpty)
            piece('tot_$id', _totalsLine(id, totals, meta, strong)),
          if (section.summary?.overdue != null)
            piece(
              'over_$id',
              Text.rich(
                TextSpan(
                  children: _boldIn(
                    context.l10n.billsOfItOverdue,
                    overdue!,
                    strong,
                  ),
                ),
                key: ValueKey('billsOverdue_$id'),
                semanticsLabel: CurrencyFormatter.forSpeech(
                  context.l10n.billsOfItOverdue(overdue),
                ),
                style: meta,
              ),
            ),
          if (plain != null)
            piece(
              'plain_$id',
              FadeSwap(
                swapKey: plain,
                child: Text(plain, style: meta),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          for (final bill in rows) billRow(bill),
          // "Show all N paid" unfolds the rest in place (200 ms, no
          // cascade) and "Show fewer" folds them away. Only the rest is in
          // the fold, so the paid ending's glides above it are untouched.
          if (folds)
            AppAnimatedSize(
              duration: AppMotion.standard,
              curve: AppMotion.lineOut,
              alignment: Alignment.topCenter,
              child: rest.isEmpty
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [for (final bill in rest) billRow(bill)],
                    ),
            ),
          if (folds)
            piece(
              'more_$id',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: BillTextLink(
                  key: const Key('billsShowAllPaid'),
                  label: _allPaid
                      ? context.l10n.billsShowFewer
                      : context.l10n.billsShowAllPaid(section.bills.length),
                  onPressed: () => setState(() => _allPaid = !_allPaid),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// "**₹2,200** set aside · **₹1,048** not linked": each amount rolls in
  /// place when it changes (a whole-figure roll when its length does).
  Widget _totalsLine(
    String id,
    _Totals totals,
    TextStyle meta,
    TextStyle strong,
  ) => Text.rich(
    TextSpan(
      children: [
        for (final (i, (amount, word)) in totals.parts.indexed) ...[
          if (i > 0) const TextSpan(text: ' · '),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            // The span scales the figure with the text once.
            child: MediaQuery.withNoTextScaling(
              child: RollingText(
                amount,
                key: ValueKey('billsTotal_${id}_$word'),
                style: meta.merge(strong),
              ),
            ),
          ),
          TextSpan(text: ' $word'),
        ],
      ],
    ),
    key: ValueKey('billsTotals_$id'),
    semanticsLabel: CurrencyFormatter.forSpeech(
      [
        for (final (amount, word) in totals.parts) '$amount $word',
      ].join(L10n.current.commonListSeparator),
    ),
    style: meta,
  );

  /// The pieces [sections] draw, by id, for what leaves in a change.
  Set<String> _pieceIds(List<_BillSection> sections) => {
    for (final s in sections) ...[
      'h_${s.id}',
      if (s.summary != null && s.summary!.parts.isNotEmpty) 'tot_${s.id}',
      if (s.summary?.overdue != null) 'over_${s.id}',
      if (s.plain != null) 'plain_${s.id}',
      for (final b in s.paid && !_allPaid ? s.bills.take(_paidShown) : s.bills)
        'bill_${b.id}',
      if (s.paid && s.bills.length > _paidShown) 'more_${s.id}',
    ],
  };

  Widget _row(
    BuildContext context,
    BillEntity bill,
    BillRowLink link,
    DateTime now,
  ) {
    // Mark paid only where it's next: overdue, or due within 7 days.
    final today = DateTime(now.year, now.month, now.day);
    final payable =
        !bill.isPaid &&
        calendarDaysBetween(today, bill.dueDate) < BillVisuals.dueSoonDays;
    // Beside the details, paying is the pane's: the rows only pick.
    final picking = _shownPickId != null;
    final ending = _ending;
    final moving = ending != null && ending.id == bill.id;
    return BillListRow(
      bill: bill,
      link: link,
      now: now,
      selected: picking ? bill.id == _shownPickId : null,
      // Ticked from the tick until it lands.
      paid:
          moving &&
              ending.phase.index >= _Phase.ticked.index &&
              ending.phase.index < _Phase.landed.index
          ? ending.paidLook
          : null,
      focusNode: moving || _backId == bill.id ? _movedFocus : null,
      onTap: () {
        _settleAll();
        _openBill(bill.id);
      },
      onPay: payable && !picking
          ? () {
              // Another payment lands the last one's ending first.
              _settleAll();
              BillPaySheet.show(context, bill);
            }
          : null,
    );
  }

  // ── The paid ending (the spec's bill-paid moment) ────────────────────
  //
  // After the pay sheet drops (MotionHold), the row is ticked where it
  // stands and held so the tick is read; the totals roll and what leaves
  // fades; then the row travels, lifted, to where the bill now belongs (a
  // monthly bill to its next date, a one-time bill into Paid) while the
  // rest glides; a monthly bill then becomes its next date; the notice
  // rises, the list scrolls only if the notice would cover the row, and
  // focus follows the bill. Undo sends it back the same way. Another Mark
  // paid, a scroll, a search or opening a bill lands everything at once;
  // nothing ever blocks a tap.

  /// The ending's beats, in ms after the tick (spec: 440 ms dwell, 160 ms
  /// fade of what leaves, 260 ms travel, 160 ms for the next date's words,
  /// focus 300 ms after the notice).
  static const int _dwellMs = 440;
  static const int _dwellReducedMs = 400;
  static const int _leaveMs = 160;
  static const int _travelMs = 260;
  static const int _becomeNextMs = 160;
  static const int _focusMs = 300;

  /// Undo: the row back first, then focus (240 ms after it lands).
  static const int _backFocusMs = 240;

  final BillFlipBoard _board = BillFlipBoard();
  late final AnimationController _timeline;
  late final AnimationController _travel;
  final FocusNode _movedFocus = FocusNode(debugLabel: 'billMoved');

  /// The beats in flight: each runs once the timeline passes its time.
  List<(int, VoidCallback)> _beats = const [];
  int _nextBeat = 0;

  _PaidEnding? _ending;

  /// The row travelling over the list, while it does.
  _Trip? _trip;

  /// A bill sent back by Undo, which focus follows.
  String? _backId;

  /// What a row shows ahead of the data, until the data catches up.
  final Map<String, _Override> _overrides = {};

  /// The scroll before the ending moved it, for Undo to go back to.
  ScrollPosition? _scrolled;
  double? _scrolledFrom;

  bool _listShown = false;

  /// [bills] as drawn now: the ending's bill where it was until it moves,
  /// rows shown ahead of the data, and with [settledFor] the list the
  /// ending leads to.
  List<BillEntity> _shownBills(
    List<BillEntity> bills, {
    _PaidEnding? settledFor,
  }) {
    final ending = _ending;
    return [
      for (final b in bills)
        if (settledFor != null && b.id == settledFor.id)
          settledFor.settled.bill
        else if (ending != null &&
            b.id == ending.id &&
            ending.phase.index < _Phase.moving.index)
          ending.before
        else
          _shownBill(b),
    ];
  }

  BillEntity _shownBill(BillEntity b) {
    final o = _overrides[b.id];
    if (o == null) return b;
    if (_sameOccurrence(b, o.stale)) return o.show;
    // The data has caught up (or changed elsewhere): it wins from now on.
    _overrides.remove(b.id);
    return b;
  }

  /// The same occurrence in the same state. A paid date is compared to the
  /// second: that is all the database keeps of it.
  static bool _sameOccurrence(BillEntity a, BillEntity b) =>
      a.isPaid == b.isPaid &&
      calendarDaysBetween(a.dueDate, b.dueDate) == 0 &&
      _toSecond(a.paidDate) == _toSecond(b.paidDate);

  static int? _toSecond(DateTime? d) =>
      d == null ? null : d.millisecondsSinceEpoch ~/ 1000;

  /// "Electricity paid, ₹1,850. " for a payment made without the sheet's
  /// preview: the amount recorded, which the sheet lets the person change.
  static String _paidMessage(BillEntity bill, double amount) =>
      L10n.current.billPaidHead(
        bill.title,
        AppMoney.format(amount, currency: bill.currency),
      );

  /// [words] with [figure] in bold where the sentence puts it.
  static List<InlineSpan> _boldIn(
    String Function(String figure) words,
    String figure,
    TextStyle bold,
  ) {
    const mark = '\u0000';
    final parts = words(mark).split(mark);
    return [
      if (parts.first.isNotEmpty) TextSpan(text: parts.first),
      TextSpan(text: figure, style: bold),
      if (parts.length > 1 && parts.last.isNotEmpty) TextSpan(text: parts.last),
    ];
  }

  void _startEnding(_PaidEnding e) {
    _settleAll();
    _backId = null;
    _ending = e;
    setState(() {});
    // Once the pay sheet has dropped.
    MotionHold.after(() {
      if (mounted && identical(_ending, e) && e.phase == _Phase.waiting) {
        _tick(e);
      }
    });
  }

  void _tick(_PaidEnding e) {
    final reduced = AppMotion.isReduced(context);
    unawaited(AppHaptics.confirm());
    setState(() => e.phase = _Phase.ticked);
    if (reduced) {
      // The tick at once, its dwell kept, then the list at its end.
      _play([
        (_dwellReducedMs, () => _land(e, reduced: true)),
        (_dwellReducedMs + 1, () => _notice(e)),
        (_dwellReducedMs + _focusMs, () => _focus(e)),
      ]);
      return;
    }
    final leaves = _leavingFor(e).isNotEmpty;
    final move = _dwellMs + (leaves ? _leaveMs : 0);
    final land = move + _travelMs;
    final notice = land + (e.repeats ? _becomeNextMs : 0);
    _play([
      (_dwellMs, () => _liftOff(e)),
      (move, () => _move(e)),
      (land, () => _land(e, reduced: false)),
      (notice, () => _notice(e)),
      (notice + _focusMs, () => _focus(e)),
    ]);
  }

  /// The pieces the ending's change takes away.
  Set<String> _leavingFor(_PaidEnding e) {
    final now = BillsListScreen.clock();
    final bills = context.read<BillBloc>().state.filteredBills;
    final before = _pieceIds(_sections(_shownBills(bills), now));
    final after = _pieceIds(_sections(_shownBills(bills, settledFor: e), now));
    return before.difference(after);
  }

  /// The totals roll and what leaves fades, where it is.
  void _liftOff(_PaidEnding e) => setState(
    () => e
      ..phase = _Phase.lifting
      ..leaving = _leavingFor(e),
  );

  /// The row travels to where the bill now belongs; the rest glides.
  void _move(_PaidEnding e) {
    final id = 'bill_${e.id}';
    _board.capture();
    final from = _board.capturedRectOf(id);
    _overrides[e.id] = _Override(show: e.settled.bill, stale: e.before);
    setState(() {
      e
        ..phase = _Phase.moving
        ..leaving = const {};
      _trip = from == null
          ? null
          : _Trip(
              bill: e.settled.bill,
              from: from,
              link: _linkAfter(e.settled.bill),
              paid: e.paidLook,
            );
    });
    _board.arm(reduced: false);
    if (from != null) {
      _board.hide(id);
      _travel.forward(from: 0);
    }
  }

  /// The link word a bill carries where it now sits.
  BillRowLink _linkAfter(BillEntity bill) {
    final now = BillsListScreen.clock();
    for (final s in _sections([bill], now)) {
      return s.linkOf(bill);
    }
    return BillRowLink.notLinked;
  }

  /// Landed: the row is itself again; a monthly bill becomes its next date
  /// (its words cross-fade).
  void _land(_PaidEnding e, {required bool reduced}) {
    _overrides[e.id] = _Override(show: e.settled.bill, stale: e.before);
    _board.show('bill_${e.id}');
    if (reduced) _board.settle();
    setState(() {
      e
        ..phase = _Phase.landed
        ..leaving = const {};
      _trip = null;
    });
  }

  void _notice(_PaidEnding e) {
    if (!e.noticeShown) _showNotice(e);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_ending, e)) _reveal(e);
    });
  }

  void _focus(_PaidEnding e) {
    if (!mounted || !identical(_ending, e)) return;
    e.phase = _Phase.done;
    if (_board.renderOf('bill_${e.id}') != null) _movedFocus.requestFocus();
  }

  void _showNotice(_PaidEnding e) {
    e.noticeShown = true;
    _presentNotice(e);
  }

  /// Uses nothing of this screen but [_undoEnding], which checks it is
  /// still mounted, so it can run once the screen has gone.
  void _presentNotice(_PaidEnding e) {
    if (!e.messenger.mounted) return;
    final settled = e.settled.bill;
    final now = BillsListScreen.clock();
    BillPaymentDialogs.presentUndo(
      message: e.message,
      bloc: e.bloc,
      undo: e.undo,
      messenger: e.messenger,
      asPayment: true,
      tail: settled.isPaid
          ? null
          : L10n.current.billNextDueSentence(_nextDay(settled.dueDate, now)),
      onUndone: () => _undoEnding(e),
    );
  }

  /// "Fri 15 Jan": a next date is weeks away, so its year goes without
  /// saying; further off it is said.
  static String _nextDay(DateTime day, DateTime now) =>
      calendarDaysBetween(now, day) < 300
      ? AppDates.weekdayMonth(day)
      : AppDates.weekday(day, now: now);

  /// Where the row landed must be seen above the notice: the list scrolls
  /// only as far as needed, to a section's top where it can ("Due by …"
  /// first, so the rolled totals stay in view), else a row's top.
  void _reveal(_PaidEnding e) {
    final row = _board.renderOf('bill_${e.id}');
    if (row == null || !row.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(row);
    if (viewport is! RenderViewportBase || !viewport.hasSize) return;
    final position = viewport.offset;
    if (position is! ScrollPosition || !position.hasContentDimensions) return;
    final top = viewport.localToGlobal(Offset.zero).dy;
    final bottom = top + viewport.size.height;
    final limit = bottom - _noticeRoom(e);
    final r = _board.layoutRectOf('bill_${e.id}');
    if (r == null) return;
    // Its words clear the notice; its 10 dp padding may sit under it.
    final need = r.bottom - 10 - limit;
    if (need <= 0) return;
    double at(Object id) {
      final rect = _board.layoutRectOf(id);
      return rect == null ? -1 : rect.top - top + position.pixels;
    }

    final cap = at('bill_${e.id}');
    bool fits(double q) => q >= position.pixels + need && q <= cap;
    final headings = [
      for (final id in [
        'h_due',
        'h_unpaid',
        'h_after',
        'h_paid',
        'h_paidBefore',
      ])
        at(id),
    ];
    final firstFit = headings.where((q) => q >= 0 && fits(q));
    final rows = [
      for (final entry in _shownBills(
        context.read<BillBloc>().state.filteredBills,
      ))
        at('bill_${entry.id}'),
    ].where((q) => q >= 0 && fits(q)).toList()..sort();
    final target = math.min(
      firstFit.isNotEmpty
          ? firstFit.first
          : rows.isNotEmpty
          ? rows.first
          : math.min(cap, position.pixels + need),
      position.maxScrollExtent,
    );
    if (target <= position.pixels + 0.5) return;
    _scrolled = position;
    _scrolledFrom ??= position.pixels;
    if (AppMotion.isReduced(context)) {
      position.jumpTo(target);
    } else {
      position.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: AppMotion.lineInOut,
      );
    }
  }

  /// How much of the list's foot the notice covers: its height (its words
  /// at their size beside Undo), the 19 dp under it, and a little air.
  double _noticeRoom(_PaidEnding e) {
    final width = MediaQuery.sizeOf(context).width;
    final words = TextPainter(
      text: TextSpan(
        text:
            '${e.message}₹0,000.00 ${L10n.current.lineLeftToday}. '
            '${L10n.current.billNextDueSentence('Wed 30 Dec')}',
        style: const TextStyle(
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(80, width - 24 - 20 - 8 - 72));
    final height = math.max(48.0, words.height) + 15;
    words.dispose();
    return 19 + height + 4;
  }

  /// Undo: the row goes back the same way, the list scrolls back if the
  /// ending moved it, and focus lands on the bill.
  void _undoEnding(_PaidEnding e) {
    if (!mounted) return;
    _settleAll();
    final reduced = AppMotion.isReduced(context);
    final position = _scrolled;
    final from = _scrolledFrom;
    _scrolled = null;
    _scrolledFrom = null;
    if (position != null && from != null && position.hasPixels) {
      if (reduced) {
        position.jumpTo(from);
      } else {
        position.animateTo(
          from,
          duration: const Duration(milliseconds: 220),
          curve: AppMotion.lineInOut,
        );
      }
    }
    final id = 'bill_${e.id}';
    _board.capture();
    final start = _board.capturedRectOf(id);
    _overrides[e.id] = _Override(show: e.before, stale: e.settled.bill);
    setState(() {
      _ending = null;
      _backId = e.id;
      _trip = start == null || reduced
          ? null
          : _Trip(
              bill: e.before,
              from: start,
              link: _linkAfter(e.before),
              payable:
                  calendarDaysBetween(
                    BillsListScreen.clock(),
                    e.before.dueDate,
                  ) <
                  BillVisuals.dueSoonDays,
            );
    });
    _board.arm(reduced: reduced);
    if (_trip != null) {
      _board.hide(id);
      _travel.forward(from: 0);
    }
    void landBack() {
      _board.show(id);
      if (_trip != null) setState(() => _trip = null);
    }

    _play([
      (reduced ? 0 : _travelMs, landBack),
      (
        (reduced ? 0 : _travelMs) + _backFocusMs,
        () {
          if (_backId == e.id && _board.renderOf(id) != null) {
            _movedFocus.requestFocus();
          }
        },
      ),
    ]);
  }

  void _play(List<(int, VoidCallback)> beats) {
    _beats = beats;
    _nextBeat = 0;
    _timeline.duration = Duration(milliseconds: math.max(1, beats.last.$1));
    _timeline.forward(from: 0);
    _onTimeline();
  }

  void _onTimeline() {
    final duration = _timeline.duration;
    if (duration == null) return;
    final ms = _timeline.value * duration.inMilliseconds;
    while (_nextBeat < _beats.length && _beats[_nextBeat].$1 <= ms + 0.5) {
      final run = _beats[_nextBeat++].$2;
      if (mounted) run();
    }
  }

  /// Everything in flight lands at once: the list at its end, the notice
  /// up if it wasn't yet.
  void _settleAll() {
    final running = _timeline.isAnimating || _trip != null;
    _timeline.stop();
    _beats = const [];
    _travel.stop();
    _board.settle();
    final e = _ending;
    if (e != null && e.phase != _Phase.done) {
      final wasWaiting = e.phase == _Phase.waiting;
      _overrides[e.id] = _Override(show: e.settled.bill, stale: e.before);
      e
        ..phase = _Phase.done
        ..leaving = const {};
      if (wasWaiting) unawaited(AppHaptics.confirm());
      if (!e.noticeShown) _showNotice(e);
      if (mounted) setState(() => _trip = null);
    } else if (running && mounted) {
      setState(() => _trip = null);
    }
  }
}

/// The steps of the paid ending.
enum _Phase { waiting, ticked, lifting, moving, landed, done }

/// One payment's ending on the list; see `_BillsListScreenState`.
class _PaidEnding {
  final BillUndo undo;
  final BillSettled settled;

  /// "Phone paid, ₹399. " (the notice's first words).
  final String message;
  final BillBloc bloc;
  final ScaffoldMessengerState messenger;

  _PaidEnding({
    required this.undo,
    required this.settled,
    required this.message,
    required this.bloc,
    required this.messenger,
  });

  _Phase phase = _Phase.waiting;
  Set<String> leaving = const {};
  bool noticeShown = false;

  BillEntity get before => undo.before.bill;
  String get id => before.id;

  /// A recurring bill moves on to its next date (and stays unpaid).
  bool get repeats => !settled.bill.isPaid;

  /// "Paid today · from December" while it is ticked; a one-time bill
  /// keeps the words its paid row has ("Paid today").
  BillRowPaid get paidLook {
    final now = BillsListScreen.clock();
    final day = settled.paidOn;
    final t = L10n.current;
    final when = calendarDaysBetween(now, day) == 0
        ? t.billPaidToday
        : t.billPaidDate(AppDates.weekday(day, now: now));
    final from = settled.budgetName;
    return BillRowPaid(
      repeats && before.budgetId != null && from != null
          ? t.billWhenFrom(when, from)
          : when,
    );
  }
}

/// A row travelling over the list.
class _Trip {
  final BillEntity bill;
  final Rect from;
  final BillRowLink link;
  final BillRowPaid? paid;
  final bool payable;

  const _Trip({
    required this.bill,
    required this.from,
    required this.link,
    this.paid,
    this.payable = false,
  });
}

/// A row shown as [show] while the data still says [stale].
class _Override {
  final BillEntity show;
  final BillEntity stale;

  const _Override({required this.show, required this.stale});
}

/// A section's totals line: each part an amount and its word, then the
/// overdue part.
class _Totals {
  final List<(String, String)> parts;
  final String? overdue;

  const _Totals({required this.parts, this.overdue});
}

/// One section of the bills list.
class _BillSection {
  final String id;
  final String title;
  final List<BillEntity> bills;

  /// The totals line under the title (sums of its rows).
  final _Totals? summary;

  /// One plain sentence under the title instead.
  final String? plain;

  /// The word each row carries.
  final BillRowLink Function(BillEntity) linkOf;

  /// Paid bills: collapsed after five.
  final bool paid;

  const _BillSection({
    required this.id,
    required this.title,
    required this.bills,
    required this.linkOf,
    this.summary,
    this.plain,
    this.paid = false,
  });
}

class _BillsSkeleton extends StatelessWidget {
  const _BillsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Shimmer(
      semanticsLabel: context.l10n.billsLoading,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSpacing.pagePadding,
        children: [
          const SkeletonBox(height: 48, radius: AppSpacing.radiusSm),
          const SizedBox(height: AppSpacing.lg),
          SkeletonText(style: theme.textTheme.titleMedium, width: 120),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < 3; i++)
            const SkeletonListTile(leadingSize: AppSizes.avatarSm),
        ],
      ),
    );
  }
}
