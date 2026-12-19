import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/app_window.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/router/app_page_transitions.dart';
import '../../../../core/router/app_router.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../pay_later/domain/entities/pay_later_tab.dart';
import '../../../pay_later/domain/entities/purchase_change_impact.dart';
import '../../../pay_later/presentation/widgets/purchase_impact_dialog.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/expense_tag.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../dashboard/domain/usecases/get_day_targets_usecase.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_event.dart';
import '../bloc/expense_state.dart';
import '../widgets/delete_expense_dialog.dart';
import '../widgets/expense_undo.dart';
import '../widgets/move_expense_sheet.dart';
import '../widgets/paid_bill.dart';
import '../widgets/receipt_photo.dart';
import '../widgets/receipt_picker.dart' show MissingReceiptNotice;
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';
import '../expense_copy.dart';

/// One expense: the amount, what it was and its budget,
/// then its facts (date, time, tags, receipt, bill, tab) as rows, and
/// duplicate, move and delete as rows below.
///
/// Delete asks first, as a swipe in the list does ("Delete Lunch?", what it
/// does to today); the screen then closes and "Undo" is offered for a few
/// seconds. A purchase on a Pay later tab with payment money on it keeps
/// its own question (where that money goes), with no Undo after.
///
/// On a wide window the same details fill Activity's details pane
/// ([pane]): no Scaffold of its own, a header row instead of the app bar,
/// the content at most [AppWindow.detailMaxWidth] wide, and a new
/// [expenseId] cross-fades in place of the last one.
class ExpenseDetailsScreen extends StatefulWidget {
  final String expenseId;

  /// Shown in a pane of a wide layout rather than as its own screen.
  final ExpenseDetailsPane? pane;

  const ExpenseDetailsScreen({super.key, required this.expenseId, this.pane});

  @override
  State<ExpenseDetailsScreen> createState() => _ExpenseDetailsScreenState();
}

/// How the details sit in a pane of Activity's wide layout.
class ExpenseDetailsPane {
  /// Back to the list, when the details replace it in a single pane; null
  /// when they sit beside the list.
  final VoidCallback? onBack;

  /// The expense was deleted or can't be found: the pane lets go of it.
  final VoidCallback onClosed;

  const ExpenseDetailsPane({this.onBack, required this.onClosed});

  /// The content's start inset: beside the list, or alone beside the rail.
  double get start => onBack == null ? 32 : 40;
}

class _ExpenseDetailsScreenState extends State<ExpenseDetailsScreen> {
  late final ManageBudgetUseCase _manageBudget = getIt<ManageBudgetUseCase>();
  List<BudgetEntity> _budgets = const [];

  /// The budgets have been read (or couldn't be). The expense waits for
  /// them, so its amount never shows in a stand-in currency first.
  bool _budgetsKnown = false;
  bool _deleting = false;

  /// The expense couldn't be read (as opposed to no longer existing).
  bool _openFailed = false;

  /// The budget a move is heading to and the expense as it was, for
  /// "Moved to … · Undo".
  ({String name, ExpenseEntity original})? _moving;

  /// The bill the expense paid ([ExpenseEntity.billId]) and its title once
  /// read, for "Paid bill".
  String? _billId;
  String? _billTitle;

  /// The expense as it was before its missing receipt was removed, for
  /// "Receipt removed · Undo".
  ExpenseEntity? _removingReceipt;

  /// Clears a receipt whose file is gone; the notice offers Undo.
  void _removeMissingReceipt(ExpenseEntity expense) {
    _removingReceipt = expense;
    context.read<ExpenseBloc>().add(
      ExpenseUpdate(
        expense.copyWith(
          clearReceiptImagePath: true,
          updatedAt: DateTime.now(),
        ),
      ),
    );
  }

  /// What deleting or moving the bill payment does to today ("Today’s
  /// amount becomes ", "₹911.36"); null when nothing (or not known).
  ({DeleteEffectKind kind, String figure})? _billToday;

