import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../../../core/widgets/recorded_note.dart';
import '../../../plan/presentation/plan_copy.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_colors_extension.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../loans/presentation/loan_access.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../bills/domain/entities/bill_failure.dart';
import '../../../bills/domain/usecases/get_bills_usecase.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/entities/expense_failure.dart';
import '../../../expenses/domain/usecases/get_expenses_usecase.dart';
import '../budget_form/budget_draft_preview.dart';
import '../../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../domain/entities/budget_error.dart';
import '../../domain/entities/monthly_statistics_entity.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/repository/budget_repository.dart';
import '../../domain/usecases/manage_budget_usecase.dart';
import '../../../expenses/presentation/quick_add/quick_add_sheet.dart';
import '../../../dashboard/presentation/widgets/free_to_spend_summary.dart';
import '../widgets/active_budget_selector.dart';
import '../widgets/budget_period_view.dart';
import '../widgets/budget_tab_title.dart';
import '../widgets/change_target_sheet.dart';
import '../widgets/days_left_section.dart';
import '../widgets/delete_budget_dialog.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../widgets/budget_visuals.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_fab.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/constants/app_copy.dart';
import '../../../plan/presentation/plan_tab.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../widgets/budget_known_view.dart';
import '../widgets/budget_not_running_view.dart';
import '../widgets/start_period_sheet.dart';
import '../start_next_period.dart';
import '../../../../l10n/l10n.dart';

/// Entry point for a selected budget: what is left on one surface (bar
/// with a tick for today, the period, spent, spent today, expenses), then
/// what it sets aside from Today's Safe Spending, then what the budget means
/// for the rest of the app. Actions: edit, set active, archive, duplicate
/// and delete; "Add expense" only on the active budget, since that is where
/// quick add records, and "Make active" on any other running one. A budget
/// that has ended or hasn't started reads in the same grammar (the closed
/// or dashed track), and "Start new budget period" asks when the new
/// period starts (the spec, Plan → Budget).
class BudgetDetailsScreen extends StatefulWidget {
  final String budgetId;

  /// The Budget tab's root, showing the active budget: nothing to go back
  /// to, switch and all-budgets actions, and no add button (the bar's +
  /// adds). A delete stays on the tab, which follows the next active budget.
  final bool asTab;

  const BudgetDetailsScreen({
    super.key,
    required this.budgetId,
    this.asTab = false,
  });

  /// "Now" for the period and day counts; replaced in golden tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<BudgetDetailsScreen> createState() => _BudgetDetailsScreenState();
}

class _BudgetDetailsScreenState extends State<BudgetDetailsScreen> {
  late final ManageBudgetUseCase _manageBudget = getIt<ManageBudgetUseCase>();
  late final BudgetRepository _budgetRepository = getIt<BudgetRepository>();

  BudgetEntity? _budget;
  MonthlyStatisticsEntity _stats = MonthlyStatisticsEntity.empty;

  /// The engine's result for this budget, for what it sets aside; null when
  /// it couldn't be worked out.
  SafeToSpendEntity? _safeToSpend;

  /// The Budget tab's other budgets, with their figures.
  List<OtherBudget> _others = const [];
  bool _isActive = false;

  /// The active budget's name, for "Not your active budget"; null when this
  /// one is active or none is.
  String? _activeName;

  /// The active budget when it is another one.
  BudgetEntity? _activeOther;

  /// For an ended budget, the budget that already carries on from it
  /// ([StartNextPeriod.carriedOnBy]): Start gives way to a line about it.
  BudgetEntity? _carriedOnBy;
  bool _loading = true;
  bool _busy = false;

  /// Folds the button to its icon while the details scroll down.
  final AppFabCollapse _fabCollapse = AppFabCollapse();
  String? _error;

  /// Everything its figures depend on: expenses, budgets, bills (what is
  /// set aside) and the day (Plan keeps the Budget tab alive off screen).
  final List<StreamSubscription<void>> _subscriptions = [];

  /// Try again on a budget whose figures can't be worked out is running.
  bool _retrying = false;

  /// When the last Try again still found no figures; null before any.
  DateTime? _triedAt;

  /// Set while a delete runs: the delete notifies the buses, and reloading a
  /// budget that no longer exists would flash "Budget not found" during the
  /// pop animation. A failed delete clears it, so the screen stays live.
  bool _deleting = false;

  /// Set while the target sheet leaves after a saved change: the new
  /// figures are read meanwhile and shown once it has gone, so what moves
  /// is seen. Only ever set while that sheet is there, which completes it
  /// however it goes.
  Completer<void>? _sheetLeaving;
  Timer? _sheetGone;

  /// The saved change's notice, waiting for the page to have shown it.
  Timer? _noticeDue;
  VoidCallback? _notice;

  final GlobalKey _daysLeft = GlobalKey();

