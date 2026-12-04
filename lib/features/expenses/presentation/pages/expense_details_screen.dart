import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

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
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/router/app_router.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../pay_later/domain/entities/pay_later_tab.dart';
import '../../../pay_later/domain/entities/purchase_change_impact.dart';
import '../../../pay_later/presentation/widgets/purchase_impact_dialog.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../dashboard/domain/usecases/get_day_targets_usecase.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_event.dart';
import '../bloc/expense_state.dart';
import '../widgets/expense_undo.dart';
import '../widgets/move_expense_sheet.dart';
import '../widgets/paid_bill.dart';
import '../widgets/receipt_photo.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/dates/date_range_format.dart';

/// One expense, C4 "Facts first": the amount, what it was and its budget,
/// then its facts (date, time, tags, receipt, bill, tab) as rows, and
/// duplicate, move and delete as rows below.
///
/// Delete asks nothing: the screen closes and "Undo" is offered for a few
/// seconds, the same as swiping a row away in the list. A purchase on a Pay
/// later tab with payment money on it is the exception: the delete says
/// where that money goes and asks first, with no Undo after.
class ExpenseDetailsScreen extends StatefulWidget {
  final String expenseId;

  const ExpenseDetailsScreen({super.key, required this.expenseId});

  @override
  State<ExpenseDetailsScreen> createState() => _ExpenseDetailsScreenState();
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
      if (mounted) setState(() => _dayTarget = target);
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

  Future<void> _loadTabInfo() async {
    try {
      final info = await context.read<ExpenseBloc>().tabPurchases.tabInfoFor(
        widget.expenseId,
      );
      if (!mounted) return;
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

  /// Deletes at once with Undo, unless the expense is a tab purchase with
  /// payment money on it: then it says where that money goes, asks, and
  /// offers no Undo. A failed check deletes nothing.
  Future<void> _delete(ExpenseEntity expense) async {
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
    if (expense == null || id == null) return;
    PaidBill.titleOf(expense).then((title) {
      if (mounted && _billId == id) setState(() => _billTitle = title);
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
      ),
    );
  }

  void _leave() {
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
          ExpenseUndo.offer(messenger, deleted, link: link);
        } else {
          AppSnack.showOn(messenger, 'Expense deleted');
        }
        return;
      }
      if (state.lastAction == ExpenseAction.updated && _moving != null) {
        final (:name, :original) = _moving!;
        _moving = null;
        AppHaptics.confirm();
        final bloc = context.read<ExpenseBloc>();
        // The stored row: a move unlinks a bill payment from its bill.
        bloc.add(ExpenseLoadById(original.id));
        ExpenseUndo.offerMoved(
          messenger,
          original,
          to: name,
          onUndone: () {
            if (mounted) bloc.add(ExpenseLoadById(original.id));
          },
        );
      }
    } else if (state.status == ExpenseBlocStatus.error) {
      // A failed read shows the error view with a retry, not "not found"
      // and a toast. A missing expense says so once, in the empty state.
      final openFailed =
          state.expense == null &&
          state.message == ExpenseBloc.openFailedMessage;
      setState(() {
        _deleting = false;
        _moving = null;
        _openFailed = openFailed;
      });
      if (state.expense != null) {
        AppSnack.showOn(
          messenger,
          state.message ?? "Couldn't finish that. Try again.",
        );
      }
      context.read<ExpenseBloc>().add(const ExpenseClearMessage());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense'),
        actions: [
          BlocBuilder<ExpenseBloc, ExpenseState>(
            builder: (context, state) {
              final expense = state.expense;
              if (expense == null) return const SizedBox.shrink();
              return IconButton(
                key: const Key('editExpenseButton'),
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit expense',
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
          ),
        ],
      ),
      body: BlocConsumer<ExpenseBloc, ExpenseState>(
        listener: _onState,
        builder: (context, state) {
          final Widget child;
          final expense = state.expense;
          if (expense != null && _dayTargetFor != expense.id) {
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
              title: "Couldn't open this expense",
              message: "It's still on this device. Try again in a moment.",
              onRetry: () {
                setState(() => _openFailed = false);
                context.read<ExpenseBloc>().add(
                  ExpenseLoadById(widget.expenseId),
                );
              },
            );
          } else if (expense == null) {
            child = EmptyState(
              key: const ValueKey('missing'),
              icon: Icons.receipt_long_outlined,
              title: 'Expense not found',
              message: 'It may have been deleted on another screen.',
              actionLabel: 'Back to expenses',
              actionIcon: Icons.arrow_back_rounded,
              onAction: _leave,
            );
          } else {
            child = _Details(
              key: const ValueKey('details'),
              expense: expense,
              category: _categoryFor(state.categories, expense.categoryId),
              budget: _budgetFor(expense),
              billTitle: expense.billId == null ? null : _billTitle,
              tabInfo: _tabInfo,
              dayTarget: _dayTarget,
              onOpenTab: (tabId) async {
                await context.pushUnique('${AppRouter.payLaterPath}/$tabId');
                // A payment made there changes "paid X of Y" here.
                if (mounted) _loadTabInfo();
              },
              canMove: _budgets.any(
                (b) => b.id != expense.budgetId && !b.isArchived,
              ),
              busy: state.isBusy || _deleting,
              onDuplicate: () =>
                  context.pushUnique('/app/expenses/add?copy=${expense.id}'),
              onMove: () => _moveToAnotherBudget(expense),
              onDelete: () => _delete(expense),
            );
          }
          return AppStateSwitcher(child: child);
        },
      ),
    );
  }
}

