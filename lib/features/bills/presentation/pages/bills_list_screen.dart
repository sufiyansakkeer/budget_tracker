import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
  static const info = InfoContent(
    title: 'Bills & reminders',
    whatIsThis:
        'Payments you want to remember, such as rent, utilities or '
        'subscriptions. Link a bill to a budget and its amount is set aside '
        "from that budget until it's paid.",
    howIsItCalculated:
        'Bills are listed by when they are due against your active budget:\n'
        'Due by its end: unpaid bills due on or before the day it ends, '
        'overdue ones first. The line under the heading adds up what is set '
        "aside and what isn't, per currency.\n"
        'After it: unpaid bills due after it ends. A budget only sets aside '
        'what is due within its dates, so these are not set aside yet.\n'
        'Paid: bills marked paid.\n\n'
        'Each bill says in words whether it is set aside, linked or not '
        'linked.',
    additionalNotes:
        '• A bill due today is not overdue; it becomes overdue from the next '
        'day\n'
        '• Bills due within the next 7 days, and overdue ones, carry Mark '
        'paid. Paying a bill records it as an expense, like adding one: '
        'paid from the budget that set it aside, today\'s amount stays as '
        'it was unless you paid a different amount\n'
        '• Marking a recurring bill as paid moves its due date to the next '
        'occurrence\n'
        '• Right after a bill is marked paid or deleted, Undo puts it back '
        'as it was, and removes the expense the payment recorded\n'
        '• Reminders are optional per bill: a notification on the due date or '
        'a set number of days before. Notifications must be allowed on your '
        'device',
  );

  @override
  State<BillsListScreen> createState() => _BillsListScreenState();
}