  @override
  void initState() {
    super.initState();
    _load();
    for (final bus in [
      RefreshBuses.expenses,
      RefreshBuses.budgets,
      RefreshBuses.bills,
      RefreshBuses.day,
    ]) {
      _subscriptions.add(
        bus.changes.listen((_) {
          if (mounted && !_deleting) _load(silent: true);
        }),
      );
    }
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _fabCollapse.dispose();
    _sheetGone?.cancel();
    _showHeld();
    _noticeDue?.cancel();
    // Left before the notice: it still says the change was saved.
    if (_notice case final notice?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => notice());
    }
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent || _budget == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final activeId = await _manageBudget.activeBudgetId();
      final budget = await _manageBudget.getById(widget.budgetId);
      final stats = budget == null
          ? MonthlyStatisticsEntity.empty
          : await _budgetRepository.getBudgetStatistics(
              budget.id,
              referenceDate: DateTime.now(),
            );
      final safeToSpend = budget == null
          ? null
          : await _readSafeToSpend(budget.id);
      final others = budget != null
          ? await _readOthers(budget.id)
          : const <OtherBudget>[];
      final activeOther = activeId == null || activeId == budget?.id
          ? null
          : await _manageBudget.getById(activeId);
      final activeName = activeOther?.name;
      final carriedOnBy = budget == null
          ? null
          : await _readCarriedOnBy(budget);
      await _sheetLeaving?.future;
      if (!mounted) return;
      setState(() {
        _carriedOnBy = carriedOnBy;
        _budget = budget;
        _stats = stats;
        _safeToSpend = safeToSpend;
        _others = others;
        _isActive = budget != null && budget.id == activeId;
        _activeName = activeName;
        _activeOther = activeOther;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('[error] Loading budget ${widget.budgetId}: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = L10n.current.budgetStillOnDevice;
      });
    }
  }

  /// Try again (the spec): the link says "Trying again…" at once; when the
  /// figures still can't be worked out, one line says when it tried.
  Future<void> _retryFigures() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    await _load(silent: true);
    if (!mounted) return;
    setState(() {
      _retrying = false;
      _triedAt = _safeToSpend == null ? BudgetDetailsScreen.clock() : null;
    });
  }

  /// Best effort: the budgets other than [activeId] that are running or
  /// still to come, each with its figures today.
  Future<List<OtherBudget>> _readOthers(String activeId) async {
    try {
      final now = BudgetDetailsScreen.clock();
      final today = DateTime(now.year, now.month, now.day);
      final all = await _manageBudget.getAll();
      final others = [
        for (final b in all)
          if (b.id != activeId && !b.isArchived && !b.endDate.isBefore(today))
            b,
      ]..sort((a, b) => a.startDate.compareTo(b.startDate));
      if (others.isEmpty) return const [];
      final figures = getIt.isRegistered<GetSafeToSpendUseCase>()
          ? await getIt<GetSafeToSpendUseCase>().callForBudgets(
              others,
              referenceDate: now,
              allBudgets: all,
            )
          : const <String, SafeToSpendEntity>{};
      return [for (final b in others) (b, figures[b.id])];
    } catch (e) {
      debugPrint('[error] Reading the other budgets: $e');
      return const [];
    }
  }

  /// Best effort: the budget that carries on from [budget] once it has
  /// ended; null while it runs or when the budgets can't be read.
  Future<BudgetEntity?> _readCarriedOnBy(BudgetEntity budget) async {
    if (budget.isArchived ||
        budget.phaseOn(BudgetDetailsScreen.clock()) != BudgetPhase.ended) {
      return null;
    }
    try {
      return StartNextPeriod.carriedOnBy(budget, await _manageBudget.getAll());
    } catch (e) {
      debugPrint('[error] Finding what carries on from a budget: $e');
      return null;
    }
  }

  /// Best effort: without it the "Set aside" group shows the budget's own
  /// amounts and leaves bills out.
  Future<SafeToSpendEntity?> _readSafeToSpend(String budgetId) async {
    if (!getIt.isRegistered<GetSafeToSpendUseCase>()) return null;
    try {
      final result = await getIt<GetSafeToSpendUseCase>()(
        budgetId: budgetId,
        referenceDate: BudgetDetailsScreen.clock(),
      );
      if (result case BudgetSuccess(:final data)) return data;
    } catch (e) {
      debugPrint('[error] Working out what budget $budgetId sets aside: $e');
    }
    return null;
  }

  /// The other budgets, the most recently started first (the repository's
  /// order).
  List<BudgetEntity> _othersNewestFirst(List<BudgetEntity> all) => [
    for (final b in all)
      if (b.id != widget.budgetId) b,
  ]..sort((a, b) => b.startDate.compareTo(a.startDate));

  /// Another budget in use that runs today, to switch to on archiving.
  BudgetEntity? _runningOther(List<BudgetEntity> all) {
    final now = BudgetDetailsScreen.clock();
    for (final b in _othersNewestFirst(all)) {
      if (!b.isArchived && b.isActiveOn(now)) return b;
    }
    return null;
  }

  /// Which budget becomes active once this one is deleted, as
  /// `BudgetRepositoryImpl.getActiveBudgetId` picks it: one in use running
  /// today, else the latest started in use, else the latest started.
  BudgetEntity? _successorIfDeleted(List<BudgetEntity> all) {
    final others = _othersNewestFirst(all);
    final inUse = others.where((b) => !b.isArchived).toList();
    final candidates = inUse.isEmpty ? others : inUse;
    if (candidates.isEmpty) return null;
    final now = BudgetDetailsScreen.clock();
    return candidates.firstWhere(
      (b) => b.isActiveOn(now),
      orElse: () => candidates.first,
    );
  }

  void _notify(String message) {
    AppSnack.show(context, message);
  }

  /// Runs one of the budget's actions; [failed] names what didn't happen.
  Future<void> _run(
    Future<void> Function() action, {
    required String failed,
  }) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      debugPrint('[error] $failed: $e');
      if (mounted) _notify(L10n.current.budgetFailedTryAgain(failed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setActive() => _run(() async {
    await _manageBudget.setActive(widget.budgetId);
    RefreshBuses.budgets.notifyChanged();
    AppHaptics.confirm();
    if (!mounted) return;
    setState(() => _isActive = true);
    _notify(
      L10n.current.budgetNowActive(_budget?.name ?? L10n.current.commonBudget),
    );
  }, failed: L10n.current.budgetActivateFailed);

  /// Bills linked to this budget, for the archive and delete confirmations.
  /// Best effort: on failure the dialogs just don't mention bills.
  Future<List<BillEntity>> _linkedBills() async {
    try {
      final result = await getIt<GetBillsUseCase>()();
      if (result case BillSuccess(:final data)) {
        return data.where((b) => b.budgetId == widget.budgetId).toList();
      }
    } catch (e) {
      debugPrint('[error] Loading bills linked to a budget: $e');
    }
    return const [];
  }

  Future<void> _archive() async {
    // Archiving stops the budget setting its bills aside, and the active
    // budget stays active (Home loses its daily figure), so ask first in
    // either case; otherwise archive straight away, with Undo.
    final unpaid = (await _linkedBills()).where((b) => !b.isPaid).length;
    final billsLine = unpaid == 0
        ? ''
        : ' ${L10n.current.budgetArchiveBillsLine(unpaid)}';
    if (!mounted) return;
    BudgetEntity? switchTo;
    if (_isActive) {
      try {
        switchTo = _runningOther(await _manageBudget.getAll());
      } catch (e) {
        // Then only plain Archive is offered.
        debugPrint('[error] Loading budgets to switch to: $e');
      }
      if (!mounted) return;
      final choice = await AppDialog.show<_ArchiveChoice>(
        context: context,
        builder: (context) => _ArchiveActiveDialog(
          name: _budget!.name,
          billsLine: billsLine,
          switchTo: switchTo?.name,
        ),
      );
      if (choice == null || !mounted) return;
      if (choice == _ArchiveChoice.archive) switchTo = null;
    } else if (unpaid > 0) {
      final confirmed = await ConfirmationDialog.show(
        context: context,
        title: context.l10n.budgetArchiveTitle,
        message:
            '${context.l10n.budgetArchiveMessage('${_budget?.name}')}'
            '$billsLine',
        confirmLabel: context.l10n.budgetArchive,
      );
      if (!confirmed || !mounted) return;
    }
    final next = switchTo;
    await _run(() async {
      await _manageBudget.archive(widget.budgetId, archived: true);
      if (next != null) await _manageBudget.setActive(next.id);
      RefreshBuses.budgets.notifyChanged();
      AppHaptics.confirm();
      if (!mounted) return;
      setState(() {
        _budget = _budget?.copyWith(isArchived: true);
        if (next != null) _isActive = false;
      });
      _offerUndoArchive(
        next == null
            ? L10n.current.budgetArchived
            : L10n.current.budgetArchivedSwitched(next.name),
        switchedAway: next != null,
      );
    }, failed: L10n.current.budgetArchiveFailed);
  }

  /// [message] with Undo, which restores the budget and, when archiving
  /// switched away from it, makes it active again. Outlives the screen, so
  /// it holds what it needs.
  void _offerUndoArchive(String message, {required bool switchedAway}) {
    final manageBudget = _manageBudget;
    final id = widget.budgetId;
    final name = _budget?.name;
    final messenger = ScaffoldMessenger.of(context);
    AppSnack.showOn(
      messenger,
      message,
      actionLabel: L10n.current.commonUndo,
      onAction: () async {
        String done;
        try {
          await manageBudget.archive(id, archived: false);
          if (switchedAway) await manageBudget.setActive(id);
          RefreshBuses.budgets.notifyChanged();
          done = L10n.current.budgetUnarchived(
            name ?? L10n.current.commonBudget,
          );
        } catch (e) {
          debugPrint('[error] Undoing an archive: $e');
          done = L10n.current.budgetFailedTryAgain(
            L10n.current.budgetUnarchiveFailed,
          );
        }
        AppSnack.showOn(messenger, done);
      },
    );
  }

  Future<void> _restore() => _run(() async {
    await _manageBudget.archive(widget.budgetId, archived: false);
    RefreshBuses.budgets.notifyChanged();
    if (!mounted) return;
    setState(() => _budget = _budget?.copyWith(isArchived: false));
    _notify(
      L10n.current.budgetUnarchived(_budget?.name ?? L10n.current.commonBudget),
    );
  }, failed: L10n.current.budgetUnarchiveFailed);

  Future<void> _duplicate() async {
    final budget = _budget!;
    final name = await AppDialog.show<String>(
      context: context,
      builder: (context) => _DuplicateBudgetDialog(
        initialName: context.l10n.budgetCopyName(budget.name),
        dates: AppDates.range(budget.startDate, budget.endDate),
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    await _run(() async {
      final copy = await _manageBudget.duplicate(
        widget.budgetId,
        newName: name,
      );
      RefreshBuses.budgets.notifyChanged();
      if (!mounted) return;
      _notify(L10n.current.budgetCreatedNamed(name));
      context.pushUnique('/app/budgets/${copy.id}');
    }, failed: L10n.current.budgetDuplicateFailed);
  }

  /// Purchases on Pay later tabs inside this budget, for the delete
  /// confirmation. Null when they can't be counted: the dialog then just
  /// doesn't mention them.
  Future<int?> _tabPurchases() async {
    try {
      return await _manageBudget.tabPurchasesIn(widget.budgetId);
    } catch (e) {
      debugPrint('[error] Counting Pay later purchases in a budget: $e');
      return null;
    }
  }

  /// Loan movements in this budget, and the loans it keeps money aside for,
  /// for the delete confirmation: the loans stay. Null when they can't be
  /// counted.
  Future<({int movements, int setAside})?> _loansHere() async {
    try {
      return await _manageBudget.loansIn(widget.budgetId);
    } catch (e) {
      debugPrint('[error] Counting loan movements in a budget: $e');
      return null;
    }
  }

  static String _tabsLine(int count) =>
      L10n.current.budgetDeleteTabsLine(count);

  Future<void> _delete() async {
    final linked = (await _linkedBills()).length;
    final tabPurchases = await _tabPurchases();
    final loans = await _loansHere();
    if (!mounted) return;
    final lines = [
      if (linked > 0) L10n.current.budgetDeleteBillsLine(linked),
      if ((tabPurchases ?? 0) > 0) _tabsLine(tabPurchases!),
      if (loans case (:final movements, :final setAside)?) ...[
        if (movements > 0) L10n.current.budgetDeleteLoansLine(movements),
        if (setAside > 0) L10n.current.budgetDeleteAsideLine(setAside),
      ],
    ];
    // Deleting the active budget hands "active" to another one; say which.
    final wasActive = _isActive;
    if (wasActive) {
      try {
        final next = _successorIfDeleted(await _manageBudget.getAll());
        lines.add(
          next == null
              ? L10n.current.budgetDeleteNoNext
              : L10n.current.budgetDeleteSwitchTo(next.name),
        );
      } catch (e) {
        debugPrint('[error] Loading budgets for the delete confirmation: $e');
      }
    }
    final budget = _budget;
    if (!mounted || budget == null) return;
    // The size of the loss in the question; Archive offered instead.
    final choice = await DeleteBudgetDialog.show(
      context,
      name: budget.name,
      expenses: _stats.expenseCount,
      spent: AppMoney.format(_stats.totalSpent, currency: budget.currency),
      start: budget.startDate,
      end: budget.endDate,
      lines: lines,
      canArchive: !budget.isArchived,
      now: BudgetDetailsScreen.clock(),
    );
    if (choice == null || !mounted) return;
    if (choice == DeleteBudgetChoice.archive) return _archive();
    await _run(() async {
      _deleting = true;
      try {
        await _manageBudget.delete(widget.budgetId);
      } catch (_) {
        _deleting = false;
        rethrow;
      }
      RefreshBuses.budgets.notifyChanged();
      // Tabs that had a purchase in the budget were reconciled; when the
      // count failed, tell Pay later screens anyway.
      if (tabPurchases != 0) RefreshBuses.payLater.notifyChanged();
      RefreshBuses.loans.notifyChanged();
      final now = wasActive ? await _activeAfterDelete() : null;
      if (!mounted) return;
      _notify(
        now == null
            ? L10n.current.budgetDeleted
            : L10n.current.budgetDeletedSwitched(now),
      );
      if (!widget.asTab) context.pop(true);
    }, failed: L10n.current.budgetDeleteFailed);
  }

  /// The name of the budget that became active after a delete; null when
  /// there is none or it can't be read.
  Future<String?> _activeAfterDelete() async {
    try {
      final id = await _manageBudget.activeBudgetId();
      return id == null ? null : (await _manageBudget.getById(id))?.name;
    } catch (e) {
      debugPrint('[error] Reading the active budget after a delete: $e');
      return null;
    }
  }

  /// Edit and the overflow menu (set active, archive, duplicate, delete).
  /// [withEdit] false on the tab, whose "Edit budget" button is in the
  /// body (spec §3.5 item 9).
  List<Widget> _actions(BudgetEntity budget, {bool withEdit = true}) => [
    if (withEdit)
      IconButton(
        tooltip: PlanCopy.editBudget,
        icon: const Icon(Icons.edit_outlined),
        onPressed: _busy
            ? null
            : () => context.pushUnique('/app/budgets/${widget.budgetId}/edit'),
      ),
    PopupMenuButton<String>(
      enabled: !_busy,
      tooltip: context.l10n.budgetMoreActions,
      popUpAnimationStyle: AppMotion.menuStyle(context),
      onSelected: (value) {
        switch (value) {
          case 'startNew':
            _startNew(budget);
          case 'setActive':
            _setActive();
          case 'archive':
            _archive();
          case 'restore':
            _restore();
          case 'duplicate':
            _duplicate();
          case 'delete':
            _delete();
        }
      },
      itemBuilder: (context) => [
        if (!budget.isArchived &&
            _carriedOnBy == null &&
            budget.phaseOn(BudgetDetailsScreen.clock()) != BudgetPhase.upcoming)
          PopupMenuItem(
            value: 'startNew',
            child: ListTile(
              key: const Key('budgetMenuStartNew'),
              leading: const Icon(Icons.keyboard_tab_rounded),
              title: Text(PlanCopy.startNewPeriod),
            ),
          ),
        if (!_isActive && !budget.isArchived)
          PopupMenuItem(
            value: 'setActive',
            child: ListTile(
              leading: const Icon(Icons.check_circle_outline_rounded),
              title: Text(AppTerms.makeActive),
            ),
          ),
        PopupMenuItem(
          value: budget.isArchived ? 'restore' : 'archive',
          child: ListTile(
            leading: Icon(
              budget.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
            ),
            title: Text(
              budget.isArchived
                  ? context.l10n.budgetUnarchive
                  : context.l10n.budgetArchive,
            ),
          ),
        ),
        PopupMenuItem(
          value: 'duplicate',
          child: ListTile(
            leading: const Icon(Icons.copy_rounded),
            title: Text(context.l10n.budgetDuplicate),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'delete',
          child: ListTile(
            leading: Icon(
              Icons.delete_outline_rounded,
              color: context.appColors.error,
            ),
            title: Text(
              context.l10n.commonDelete,
              style: TextStyle(color: context.appColors.error),
            ),
          ),
        ),
      ],
    ),
  ];

  /// "Change Today's Safe Spending": the set-asides, the amount and the
  /// end date previewed and applied in a sheet. Without the engine's input
  /// the form opens instead.
  Future<void> _changeTarget(BudgetEntity budget) async {
    final edit = '/app/budgets/${budget.id}/edit';
    SafeToSpendInput? input;
    if (getIt.isRegistered<GetSafeToSpendUseCase>()) {
      try {
        input = await getIt<GetSafeToSpendUseCase>().inputFor(
          budgetId: budget.id,
          referenceDate: BudgetDetailsScreen.clock(),
        );
      } catch (e) {
        debugPrint('[error] Reading the target levers: $e');
      }
    }
    if (!mounted) return;
    if (input == null) {
      await context.pushUnique(edit);
      return;
    }
    // Navigation may take the sheet away while it saves.
    var open = true;
    // Every lever stays in the sheet; Apply saves them together.
    final notice = await ChangeTargetSheet.show(
      context,
      input: input,
      budget: budget,
      readSources: () => _draftSources(budget.id),
      onGone: () {
        open = false;
        _showHeld();
      },
      onApply: (change) async {
        final error = _manageBudget.validate(
          budget.name,
          change.amount,
          budget.startDate,
          change.endDate,
          reservedAmount: change.reserved,
          savingsTarget: change.savings,
        );
        if (error != null) {
          debugPrint("[error] Changing Today's Safe Spending: $error");
          return false;
        }
        try {
          await _manageBudget.update(
            budget.copyWith(
              monthlyAmount: change.amount,
              endDate: change.endDate,
              reservedAmount: change.reserved,
              savingsTarget: change.savings,
              clearReservedAmount: change.reserved == null,
              clearSavingsTarget: change.savings == null,
            ),
          );
        } catch (e) {
          debugPrint("[error] Changing Today's Safe Spending: $e");
          return false;
        }
        if (open && mounted) _sheetLeaving ??= Completer<void>();
        RefreshBuses.budgets.notifyChanged();
        return true;
      },
    );
    if (mounted) _afterTarget(notice);
  }

  /// Lets the figures held behind the target sheet show.
  void _showHeld() {
    _sheetLeaving?.complete();
    _sheetLeaving = null;
  }

  /// The target sheet is leaving: the new figures show once it has gone,
  /// with the days they are shared over in view, and [notice] (null when
  /// nothing was saved) after them. At once with reduced motion.
  void _afterTarget(String? notice) {
    if (notice == null || AppMotion.isReduced(context)) {
      _showHeld();
      if (notice != null) _notify(notice);
      return;
    }
    _revealDays();
    _sheetGone?.cancel();
    _sheetGone = Timer(AppMotion.sheetExit, _showHeld);
    _noticeDue?.cancel();
    final messenger = ScaffoldMessenger.of(context);
    _notice = () {
      _notice = null;
      if (messenger.mounted) AppSnack.showOn(messenger, notice);
    };
    _noticeDue = Timer(
      _running == null
          ? AppMotion.sheetExit
          : AppMotion.sheetExit + DaysLeftSection.settled,
      _notice!,
    );
  }

  /// Scrolls the row of days left into view under the leaving sheet, if
  /// part of it is out of view.
  void _revealDays() {
    final row = _daysLeft.currentContext;
    final box = row?.findRenderObject();
    if (row == null || box == null) return;
    final position = Scrollable.of(row).position;
    final viewport = RenderAbstractViewport.of(box);
    // Clear of the add button over a budget opened from the list.
    final clear = widget.asTab ? AppSpacing.md : 88.0;
    final atEnd = viewport.getOffsetToReveal(box, 1).offset + clear;
    final atStart = viewport.getOffsetToReveal(box, 0).offset;
    final to = position.pixels < atEnd ? atEnd : position.pixels;
    final target = (to > atStart ? atStart : to).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < 1) return;
    position.animateTo(
      target,
      duration: AppMotion.sheetExit,
      curve: AppMotion.lineInOut,
    );
  }

  /// What a new end date is worked out with in the target sheet: every
  /// bill and budget, and this budget's expenses. Null when any of them
  /// can't be read (the sheet then works on what it has).
  Future<BudgetDraftSources?> _draftSources(String budgetId) async {
    try {
      final bills = await getIt<GetBillsUseCase>()();
      final expenses = getIt.isRegistered<GetExpensesUseCase>()
          ? await getIt<GetExpensesUseCase>()(budgetId: budgetId)
          : null;
      if (bills is! BillSuccess<List<BillEntity>> ||
          expenses is! ExpenseSuccess<List<ExpenseEntity>>) {
        return null;
      }
      final loans = await LoanAccess.read();
      if (loans == null) return null;
      return BudgetDraftSources(
        loans: loans,
        bills: bills.data,
        budgets: await _manageBudget.getAll(),
        expenses: expenses.data,
      );
    } catch (e) {
      debugPrint('[error] Reading bills for a new end date: $e');
      return null;
    }
  }

  /// The tab's title row (spec §3.5 item 2): the budget's name (22/700),
  /// which switches the active budget, its status, and the overflow menu
  /// that keeps every other budget action.
  Widget _tabTitle(BudgetEntity budget, [SafeToSpendEntity? e]) => Padding(
    key: const Key('budgetTabTitle'),
    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
    child: BudgetTabTitle(
      name: budget.name,
      figures: e,
      onSwitch: _busy ? null : () => ActiveBudgetSelector.open(context),
      actions: _actions(budget, withEdit: false),
    ),
  );

  Widget _tabBody() {
    final budget = _budget;
    final e = _running;
    final closed = _notRunning;
    if (budget != null && closed != null) {
      return _notRunningView(budget, closed, title: _tabTitle(budget, closed));
    }
    if (budget == null || e == null) {
      return _body(title: budget == null ? null : _tabTitle(budget));
    }
    return _periodView(budget, e, title: _tabTitle(budget, e));
  }

  /// The engine's figures when the budget has ended or hasn't started and
  /// isn't archived: the closed or dashed view's input.
  SafeToSpendEntity? get _notRunning {
    final e = _safeToSpend;
    final budget = _budget;
    if (_loading || _error != null || budget == null || e == null) return null;
    if (budget.isArchived || e.isRunning) return null;
    return e;
  }

  /// "Spent" opens the expenses of the budget it belongs to: the Activity
  /// tab for the active budget, otherwise the budget's own page over Plan,
  /// so the list matches the figure tapped.
  void _openSpent(BudgetEntity budget) {
    if (_isActive) {
      context.go(AppRouter.expensesPath);
    } else {
      context.pushUnique(AppRouter.budgetExpensesPath(budget.id));
    }
  }

  /// Asks when the new period starts and starts it (the spec's sheet).
  Future<void> _startNew(BudgetEntity budget, {bool preferToday = false}) {
    if (_busy) return Future.value();
    return StartPeriodSheet.open(
      context,
      budget: budget,
      figures: _safeToSpend,
      preferToday: preferToday,
    );
  }

  /// Plan → Budget for a budget that has ended or hasn't started (the
  /// spec): the same grammar as the running one.
  Widget _notRunningView(
    BudgetEntity budget,
    SafeToSpendEntity e, {
    Widget? title,
  }) {
    final notes = budget.notes?.trim();
    final footer = [
      if (notes != null && notes.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          notes,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ];
    // Under an app bar the status stands alone above the period.
    final head =
        title ??
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: BudgetPhaseChip(figures: e),
          ),
        );
    final active = _activeOther;
    return AppPageBody(
      key: const ValueKey('notRunning'),
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          if (e.daysUntilStart > 0)
            BudgetNotStartedView(
              budget: budget,
              e: e,
              title: head,
              isActive: _isActive,
              activeName: _activeName,
              successor:
                  active != null &&
                  active.endDate.dateOnly.addDays(1) ==
                      budget.startDate.dateOnly,
              onStartToday: () => _startNew(budget, preferToday: true),
              onOpenBills: () => context.go(PlanTab.bills.location),
              onOpenLoans: () => context.go(PlanTab.loans.location),
              onChangeTarget: () => _changeTarget(budget),
              onShowWorking: () => SafeToSpendWorkingSheet.show(context, e),
              footer: footer,
            )
          else
            BudgetEndedView(
              budget: budget,
              e: e,
              title: head,
              onStartNew: () => _startNew(budget),
              onOpenSpent: () => _openSpent(budget),
              carriedOnBy: _carriedOnBy,
              onOpenCarriedOn: _carriedOnBy == null
                  ? null
                  : () =>
                        context.pushUnique('/app/budgets/${_carriedOnBy!.id}'),
              footer: footer,
            ),
        ],
      ),
    );
  }

  /// The engine's figures when the budget runs today and nothing is
  /// loading or failed: the period view's input.
  SafeToSpendEntity? get _running {
    final e = _safeToSpend;
    final budget = _budget;
    if (_loading || _error != null || budget == null) return null;
    if (budget.isArchived) return null;
    return e != null && e.isRunning ? e : null;
  }

  /// The budget as Plan → Budget shows it (spec §3.5), on the tab and
  /// in the pushed route. [title] is the tab's title row; null under an app
  /// bar. A budget that isn't the active one says so under its track and
  /// shows its own daily amount.
  Widget _periodView(
    BudgetEntity budget,
    SafeToSpendEntity e, {
    Widget? title,
  }) {
    final notActive = !widget.asTab && !_isActive;
    return AppPageBody(
      key: const ValueKey('period'),
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          BudgetPeriodView(
            budget: budget,
            e: e,
            expenseCount: _stats.expenseCount,
            others: _others,
            title: title,
            showDaily: notActive,
            daysLeftKey: _daysLeft,
            // "Dinner ₹250 recorded. Spent is now …" once an added expense
            // lands (spec §5 demo 4).
            note: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RecordedNote(
                  figure: e.periodSpent,
                  margin: const EdgeInsets.only(bottom: 12),
                  budgetId: e.budgetId,
                  currency: e.currency,
                  message: (r) => PlanCopy.recordedNote(
                    title: r.title,
                    amount: r.amount,
                    e: e,
                  ),
                  reference: PlanCopy.recordedNote(
                    title: context.l10n.budgetReferenceTitle,
                    amount: 250,
                    e: e,
                  ),
                ),
                _NoticeFold(
                  child: !notActive
                      ? null
                      : Column(
                          key: const ValueKey('budgetNotActiveBlock'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppNotice(
                              key: const Key('budgetNotActive'),
                              tone: AppTone.info,
                              icon: Icons.info_outline_rounded,
                              title: PlanCopy.notActiveTitle,
                              message: PlanCopy.notActive(
                                name: budget.name,
                                activeName: _activeName,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: LineOutlineButton(
                                key: const Key('budgetMakeActive'),
                                label: AppTerms.makeActive,
                                icon: Icons.check_rounded,
                                semanticLabel:
                                    context.l10n.budgetMakeActiveSpoken,
                                onPressed: _busy ? null : _setActive,
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                ),
              ],
            ),
            onShowWorking: () => SafeToSpendWorkingSheet.show(context, e),
            // Under an app bar, Edit is the bar's.
            onEdit: title == null
                ? null
                : () {
                    if (!_busy) {
                      context.pushUnique('/app/budgets/${budget.id}/edit');
                    }
                  },
            onStartNewPeriod: _busy ? null : () => _startNew(budget),
            onPaidEarly: _busy
                ? null
                : () => _startNew(budget, preferToday: true),
            onChangeTarget: () => _changeTarget(budget),
            onOpenBills: () => context.go(PlanTab.bills.location),
            onOpenLoans: () => context.go(PlanTab.loans.location),
            onOpenSpent: () => _openSpent(budget),
            onAllBudgets: () => context.pushUnique('/app/budgets/all'),
            onOpenOther: (other) =>
                context.pushUnique('/app/budgets/${other.id}'),
            footer: [
              if (budget.notes != null && budget.notes!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  budget.notes!.trim(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final budget = _budget;
    if (widget.asTab) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: AppStateSwitcher(child: _tabBody()),
        ),
      );
    }
    final running = _running;
    final closed = _notRunning;
    return Scaffold(
      appBar: AppBar(
        title: Text(budget?.name ?? context.l10n.commonBudget),
        actions: [if (budget != null) ..._actions(budget)],
      ),
      body: SafeArea(
        bottom: false,
        child: _fabCollapse.listen(
          child: AppStateSwitcher(
            child: running != null
                ? _periodView(budget!, running)
                : closed != null
                ? _notRunningView(budget!, closed)
                : _body(),
          ),
        ),
      ),
      // Adding goes to the active budget, so only the active budget offers
      // it (review: from another budget it recorded into the active one).
      // A budget in use that isn't active offers "Make active" as an outline
      // button on its page (an ended or not-started one in the ⋯ menu; a
      // budget that starts later is followed on its start day).
      floatingActionButton:
          widget.asTab || budget == null || budget.isArchived || !_isActive
          ? null
          : AppFab(
              key: const Key('budgetAddExpense'),
              heroTag: 'budget_details_fab',
              onPressed: _busy ? null : () => QuickAddSheet.show(context),
              icon: Icons.add_rounded,
              label: context.l10n.budgetAddExpense,
              collapse: _fabCollapse,
            ),
    );
  }

  /// [title] heads the content on the tab (it has no app bar).
  Widget _body({Widget? title}) {
    if (_loading) return const FormSkeleton(key: ValueKey('loading'), rows: 4);
    if (_error != null) {
      return ErrorState(
        key: const ValueKey('error'),
        title: context.l10n.budgetLoadFailedTitle,
        message: _error!,
        onRetry: _load,
      );
    }
    final budget = _budget;
    if (budget == null) {
      return EmptyState(
        key: const ValueKey('missing'),
        icon: Icons.search_off_rounded,
        title: context.l10n.budgetNotFound,
        message: context.l10n.budgetNotFoundMessage,
        actionLabel: context.l10n.budgetBackToBudgets,
        actionIcon: Icons.arrow_back_rounded,
        onAction: () =>
            context.canPop() ? context.pop() : context.go('/app/budgets'),
      );
    }
    final footer = _notes(budget);
    // Archived, or its figures can't be worked out: the same page, read
    // from the budget and what was spent in it (the spec).
    return AppPageBody(
      key: ValueKey(budget.isArchived ? 'archived' : 'noFigures'),
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          if (budget.isArchived)
            BudgetArchivedView(
              budget: budget,
              stats: _stats,
              title: title,
              onRestore: _busy ? null : _restore,
              onOpenReports: () =>
                  context.go(AppRouter.reportLocation(budget.id)),
              onOpenSpent: () => _openSpent(budget),
              footer: footer,
            )
          else
            BudgetNoFiguresView(
              budget: budget,
              stats: _stats,
              isActive: _isActive,
              title: title,
              retrying: _retrying,
              triedAt: _triedAt,
              onRetry: _retryFigures,
              // Under an app bar, Edit is the bar's.
              onEdit: title == null || _busy
                  ? null
                  : () => context.pushUnique('/app/budgets/${budget.id}/edit'),
              onMakeActive:
                  _isActive ||
                      widget.asTab ||
                      budget.phaseOn(BudgetDetailsScreen.clock()) !=
                          BudgetPhase.running
                  ? null
                  : _busy
                  ? null
                  : _setActive,
              onOpenSpent: () => _openSpent(budget),
              onOpenBills: () => context.go(PlanTab.bills.location),
              onChangeTarget: () => _changeTarget(budget),
              footer: footer,
            ),
        ],
      ),
    );
  }

  /// The budget's notes, after everything else.
  List<Widget> _notes(BudgetEntity budget) {
    final notes = budget.notes?.trim();
    if (notes == null || notes.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpacing.md),
      Text(
        notes,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ];
  }
}

enum _ArchiveChoice { archive, archiveAndSwitch }

/// "Not your active budget" and its Make active button. Once the budget is
/// made active the block fades out (160 ms) while its space folds over the
/// same 160 ms, so the page closes up instead of jumping in one frame; it
/// unfolds the same way if it comes back. With reduced motion it goes at
/// once.
class _NoticeFold extends StatelessWidget {
  /// The block; null once it has gone.
  final Widget? child;

  const _NoticeFold({required this.child});

  @override
  Widget build(BuildContext context) => AppAnimatedSize(
    duration: AppMotion.crossFade,
    alignment: Alignment.topCenter,
    child: AnimatedSwitcher(
      duration: AppMotion.respectReducedMotion(context, AppMotion.crossFade),
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      // The leaving block is out of the layout, so the fold starts with
      // its fade; the fold clips it. It takes no taps and isn't read out.
      layoutBuilder: (current, previous) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (final p in previous)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ExcludeSemantics(child: IgnorePointer(child: p)),
            ),
          ?current,
        ],
      ),
      child:
          child ??
          const SizedBox(
            key: ValueKey('budgetNotActiveGone'),
            width: double.infinity,
          ),
    ),
  );
}