/// Notes up to this long show whole as the title.
const int _titleNoteLength = 80;

/// C4 "Facts first": the amount as the big figure, what it was and where
/// it came from, its facts as rows, then Duplicate, Move and Delete as rows.
class _Details extends StatelessWidget {
  final ExpenseEntity expense;
  final ExpenseCategory? category;
  final BudgetEntity? budget;

  /// The bill the expense paid; null when none (or not known).
  final String? billTitle;
  final ({PayLaterTab tab, double paid})? tabInfo;
  final DayTarget? dayTarget;
  final ValueChanged<String> onOpenTab;
  final bool canMove;
  final bool busy;
  final VoidCallback onDuplicate;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  const _Details({
    super.key,
    required this.expense,
    required this.category,
    required this.budget,
    required this.billTitle,
    required this.tabInfo,
    this.dayTarget,
    required this.onOpenTab,
    required this.canMove,
    required this.busy,
    required this.onDuplicate,
    required this.onMove,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final muted = theme.colorScheme.onSurfaceVariant;
    final categoryName = category?.name ?? 'Uncategorised';
    final note = expense.note?.trim();
    final hasNote = note != null && note.isNotEmpty;
    final budgetName = budget?.name ?? 'Unknown budget';
    final receiptPath = expense.receiptImagePath;
    final currency = budget?.currency;
    final mutedBody = TextStyle(fontSize: 15, height: 1.45, color: muted);

    return AppPageBody(
      builder: (context, padding) => ListView(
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
            hasNote ? '$categoryName, from $budgetName' : 'From $budgetName',
            style: mutedBody,
          ),
          const SizedBox(height: AppSpacing.md),
          FactRows(
            rows: [
              FactRow(label: 'Date', value: AppDates.fullDay(expense.date)),
              FactRow(
                label: 'Time',
                value: AppDates.time(context, expense.time),
              ),
              if (dayTarget case final target? when target.target > 0)
                FactRow(
                  label: 'Share of the day',
                  value:
                      '${(expense.amount / target.target * 100).round()}% of '
                      '${AppMoney.format(target.target, currency: currency, floored: true)}',
                ),
              // A short note is already the title; only a long one, which
              // the title may cut short, is repeated here in full.
              if (hasNote && note.length > _titleNoteLength)
                FactRow(label: 'Note', value: note),
              if (expense.tags.isNotEmpty)
                FactRow(
                  label: 'Tags',
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [for (final tag in expense.tags) _Tag(tag: tag)],
                  ),
                ),
              if (receiptPath != null)
                FactRow(
                  label: 'Receipt',
                  child: _Receipt(path: receiptPath),
                ),
              if (billTitle != null)
                FactRow(label: 'Paid bill', value: billTitle),
              if (tabInfo case final info?)
                FactRow(
                  key: const Key('expenseTabRow'),
                  label: 'Pay later',
                  value: 'On ${info.tab.name}',
                  sub:
                      'paid ${CurrencyFormatter.format(info.paid, code: info.tab.currency)} '
                      'of ${CurrencyFormatter.format(expense.amount, code: info.tab.currency)}',
                  onTap: () => onOpenTab(info.tab.id),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: muted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _ActionRow(
            key: const Key('duplicateExpenseButton'),
            icon: Icons.copy_rounded,
            label: 'Duplicate',
            onTap: busy ? null : onDuplicate,
          ),
          if (canMove)
            _ActionRow(
              key: const Key('moveExpenseBudgetButton'),
              icon: Icons.arrow_forward_rounded,
              label: 'Move to another budget',
              onTap: busy ? null : onMove,
            ),
          _ActionRow(
            key: const Key('deleteExpenseButton'),
            icon: Icons.delete_outline_rounded,
            label: 'Delete expense',
            color: line.over,
            onTap: busy ? null : onDelete,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: line.hair)),
            ),
            child: const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Added ${AppDates.dateTime(context, expense.createdAt)}'
            '${expense.updatedAt.difference(expense.createdAt).inMinutes > 0 ? ', edited ${AppDates.dateTime(context, expense.updatedAt)}' : ''}',
            style: TextStyle(fontSize: 13, height: 1.35, color: muted),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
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
          '#$tag',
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

  /// The ink of a destructive action; it then has no chevron.
  final Color? color;

  const _ActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final enabled = onTap != null;
    final ink = (color ?? theme.colorScheme.onSurface).withValues(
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
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ),
                  if (color == null)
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
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _ReceiptViewer(path: widget.path),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final over = context.line.over;
    return switch (_exists) {
      null => const SizedBox(height: 22),
      true => LineTextLink(label: 'Open photo', onTap: _open, offset: 3),
      false => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: AppSizes.iconSm, color: over),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              'Receipt file is missing',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: over,
              ),
            ),
          ),
        ],
      ),
    };
  }
}

/// The receipt photo on its own screen, to pinch and pan.
class _ReceiptViewer extends StatelessWidget {
  final String path;

  const _ReceiptViewer({required this.path});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt')),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 5,
          child: Center(
            child: ReceiptPhoto(
              path: path,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Text('Receipt unavailable'),
            ),
          ),
        ),
      ),
    );
  }
}