class _BillsListScreenState extends State<BillsListScreen> {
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
    context.read<BillBloc>().add(const BillLoadAll());
    _loadBudgets();
    _subscriptions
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

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _searchController.dispose();
    _searchFocus.dispose();
    _fabCollapse.dispose();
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
              title: const Text('Bills'),
              actions: [InfoIcon(content: BillsListScreen.info)],
            ),
      body: BlocConsumer<BillBloc, BillState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status &&
            (curr.status == BillBlocStatus.success ||
                curr.status == BillBlocStatus.error) &&
            curr.message != null,
        listener: (context, state) {
          // Only surface messages while the list is visible (the error view
          // handles the empty-and-failed case itself).
          if (state.status == BillBlocStatus.error && state.allBills.isEmpty) {
            return;
          }
          // A payment (or any change) from the list lands as it does in the
          // bill's details.
          if (state.status == BillBlocStatus.success) AppHaptics.confirm();
          final bloc = context.read<BillBloc>();
          final messenger = ScaffoldMessenger.of(context);
          final undo = state.undo;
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
              title: "Couldn't load your bills",
              message:
                  'Your bills are still on this device. Try again in a '
                  'moment.',
              onRetry: () => context.read<BillBloc>().add(const BillRefresh()),
            );
          } else if (state.allBills.isEmpty) {
            child = EmptyState(
              key: const ValueKey('empty'),
              // A due date that comes round: Bills' own mark, not the
              // receipt Pay later's tabs use.
              icon: Icons.event_repeat_rounded,
              title: 'No bills yet',
              message:
                  'Add rent, utilities, subscriptions and other payments. '
                  'New bills are linked to your active budget, so they are '
                  "set aside before today's amount is worked out.",
              actionLabel: 'New bill',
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
              label: 'Add bill',
              tooltip: 'Add a new bill',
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
    final shown = state.filteredBills;
    final sections = _sections(shown, now);
    final query = state.searchQuery.trim();
    var index = 0;

    return RefreshIndicator(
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
                title: 'No matching bills',
                message: 'Nothing matches "$query".',
                actionLabel: 'Clear search',
                actionIcon: Icons.clear_all_rounded,
                onAction: _closeSearch,
              )
            else
              for (final section in sections)
                FadeSlideIn(
                  key: ValueKey('section_${section.id}'),
                  index: index++,
                  child: _section(context, section, now),
                ),
          ],
        ),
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
              label: 'New bill',
              icon: Icons.add_rounded,
              onPressed: () => context.pushUnique('/app/bills/add'),
            ),
          )
        else
          const SizedBox.shrink(),
        IconButton(
          key: const Key('billsSearchButton'),
          tooltip: 'Search bills',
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
        : '${shown.length} of $total ${total == 1 ? 'bill matches' : 'bills match'} '
              '“$query”'
              '${shown.isEmpty ? '' : ': $toPay to pay, $paid already paid'}';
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
            labelText: 'Search bills',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              key: const Key('billsSearchClose'),
              tooltip: 'Close search',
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

    final active = _active;
    final running =
        active != null && !active.isArchived && active.isActiveOn(today);
    if (!running) {
      final open = byDue(unpaid);
      return [
        if (open.isNotEmpty)
          _BillSection(
            id: 'unpaid',
            title: 'Unpaid',
            bills: open,
            summary: _totals(open, today),
            linkOf: (b) => _dueLink(b, today),
          ),
        if (paid.isNotEmpty)
          _BillSection(
            id: 'paid',
            title: 'Paid',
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
          title: 'Due by $endText',
          bills: dueSoon,
          summary: _totals(dueSoon, today),
          linkOf: (b) => _dueLink(b, today),
        ),
      if (after.isNotEmpty)
        _BillSection(
          id: 'after',
          title: 'After ${active.name}',
          bills: after,
          plain: allLinked
              ? 'Linked, but due after $endText, so not set aside yet.'
              : 'Due after $endText, so not set aside yet.',
          linkOf: (b) =>
              b.budgetId != null ? BillRowLink.linked : BillRowLink.notLinked,
        ),
      if (paidIn.isNotEmpty)
        _BillSection(
          id: 'paid',
          title: 'Paid in ${active.name}',
          bills: paidIn,
          linkOf: (_) => BillRowLink.linked,
          paid: true,
        ),
      if (paidBefore.isNotEmpty)
        _BillSection(
          id: 'paidBefore',
          title: paidIn.isEmpty ? 'Paid' : 'Paid before',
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
        ? 'not linked'
        : 'not set aside';
    return _Totals(
      parts: [
        if (held.isNotEmpty) (_sum(held), 'set aside'),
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

  Widget _section(BuildContext context, _BillSection section, DateTime now) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final meta = LineType.meta.copyWith(color: muted, fontSize: 14);
    final strong = TextStyle(color: ink, fontWeight: FontWeight.w700);
    final rows = section.paid && !_allPaid
        ? section.bills.take(_paidShown).toList()
        : section.bills;
    final totals = section.summary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          if (totals != null)
            Text.rich(
              TextSpan(
                children: [
                  for (final (i, (amount, word)) in totals.parts.indexed) ...[
                    if (i > 0) const TextSpan(text: ' · '),
                    TextSpan(text: amount, style: strong),
                    TextSpan(text: ' $word'),
                  ],
                  if (totals.overdue != null) ...[
                    const TextSpan(text: '\n'),
                    TextSpan(text: totals.overdue, style: strong),
                    const TextSpan(text: ' of it overdue'),
                  ],
                ],
              ),
              key: ValueKey('billsTotals_${section.id}'),
              semanticsLabel: CurrencyFormatter.forSpeech(
                [
                  for (final (amount, word) in totals.parts) '$amount $word',
                  if (totals.overdue != null) '${totals.overdue} of it overdue',
                ].join(', '),
              ),
              style: meta,
            ),
          if (section.plain != null) Text(section.plain!, style: meta),
          const SizedBox(height: AppSpacing.xs),
          for (final bill in rows)
            KeyedSubtree(
              key: ValueKey('bill_${bill.id}'),
              child: _row(context, bill, section.linkOf(bill), now),
            ),
          if (section.paid && section.bills.length > _paidShown)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: BillTextLink(
                key: const Key('billsShowAllPaid'),
                label: _allPaid
                    ? 'Show fewer'
                    : 'Show all ${section.bills.length} paid',
                onPressed: () => setState(() => _allPaid = !_allPaid),
              ),
            ),
        ],
      ),
    );
  }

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
    return BillListRow(
      bill: bill,
      link: link,
      now: now,
      selected: picking ? bill.id == _shownPickId : null,
      onTap: () => _openBill(bill.id),
      onPay: payable && !picking
          ? () => BillPaySheet.show(context, bill)
          : null,
    );
  }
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
      semanticsLabel: 'Loading bills',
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