  /// The Pay later tab the expense is on and how much is paid on it; null
  /// when on no tab (or not known).
  ({PayLaterTab tab, double paid})? _tabInfo;

  /// The target of the day the expense was spent (blueprint: "45% of that
  /// day's ₹867.62 target"); null when it can't be worked out.
  DayTarget? _dayTarget;
  String? _dayTargetFor;

  /// Best effort, once per expense: the budget's target that day.
  Future<void> _loadDayTarget(ExpenseEntity expense) async {
    _dayTargetFor = expense.id;
    if (expense.billId != null || !getIt.isRegistered<GetDayTargetsUseCase>()) {
      return;
    }
    try {
      final targets = await getIt<GetDayTargetsUseCase>()(expense.budgetId);
      final d = expense.date;
      final target = targets[DateTime(d.year, d.month, d.day)];
      // A pane may have moved on to another expense meanwhile.
      if (mounted && _dayTargetFor == expense.id) {
        setState(() => _dayTarget = target);
      }
    } catch (e) {
      debugPrint('[error] Reading the day\'s target of an expense: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ExpenseBloc>();
    bloc.add(ExpenseLoadById(widget.expenseId));
    if (bloc.state.categories.isEmpty) {
      bloc.add(const ExpenseLoadCategories());
    }
    _loadBudgets();
    _loadTabInfo();
  }

  @override
  void didUpdateWidget(covariant ExpenseDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expenseId == widget.expenseId) return;
    // A pane picked another expense: forget this one's extras and read the
    // new one. The last one stays on screen until it lands.
    _tabInfo = null;
    _dayTarget = null;
    _dayTargetFor = null;
    _openFailed = false;
    _deleting = false;
    _moving = null;
    context.read<ExpenseBloc>().add(ExpenseLoadById(widget.expenseId));
    _loadTabInfo();
  }

  Future<void> _loadTabInfo() async {
    final id = widget.expenseId;
    try {
      final info = await context.read<ExpenseBloc>().tabPurchases.tabInfoFor(
        id,
      );
      if (!mounted || id != widget.expenseId) return;
      setState(() => _tabInfo = info);
    } catch (e) {
      // Supplementary, like the budgets: the expense still renders.
      debugPrint('[error] Loading the Pay later tab of an expense: $e');
    }
  }

  Future<void> _loadBudgets() async {
    try {
      final budgets = await _manageBudget.getAll();
      if (!mounted) return;
      setState(() {
        _budgets = budgets;
        _budgetsKnown = true;
      });
    } catch (e) {
      // Budgets are supplementary here; the expense still renders.
      debugPrint('[error] Loading budgets for an expense: $e');
      if (mounted) setState(() => _budgetsKnown = true);
    }
  }

  BudgetEntity? _budgetFor(ExpenseEntity expense) {
    for (final budget in _budgets) {
      if (budget.id == expense.budgetId) return budget;
    }
    return null;
  }

  ExpenseCategory? _categoryFor(List<ExpenseCategory> categories, String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  /// Asks "Delete Lunch?" and deletes with Undo; a tab purchase with
  /// payment money on it is asked where that money goes instead, and
  /// offers no Undo. A failed check deletes nothing. [origin]: where the
  /// question grows from.
  Future<void> _delete(ExpenseEntity expense, {Offset? origin}) async {
    // Busy at once, so a second tap while payments are checked does nothing.
    setState(() => _deleting = true);
    final bloc = context.read<ExpenseBloc>();
    final PurchaseChangeImpact? impact;
    try {
      impact = await bloc.tabPurchases.impactOf(expense.id, deleting: true);
    } catch (e) {
      debugPrint('[error] Checking payments before deleting an expense: $e');
      if (!mounted) return;
      setState(() => _deleting = false);
      AppSnack.show(context, PurchaseImpactDialog.deleteCheckFailed);
      return;
    }
    if (!mounted) return;
    var undoable = true;
    if (impact != null && impact.touchesPayments) {
      final confirmed = await PurchaseImpactDialog.show(
        context,
        impact: impact,
        deleting: true,
      );
      if (!mounted) return;
      if (!confirmed) {
        setState(() => _deleting = false);
        return;
      }
      undoable = false;
    } else {
      final today = await bloc.todayWithout(expense);
      if (!mounted) return;
      final note = expense.note?.trim() ?? '';
      final category = _categoryFor(bloc.state.categories, expense.categoryId);
      final delete = await DeleteExpenseDialog.show(
        context,
        expense: expense,
        name: note.isNotEmpty ? note : category?.name ?? '',
        categoryName: category?.name,
        currency: _budgetFor(expense)?.currency,
        today: today,
        origin: origin,
      );
      if (!mounted) return;
      if (!delete) {
        setState(() => _deleting = false);
        return;
      }
    }
    AppHaptics.threshold();
    bloc.add(ExpenseDelete(expense.id, undoable: undoable));
  }

  /// Reads the title of the bill [expense] paid, once per bill.
  void _loadBillTitle(ExpenseEntity? expense) {
    final id = expense?.billId;
    if (id == _billId) return;
    _billId = id;
    _billTitle = null;
    _billToday = null;
    if (expense == null || id == null) return;
    final bloc = context.read<ExpenseBloc>();
    PaidBill.titleOf(expense).then((title) {
      if (mounted && _billId == id) setState(() => _billTitle = title);
    });
    bloc.todayWithout(expense).then((today) {
      if (!mounted || _billId != id || today == null) return;
      setState(
        () =>
            _billToday = DeleteExpenseDialog.effect(today.before, today.after),
      );
    });
  }

  Future<void> _moveToAnotherBudget(ExpenseEntity expense) async {
    final selected = await MoveExpenseSheet.show(
      context,
      expense: expense,
      budgets: _budgets,
      billTitle: _billTitle,
    );
    if (selected == null || !mounted) return;
    _moving = (name: selected.name, original: expense);
    context.read<ExpenseBloc>().add(
      ExpenseUpdate(
        expense.copyWith(budgetId: selected.id, updatedAt: DateTime.now()),
        movedFrom: expense.budgetId,
      ),
    );
  }

  void _leave() {
    if (widget.pane case final pane?) return pane.onClosed();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/app/expenses');
    }
  }

  void _onState(BuildContext context, ExpenseState state) {
    _loadBillTitle(state.expense);
    final messenger = ScaffoldMessenger.of(context);
    if (state.status == ExpenseBlocStatus.success) {
      context.read<ExpenseBloc>().add(const ExpenseClearMessage());
      if (state.lastAction == ExpenseAction.deleted) {
        final deleted = state.lastDeleted;
        final link = state.lastDeletedLink;
        _leave();
        if (deleted != null) {
          final note = deleted.note?.trim() ?? '';
          ExpenseUndo.offer(
            messenger,
            deleted,
            title: note.isNotEmpty
                ? note
                : _categoryFor(state.categories, deleted.categoryId)?.name ??
                      '',
            currency: _budgetFor(deleted)?.currency,
            link: link,
          );
        } else {
          AppSnack.showOn(messenger, ExpenseCopy.deleted);
        }
        return;
      }
      if (state.lastAction == ExpenseAction.updated &&
          _removingReceipt != null) {
        final original = _removingReceipt!;
        _removingReceipt = null;
        final bloc = context.read<ExpenseBloc>();
        AppSnack.presentUndo(
          messenger,
          key: const Key('receiptRemovedSnackBar'),
          actionKey: const Key('undoReceiptRemoved'),
          message: TextSpan(text: MissingReceiptNotice.removed),
          onUndo: () async {
            await ExpenseUndo.run(
              ExpenseUpdate(original.copyWith(updatedAt: DateTime.now())),
            );
            if (mounted) bloc.add(ExpenseLoadById(original.id));
          },
        );
        return;
      }
      if (state.lastAction == ExpenseAction.updated && _moving != null) {
        final (:name, :original) = _moving!;
        _moving = null;
        AppHaptics.confirm();
        final bloc = context.read<ExpenseBloc>();
        // The stored row: a move unlinks a bill payment from its bill.
        bloc.add(ExpenseLoadById(original.id));
        final note = original.note?.trim() ?? '';
        ExpenseUndo.offerMoved(
          messenger,
          original,
          title: note.isNotEmpty
              ? note
              : _categoryFor(state.categories, original.categoryId)?.name ?? '',
          currency: _budgetFor(original)?.currency,
          to: name,
          after: state.afterAdd,
          onUndone: () {
            if (mounted) bloc.add(ExpenseLoadById(original.id));
          },
        );
      }
    } else if (state.status == ExpenseBlocStatus.error) {
      // A failed read shows the error view with a retry, not "not found"
      // and a toast. A missing expense says so once, in the empty state.
      // In a pane the last expense stays in the state while the next is
      // read, so the read failed when the state isn't this expense.
      final openFailed =
          state.expense?.id != widget.expenseId &&
          state.message == ExpenseBloc.openFailedMessage;
      setState(() {
        _deleting = false;
        _moving = null;
        _openFailed = openFailed;
      });
      if (!openFailed && state.expense != null) {
        AppSnack.showOn(
          messenger,
          state.message ?? context.l10n.expenseFinishFailed,
        );
      }
      context.read<ExpenseBloc>().add(const ExpenseClearMessage());
    }
  }

  @override
  Widget build(BuildContext context) {
    final pane = widget.pane;
    final edit = BlocBuilder<ExpenseBloc, ExpenseState>(
      builder: (context, state) {
        final expense = state.expense;
        if (expense == null || expense.id != widget.expenseId) {
          return const SizedBox.shrink();
        }
        return IconButton(
          key: const Key('editExpenseButton'),
          icon: const Icon(Icons.edit_outlined),
          tooltip: context.l10n.expenseEditTitle,
          onPressed: () async {
            final bloc = context.read<ExpenseBloc>();
            await context.pushUnique('/app/expenses/edit/${expense.id}');
            // The edit screen has its own bloc; show the saved values.
            if (context.mounted) {
              bloc.add(ExpenseLoadById(expense.id));
              _loadTabInfo();
            }
          },
        );
      },
    );
    final padding = pane == null ? null : _panePadding(context, pane);
    final body = BlocConsumer<ExpenseBloc, ExpenseState>(
      listener: _onState,
      builder: (context, state) => _buildBody(context, state, padding),
    );
    if (pane == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.expenseTitle), actions: [edit]),
        body: body,
      );
    }
    // A pane: the header row is the app bar, in line with the content.
    final theme = Theme.of(context);
    // The back button sits at the start, the edit button at the end; both
    // reach 12 dp past the content's edge.
    final backReach = pane.onBack == null ? 0.0 : 12.0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: padding!.left - (rtl ? 12 : backReach),
            right: padding.right - (rtl ? backReach : 12),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                if (pane.onBack case final onBack?)
                  IconButton(
                    key: const Key('expensePaneBack'),
                    icon: const BackButtonIcon(),
                    tooltip: context.l10n.expenseBackToSpending,
                    onPressed: onBack,
                  ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l10n.expenseTitle,
                      style:
                          theme.appBarTheme.titleTextStyle ??
                          theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                edit,
              ],
            ),
          ),
        ),
        Expanded(child: body),
      ],
    );
  }

  /// A pane's content: [ExpenseDetailsPane.start] in, at most
  /// [AppWindow.detailMaxWidth] wide, clear of the window's insets.
  EdgeInsets _panePadding(BuildContext context, ExpenseDetailsPane pane) {
    final width = MediaQuery.sizeOf(context).width;
    final safe = MediaQuery.paddingOf(context);
    final start = pane.start;
    final end = math.max(32.0, width - start - AppWindow.detailMaxWidth);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return EdgeInsets.fromLTRB(
      (rtl ? end : start) + safe.left,
      0,
      (rtl ? start : end) + safe.right,
      AppSpacing.lg + safe.bottom,
    );
  }

  Widget _buildBody(
    BuildContext context,
    ExpenseState state,
    EdgeInsets? padding,
  ) {
    final Widget child;
    final current = state.expense;
    // In a pane the last expense stays until the next one lands.
    final stale =
        widget.pane != null &&
        current != null &&
        current.id != widget.expenseId &&
        state.status == ExpenseBlocStatus.loading;
    final expense = current?.id == widget.expenseId || stale ? current : null;
    if (expense != null && !stale && _dayTargetFor != expense.id) {
      // After this frame: the read sets state when it lands.
      final loaded = expense;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _dayTargetFor != loaded.id) {
          _loadDayTarget(loaded);
        }
      });
    }
    if ((state.status == ExpenseBlocStatus.loading && expense == null) ||
        (expense != null && !_budgetsKnown)) {
      child = const FormSkeleton(key: ValueKey('loading'), rows: 4);
    } else if (expense == null && _openFailed) {
      child = ErrorState(
        key: const ValueKey('error'),
        title: context.l10n.expenseOpenFailedTitle,
        message: context.l10n.expenseOpenFailedMessage,
        onRetry: () {
          setState(() => _openFailed = false);
          context.read<ExpenseBloc>().add(ExpenseLoadById(widget.expenseId));
        },
      );
    } else if (expense == null) {
      child = EmptyState(
        key: const ValueKey('missing'),
        icon: Icons.receipt_long_outlined,
        title: context.l10n.expenseNotFound,
        message: context.l10n.expenseNotFoundMessage,
        actionLabel: context.l10n.expenseBackToExpenses,
        actionIcon: Icons.arrow_back_rounded,
        onAction: _leave,
      );
    } else {
      final ownExtras = !stale;
      child = _Details(
        // A pane cross-fades from one expense to the next.
        key: ValueKey('details_${expense.id}'),
        expense: expense,
        category: _categoryFor(state.categories, expense.categoryId),
        budget: _budgetFor(expense),
        billTitle: expense.billId == null || !ownExtras ? null : _billTitle,
        billToday: ownExtras ? _billToday : null,
        onOpenBill: (billId) async {
          final bloc = context.read<ExpenseBloc>();
          await context.pushUnique('${AppRouter.billsPath}/$billId');
          // Marked unpaid there: the payment may have changed.
          if (mounted) bloc.add(ExpenseLoadById(expense.id));
        },
        tabInfo: ownExtras ? _tabInfo : null,
        dayTarget: ownExtras && _dayTargetFor == expense.id ? _dayTarget : null,
        padding: padding,
        onOpenTab: (tabId) async {
          await context.pushUnique('${AppRouter.payLaterPath}/$tabId');
          // A payment made there changes "paid X of Y" here.
          if (mounted) _loadTabInfo();
        },
        canMove: _budgets.any((b) => b.id != expense.budgetId && !b.isArchived),
        busy: state.isBusy || _deleting || stale,
        onDuplicate: () =>
            context.pushUnique('/app/expenses/add?copy=${expense.id}'),
        onMove: () => _moveToAnotherBudget(expense),
        onRemoveReceipt: () => _removeMissingReceipt(expense),
        onDelete: (origin) => _delete(expense, origin: origin),
      );
    }
    if (widget.pane != null) return _PaneSwap(child: child);
    return AppStateSwitcher(child: child);
  }
}