/// Archiving the active budget: it stays active, so Home loses its daily
/// figure. Offers to switch to [switchTo], a budget running today, instead.
class _ArchiveActiveDialog extends StatelessWidget {
  final String name;
  final String billsLine;
  final String? switchTo;

  const _ArchiveActiveDialog({
    required this.name,
    required this.billsLine,
    required this.switchTo,
  });

  @override
  Widget build(BuildContext context) {
    final other = switchTo;
    return AlertDialog(
      icon: Icon(
        Icons.archive_outlined,
        color: Theme.of(context).colorScheme.primary,
        size: 32,
      ),
      title: Text(
        context.l10n.budgetArchiveActiveTitle,
        textAlign: TextAlign.center,
      ),
      content: Text(
        '${context.l10n.budgetArchiveActiveMessage(name)}$billsLine',
        textAlign: TextAlign.center,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        if (other == null)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_ArchiveChoice.archive),
            child: Text(context.l10n.budgetArchive),
          )
        else ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(_ArchiveChoice.archive),
            child: Text(context.l10n.budgetArchive),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(_ArchiveChoice.archiveAndSwitch),
            child: Text(context.l10n.budgetArchiveAndSwitch(other)),
          ),
        ],
      ],
    );
  }
}

/// Owns its text controller so it outlives the dialog's exit animation; a
/// controller disposed the moment the dialog returns is still in use by the
/// field while the dialog fades out.
class _DuplicateBudgetDialog extends StatefulWidget {
  final String initialName;

  /// The copy's dates: the same as the budget's.
  final String dates;

  const _DuplicateBudgetDialog({
    required this.initialName,
    required this.dates,
  });

  @override
  State<_DuplicateBudgetDialog> createState() => _DuplicateBudgetDialogState();
}

class _DuplicateBudgetDialogState extends State<_DuplicateBudgetDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  )..addListener(() => setState(() {}));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _name => _controller.text.trim();

  void _submit() {
    if (_name.isNotEmpty) Navigator.of(context).pop(_name);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(context.l10n.budgetDuplicateTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.l10n.budgetDuplicateNameLabel,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.smd),
          Text(
            context.l10n.budgetDuplicateSameDates(widget.dates),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _name.isEmpty ? null : _submit,
          child: Text(context.l10n.budgetDuplicate),
        ),
      ],
    );
  }
}