/// Notes up to this long show whole as the title.
const int _titleNoteLength = 80;

/// The amount as the big figure, what it was and where
/// it came from, its facts as rows, then Duplicate, Move and Delete as rows.
class _Details extends StatelessWidget {
  final ExpenseEntity expense;
  final ExpenseCategory? category;
  final BudgetEntity? budget;

  /// The bill the expense paid; null when none (or not known).
  final String? billTitle;

  /// What deleting or moving it does to today, for the bill's hint.
  final ({DeleteEffectKind kind, String figure})? billToday;

  /// Opens the bill it paid, where Mark unpaid lives.
  final ValueChanged<String> onOpenBill;
  final ({PayLaterTab tab, double paid})? tabInfo;
  final DayTarget? dayTarget;
  final ValueChanged<String> onOpenTab;
  final bool canMove;
  final bool busy;
  final VoidCallback onDuplicate;
  final VoidCallback onMove;

  /// Removes a receipt whose photo isn't on this phone.
  final VoidCallback onRemoveReceipt;

  /// Delete, with the centre of its row (where the question grows from).
  final ValueChanged<Offset?> onDelete;

  /// A pane's padding; null on its own screen, where the page body centres
  /// the content.
  final EdgeInsets? padding;

  const _Details({
    super.key,
    this.padding,
    required this.expense,
    required this.category,
    required this.budget,
    required this.billTitle,
    this.billToday,
    required this.onOpenBill,
    required this.tabInfo,
    this.dayTarget,
    required this.onOpenTab,
    required this.canMove,
    required this.busy,
    required this.onDuplicate,
    required this.onMove,
    required this.onRemoveReceipt,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final muted = theme.colorScheme.onSurfaceVariant;
    final t = context.l10n;
    final categoryName = category?.name ?? t.activityUncategorised;
    final note = expense.note?.trim();
    final hasNote = note != null && note.isNotEmpty;
    final budgetName = budget?.name ?? t.activityUnknownBudget;
    final receiptPath = expense.receiptImagePath;
    final currency = budget?.currency;
    final mutedBody = TextStyle(fontSize: 15, height: 1.45, color: muted);

    Widget list(EdgeInsets padding) => ListView(
      padding: padding,
      children: [
        const SizedBox(height: AppSpacing.sm),
        AppMoney(
          amount: expense.amount,
          currency: currency,
          split: true,
          style: type.figure.copyWith(color: theme.colorScheme.onSurface),
        ),
        const SizedBox(height: 6),
        Text(
          hasNote ? note : categoryName,
          style: const TextStyle(
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        // Under a note: its category and budget. Without one the title
        // is the category, so only the budget.
        Text(
          hasNote
              ? t.expenseCategoryFromBudget(categoryName, budgetName)
              : t.expenseFromBudget(budgetName),
          style: mutedBody,
        ),
        const SizedBox(height: AppSpacing.md),
        FactRows(
          rows: [
            FactRow(label: t.commonDate, value: AppDates.fullDay(expense.date)),
            FactRow(
              label: t.activityTime,
              // Added for an earlier day without a time: none is invented.
              value: expense.hasTime
                  ? AppDates.time(context, expense.time)
                  : t.activityNotSet,
            ),
            if (dayTarget case final target? when target.target > 0)
              FactRow(
                label: t.expenseShareOfDay,
                value: t.expenseShareValue(
                  '${(expense.amount / target.target * 100).round()}',
                  AppMoney.format(
                    target.target,
                    currency: currency,
                    floored: true,
                  ),
                ),
              ),
            // A short note is already the title; only a long one, which
            // the title may cut short, is repeated here in full.
            if (hasNote && note.length > _titleNoteLength)
              FactRow(label: t.commonNote, value: note),
            if (expense.tags.isNotEmpty)
              FactRow(
                label: t.activitySheetTags,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [for (final tag in expense.tags) _Tag(tag: tag)],
                ),
              ),
            if (receiptPath != null)
              FactRow(
                label: t.expenseReceipt,
                child: _Receipt(path: receiptPath),
              ),
            if (billTitle != null)
              FactRow(
                key: const Key('expensePaidBillRow'),
                label: t.expensePaidBill,
                value: billTitle,
                // Said once, next to the bill it is about.
                sub: PaidBill.effectHint(
                  billTitle!,
                  amount: AppMoney.format(expense.amount, currency: currency),
                  today: billToday,
                ),
                onTap: () => onOpenBill(expense.billId!),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: muted,
                ),
              ),
            if (tabInfo case final info?)
              FactRow(
                key: const Key('expenseTabRow'),
                label: t.activityKindPayLater,
                value: t.expenseOnTab(info.tab.name),
                sub: t.expenseTabPaidOf(
                  CurrencyFormatter.format(info.paid, code: info.tab.currency),
                  CurrencyFormatter.format(
                    expense.amount,
                    code: info.tab.currency,
                  ),
                ),
                onTap: () => onOpenTab(info.tab.id),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: muted,
                ),
              ),
          ],
        ),
        if (receiptPath != null)
          _MissingReceipt(path: receiptPath, onRemove: onRemoveReceipt),
        const SizedBox(height: AppSpacing.md),
        _ActionRow(
          key: const Key('duplicateExpenseButton'),
          icon: Icons.copy_rounded,
          label: t.expenseDuplicate,
          onTap: busy ? null : onDuplicate,
        ),
        if (canMove)
          _ActionRow(
            key: const Key('moveExpenseBudgetButton'),
            icon: Icons.arrow_forward_rounded,
            label: t.expenseMoveToBudget,
            sub: billTitle == null ? null : PaidBill.moveRowHint,
            onTap: busy ? null : onMove,
          ),
        Builder(
          builder: (rowContext) => _ActionRow(
            key: const Key('deleteExpenseButton'),
            icon: Icons.delete_outline_rounded,
            label: t.expenseDeleteExpense,
            // Ink with its trash icon: crimson is kept for over (spec §1.1).
            destructive: true,
            onTap: busy
                ? null
                : () {
                    final box = rowContext.findRenderObject();
                    onDelete(
                      box is RenderBox && box.hasSize
                          ? box.localToGlobal(box.size.center(Offset.zero))
                          : null,
                    );
                  },
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: line.hair)),
          ),
          child: const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          expense.updatedAt.difference(expense.createdAt).inMinutes > 0
              ? t.expenseAddedEdited(
                  AppDates.dateTime(context, expense.createdAt),
                  AppDates.dateTime(context, expense.updatedAt),
                )
              : t.expenseAddedOn(AppDates.dateTime(context, expense.createdAt)),
          style: TextStyle(fontSize: 13, height: 1.35, color: muted),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
    if (padding case final padding?) return list(padding);
    return AppPageBody(builder: (context, padding) => list(padding));
  }
}

/// A pane's content swap: the next expense cross-fades in with an 8 dp
/// shift from the end side in 160 ms (ease-out) as the last one fades out;
/// at once with reduced motion. Only opacity and a translation move.
class _PaneSwap extends StatelessWidget {
  final Widget child;

  const _PaneSwap({required this.child});

  /// How far the arriving content travels.
  static const double shift = 8;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Hidden (another tab showing) or reduced motion: at once.
    final instant = !TickerMode.of(context) || AppMotion.isReduced(context);
    return AnimatedSwitcher(
      duration: instant ? Duration.zero : AppMotion.crossFade,
      switchInCurve: AppMotion.lineOut,
      switchOutCurve: AppMotion.lineOut,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) => Transform.translate(
            offset: Offset((1 - animation.value) * shift * (rtl ? -1 : 1), 0),
            child: child,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// A tag: a 1.5 dp `track` outline, no fill.
class _Tag extends StatelessWidget {
  final String tag;

  const _Tag({required this.tag});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: context.line.track, width: 1.5),
        borderRadius: AppSpacing.borderRadiusFull,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          ExpenseTag.label(tag),
          style: const TextStyle(
            fontSize: 13,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// One action as a row: a hairline above, the icon at the start, the words,
/// and a chevron at the end unless the row is destructive ([color]).
class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// A line under the label (muted), such as what the action can't undo.
  final String? sub;

  /// A destructive action: drawn in ink like the others (crimson is kept
  /// for over), but it has no chevron, as it opens nothing.
  final bool destructive;

  const _ActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.sub,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final enabled = onTap != null;
    final ink = theme.colorScheme.onSurface.withValues(
      alpha: enabled ? 1 : 0.38,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        highlightColor: line.raised,
        splashFactory: NoSplash.splashFactory,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: line.hair)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: ink),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        if (sub case final sub?)
                          Text(
                            sub,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!destructive)
                    ExcludeSemantics(
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 22,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The receipt fact, once its file is known to exist: "Open photo", or
/// "Receipt file is missing". Checked once per path off the build: a sync
/// check ran on every rebuild.
class _Receipt extends StatefulWidget {
  final String path;

  const _Receipt({required this.path});

  @override
  State<_Receipt> createState() => _ReceiptState();
}

class _ReceiptState extends State<_Receipt> {
  /// Null while checking.
  bool? _exists;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(covariant _Receipt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _check();
  }

  Future<void> _check() async {
    final path = widget.path;
    bool exists;
    try {
      exists = await File(path).exists();
    } catch (_) {
      exists = false;
    }
    if (mounted && path == widget.path) setState(() => _exists = exists);
  }

  void _open() {
    Navigator.of(context).push(
      AppPageTransitions.route<void>(
        context: context,
        builder: (_) => _ReceiptViewer(path: widget.path),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The link's 48 dp row is kept while the file is checked, and for
    // every answer, so nothing under the receipt moves when it arrives.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        widthFactor: 1,
        heightFactor: 1,
        child: _answer(),
      ),
    );
  }

  Widget _answer() {
    return switch (_exists) {
      null => const SizedBox.shrink(),
      true => LineTextLink(
        label: L10n.current.expenseOpenPhoto,
        onTap: _open,
        offset: 3,
      ),
      // Said in ink: the notice under the facts says why and offers Remove.
      false => Text(
        L10n.current.expenseNotOnPhone,
        textAlign: TextAlign.end,
        style: TextStyle(
          fontSize: 15,
          height: 1.45,
          fontWeight: FontWeight.w600,
        ),
      ),
    };
  }
}

/// Under the facts, when the receipt's photo isn't on this phone: the
/// plain notice with Remove receipt. Nothing while it is checked or found.
class _MissingReceipt extends StatefulWidget {
  final String path;
  final VoidCallback onRemove;

  const _MissingReceipt({required this.path, required this.onRemove});

  @override
  State<_MissingReceipt> createState() => _MissingReceiptState();
}

class _MissingReceiptState extends State<_MissingReceipt> {
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(covariant _MissingReceipt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _check();
  }

  Future<void> _check() async {
    final path = widget.path;
    bool exists;
    try {
      exists = await File(path).exists();
    } catch (_) {
      exists = false;
    }
    if (mounted && path == widget.path) setState(() => _missing = !exists);
  }

  @override
  Widget build(BuildContext context) {
    if (!_missing) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: MissingReceiptNotice(onRemove: widget.onRemove),
    );
  }
}

/// The receipt photo on its own screen, to pinch and pan.
class _ReceiptViewer extends StatelessWidget {
  final String path;

  const _ReceiptViewer({required this.path});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.expenseReceipt)),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 5,
          child: Center(
            child: ReceiptPhoto(
              path: path,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  Text(context.l10n.expenseReceiptUnavailable),
            ),
          ),
        ),
      ),
    );
  }
}
