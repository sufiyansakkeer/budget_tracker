import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../pay_later/presentation/widgets/tab_branch_line.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../domain/entities/bill_entity.dart';
import '../../domain/entities/bill_enums.dart';
import '../../domain/repository/bill_repository.dart';
import '../bloc/bill_bloc.dart';
import '../bloc/bill_event.dart';
import '../bloc/bill_state.dart';
import 'bill_budget_link.dart';
import 'bill_payment_dialogs.dart';
import 'bill_widgets.dart';
import '../pay/bill_pay_sheet.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/widgets/app_window.dart';

/// One bill: what it is and the amount on one surface with its facts
/// (paid from, due, repeats, reminder), then the pay actions together right
/// under it, the payment history and delete.
///
/// On a wide window the same details fill Plan → Bills' details pane
/// ([pane]): no Scaffold of its own, a header row instead of the app bar,
/// the content at most [AppWindow.detailMaxWidth] wide, and a newly
/// picked bill cross-fades in.
class BillDetailsScreen extends StatefulWidget {
  final String billId;

  /// Shown in a pane of a wide layout rather than as its own screen.
  final BillDetailsPane? pane;

  /// Opened from the bill's reminder: Mark paid is the page's one filled
  /// action, and this bill's stop is marked as the page arrives.
  final bool fromReminder;

  /// Opened from the reminder's Mark paid: the pay sheet opens once the
  /// bill is read, if it is still unpaid.
  final bool payOnArrival;

  const BillDetailsScreen({
    super.key,
    required this.billId,
    this.pane,
    this.fromReminder = false,
    this.payOnArrival = false,
  });

  /// Where a bill reminder leads: this bill, opened [fromReminder]; with
  /// [pay] (the reminder's Mark paid) its pay sheet opens too.
  static String reminderLocation(String billId, {bool pay = false}) =>
      '/app/bills/$billId?from=reminder${pay ? '&pay=1' : ''}';

  /// "Now", for how overdue the bill is; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<BillDetailsScreen> createState() => _BillDetailsScreenState();
}

/// How the details sit in a pane of Bills' wide layout.
class BillDetailsPane {
  /// Back to the list, when the details replace it in a single pane; null
  /// beside the list.
  final VoidCallback? onBack;

  /// The bill was deleted or can't be found: the pane lets go of it.
  final VoidCallback onClosed;

  const BillDetailsPane({this.onBack, required this.onClosed});

  /// The content's start inset: clear of Back's target when it shows.
  double get start => onBack == null ? 32 : 40;
}

class _BillDetailsScreenState extends State<BillDetailsScreen> {
  List<BillPaymentRecord> _payments = const [];

  /// The bill [_payments] belong to (a pane moves from bill to bill).
  String? _paymentsBillId;
  bool _paymentsFailed = false;
  bool _deleting = false;

  /// The bill couldn't be read (as opposed to no longer existing).
  bool _openFailed = false;

  /// The pay sheet [BillDetailsScreen.payOnArrival] asks for was offered.
  bool _payOffered = false;
  Map<String, BudgetEntity> _budgetsById = const {};
  bool _budgetsLoaded = false;
  StreamSubscription<void>? _budgetSubscription;

  @override
  void initState() {
    super.initState();
    context.read<BillBloc>().add(BillLoadById(widget.billId));
    _loadPayments();
    _loadBudgets();
    _budgetSubscription = RefreshBuses.budgets.changes.listen((_) {
      if (mounted) _loadBudgets();
    });
  }

  @override
  void didUpdateWidget(BillDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A pane picked another bill: the last one stays until this one lands.
    if (oldWidget.billId != widget.billId) {
      _openFailed = false;
      _deleting = false;
      context.read<BillBloc>().add(BillLoadById(widget.billId));
      _loadPayments();
    }
  }

  @override
  void dispose() {
    _budgetSubscription?.cancel();
    super.dispose();
  }

  /// Names the budget the bill is paid from.
  Future<void> _loadBudgets() async {
    try {
      final budgets = await getIt<ManageBudgetUseCase>().getAll();
      if (!mounted) return;
      setState(() {
        _budgetsById = {for (final b in budgets) b.id: b};
        _budgetsLoaded = true;
      });
    } catch (e) {
      // The "Paid from" line falls back to a neutral label.
      debugPrint('[error] Loading budgets for a bill: $e');
    }
  }

  /// "Paid from" value: the budget label, "Not linked", or a fallback when
  /// the budget can't be named.
  String _paidFromLabel(BillEntity bill) {
    final id = bill.budgetId;
    if (id == null) return BillBudgetLink.notLinked;
    final budget = _budgetsById[id];
    if (budget != null) {
      return BillBudgetLink.budgetLabel(budget, BillDetailsScreen.clock());
    }
    return _budgetsLoaded ? 'A budget that no longer exists' : 'A budget';
  }

  Future<void> _loadPayments() async {
    final id = widget.billId;
    try {
      final payments = await getIt<BillRepository>().getBillPayments(id);
      if (!mounted || id != widget.billId) return;
      setState(() {
        _payments = payments;
        _paymentsBillId = id;
        _paymentsFailed = false;
      });
    } catch (e) {
      debugPrint('[error] Loading bill payments: $e');
      if (mounted && id == widget.billId) {
        setState(() {
          _paymentsBillId = id;
          _paymentsFailed = true;
        });
      }
    }
  }

  /// A pane's content: [BillDetailsPane.start] in, at most
  /// [AppWindow.detailMaxWidth] wide, clear of the window's insets.
  EdgeInsets _panePadding(BuildContext context, BillDetailsPane pane) {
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

  Future<void> _confirmDelete(BillEntity bill) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Delete this bill?',
      message:
          '"${bill.title}" and its scheduled reminders will be removed. '
          'Expenses you already recorded are kept.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      setState(() => _deleting = true);
      context.read<BillBloc>().add(BillDelete(bill.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pane = widget.pane;
    final edit = BlocBuilder<BillBloc, BillState>(
      builder: (context, state) {
        final bill = state.selectedBill;
        if (bill == null || bill.id != widget.billId) {
          return const SizedBox.shrink();
        }
        return IconButton(
          key: const Key('editBillButton'),
          icon: const Icon(Icons.edit_outlined),
          tooltip: 'Edit bill',
          onPressed: state.isBusy
              ? null
              : () => context.pushUnique('/app/bills/edit/${bill.id}'),
        );
      },
    );
    final padding = pane == null ? null : _panePadding(context, pane);
    final body = _body(context, padding);
    if (pane == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bill'), actions: [edit]),
        body: body,
      );
    }
    // A pane: the header row is the app bar, in line with the content.
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: padding!.left - (pane.onBack == null ? 0 : 12),
            right: padding.right - 12,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                if (pane.onBack case final onBack?)
                  IconButton(
                    key: const Key('billPaneBack'),
                    icon: const BackButtonIcon(),
                    tooltip: 'Back to Bills',
                    onPressed: onBack,
                  ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Bill',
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

  Widget _body(BuildContext context, EdgeInsets? panePadding) {
    final pane = widget.pane;
    return BlocConsumer<BillBloc, BillState>(
      listener: (context, state) {
        if (state.status == BillBlocStatus.success) {
          AppHaptics.confirm();
          final wasDelete = _deleting;
          final bloc = context.read<BillBloc>();
          final messenger = ScaffoldMessenger.of(context);
          final message =
              state.message ?? (wasDelete ? 'Bill deleted' : 'Updated');
          final undo = state.undo;
          bloc.add(const BillClearMessage());
          // After a delete the Undo outlives this screen (it pops below).
          if (undo == null) {
            AppSnack.present(messenger, AppSnack.bar(message));
          } else {
            BillPaymentDialogs.presentUndo(
              message: message,
              bloc: bloc,
              undo: undo,
              messenger: messenger,
            );
          }
          if (wasDelete) {
            if (pane != null) {
              pane.onClosed();
            } else if (context.canPop()) {
              context.pop();
            }
          } else {
            _loadPayments();
          }
        } else if (state.status == BillBlocStatus.loaded &&
            widget.payOnArrival &&
            !_payOffered &&
            state.selectedBill?.id == widget.billId) {
          _payOffered = true;
          final bill = state.selectedBill!;
          if (!bill.isPaid) BillPaySheet.show(context, bill);
        } else if (state.status == BillBlocStatus.error) {
          // A failed read shows the error view with a retry, not "not
          // found" and a toast.
          final openFailed =
              state.selectedBill?.id != widget.billId &&
              state.message == BillBloc.openFailedMessage;
          setState(() {
            _deleting = false;
            _openFailed = openFailed;
          });
          // A pane whose bill is gone lets go of it, quietly: the list
          // picks the next one.
          if (pane != null &&
              !openFailed &&
              state.selectedBill?.id != widget.billId) {
            context.read<BillBloc>().add(const BillClearMessage());
            pane.onClosed();
            return;
          }
          if (!openFailed) {
            AppSnack.show(
              context,
              state.message ?? "Couldn't finish that. Try again.",
            );
          }
          context.read<BillBloc>().add(const BillClearMessage());
        }
      },
      builder: (context, state) {
        // In a pane the last bill stays until the picked one lands.
        final shown = pane == null || state.selectedBill?.id == widget.billId
            ? state.selectedBill
            : (state.status == BillBlocStatus.loading
                  ? state.selectedBill
                  : null);
        final Widget child;
        if (state.status == BillBlocStatus.loading && shown == null) {
          child = const FormSkeleton(key: ValueKey('loading'), rows: 4);
        } else if (shown?.id != widget.billId && _openFailed) {
          child = ErrorState(
            key: const ValueKey('error'),
            title: "Couldn't open this bill",
            message: "It's still on this device. Try again in a moment.",
            onRetry: () {
              setState(() => _openFailed = false);
              context.read<BillBloc>().add(BillLoadById(widget.billId));
            },
          );
        } else if (shown == null && pane != null) {
          // Gone: the list picks the next bill.
          child = const SizedBox.shrink(key: ValueKey('gone'));
        } else if (shown == null) {
          child = EmptyState(
            key: const ValueKey('missing'),
            icon: Icons.receipt_long_outlined,
            title: 'Bill not found',
            message: 'It may have been deleted.',
            actionLabel: 'Back to bills',
            actionIcon: Icons.arrow_back_rounded,
            onAction: () =>
                context.canPop() ? context.pop() : context.go('/app/bills'),
          );
        } else {
          final bill = shown;
          final linkedBudget = bill.budgetId == null
              ? null
              : _budgetsById[bill.budgetId];
          final ownPayments = _paymentsBillId == bill.id;
          child = _Details(
            key: ValueKey(pane == null ? 'details' : 'details_${bill.id}'),
            bill: bill,
            paidFrom: _paidFromLabel(bill),
            setAside: BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
              bill,
              linkedBudget,
              BillDetailsScreen.clock(),
            ),
            padding: panePadding,
            fromReminder: widget.fromReminder,
            payments: ownPayments ? _payments : const [],
            paymentsFailed: ownPayments && _paymentsFailed,
            busy: state.isBusy,
            onMarkPaid: () => bill.budgetId == null
                ? BillPaymentDialogs.markPaid(context, bill)
                : BillPaymentDialogs.paidOutsideBudget(
                    context,
                    bill,
                    budget: linkedBudget,
                    today: BillDetailsScreen.clock(),
                  ),
            onMarkPaidAndExpense: () => BillPaySheet.show(context, bill),
            onMarkUnpaid: () => BillPaymentDialogs.markUnpaid(context, bill),
            onChangeBudget: () =>
                context.pushUnique('/app/bills/edit/${bill.id}'),
            onDelete: () => _confirmDelete(bill),
          );
        }
        if (pane != null) return _BillPaneSwap(child: child);
        return AppStateSwitcher(child: child);
      },
    );
  }
}

/// A pane's content swap: the next bill cross-fades in with an 8 dp shift
/// from the end side in 160 ms (ease-out) as the last one fades out; at
/// once with reduced motion. Only opacity and a translation move.
class _BillPaneSwap extends StatelessWidget {
  final Widget child;

  const _BillPaneSwap({required this.child});

  /// How far the arriving content travels.
  static const double shift = 8;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final instant = !TickerMode.of(context) || AppMotion.isReduced(context);
    return AnimatedSwitcher(
      duration: instant ? Duration.zero : AppMotion.crossFade,
      switchInCurve: AppMotion.lineOut,
      switchOutCurve: AppMotion.lineOut,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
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

/// The amount, the bill and where it is
/// paid from; a line down its payments to this bill (with its actions) and
/// the next date; then its facts, and Delete.
class _Details extends StatelessWidget {
  final BillEntity bill;
  final String paidFrom;

  /// Its linked budget sets this occurrence aside today
  /// ([BillOccurrenceEnumerator.setsAsideCurrentOccurrence]), as Home and
  /// the Bills list decide it: not when that budget is archived, deleted,
  /// ended or in another currency.
  final bool setAside;

  /// A pane's padding; null on its own screen, where the page body centres
  /// the content.
  final EdgeInsets? padding;

  /// Opened from the bill's reminder ([BillDetailsScreen.fromReminder]).
  final bool fromReminder;
  final List<BillPaymentRecord> payments;
  final bool paymentsFailed;
  final bool busy;

  /// Plain mark-paid: "Mark as paid" for an unlinked bill, "Paid outside
  /// this budget" for a linked one.
  final VoidCallback onMarkPaid;
  final VoidCallback onMarkPaidAndExpense;
  final VoidCallback onMarkUnpaid;
  final VoidCallback onChangeBudget;
  final VoidCallback onDelete;

  const _Details({
    super.key,
    required this.bill,
    required this.paidFrom,
    required this.setAside,
    this.padding,
    this.fromReminder = false,
    required this.payments,
    required this.paymentsFailed,
    required this.busy,
    required this.onMarkPaid,
    required this.onMarkPaidAndExpense,
    required this.onMarkUnpaid,
    required this.onChangeBudget,
    required this.onDelete,
  });

  /// "monthly", "every 2 months", "one-time".
  static String _repeats(BillEntity bill) => !bill.isRecurring
      ? 'one-time'
      : bill.recurrenceInterval > 1
      ? 'every ${bill.recurrenceInterval} '
            '${bill.recurrenceType.label.toLowerCase().replaceAll('ly', 's')}'
      : bill.recurrenceType.label.toLowerCase();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final linked = bill.budgetId != null;
    final mutedBody = TextStyle(fontSize: 15, height: 1.45, color: muted);
    final history = [...payments]
      ..sort((a, b) => a.paidDate.compareTo(b.paidDate));

    Widget list(EdgeInsets padding) => ListView(
      padding: padding,
      children: [
        const SizedBox(height: AppSpacing.sm),
        AppMoney(
          amount: bill.amount,
          currency: bill.currency,
          split: true,
          style: type.figure.copyWith(color: ink),
        ),
        const SizedBox(height: 6),
        Text(
          bill.title,
          style: const TextStyle(
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          '${bill.category.label}, ${_repeats(bill)}'
          '${linked ? ' from $paidFrom' : ''}',
          style: mutedBody,
        ),
        const SizedBox(height: 20),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: 'Payments and the next due date',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, payment) in history.indexed)
                _Stop(
                  first: i == 0,
                  marker: const BranchDot(mark: BranchMark.paid),
                  child: _StopWords(
                    title: 'Paid ${AppDates.day(payment.paidDate)}',
                    value: AppMoney.format(
                      payment.amount,
                      currency: payment.currency,
                    ),
                  ),
                ),
              if (paymentsFailed)
                _Stop(
                  first: history.isEmpty,
                  marker: const BranchDot(mark: BranchMark.older),
                  child: _StopWords(
                    title: "Couldn't load payment history.",
                    muted: true,
                  ),
                ),
              _Stop(
                first: history.isEmpty && !paymentsFailed,
                last: !bill.repeats,
                raised: true,
                arrive: fromReminder,
                marker: bill.isPaid
                    ? const BranchDot(mark: BranchMark.paid, size: 16)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Set aside: the filled bill square; not set
                          // aside (not linked, or its budget can't): the
                          // dashed square, as on Home.
                          MoneyShape(
                            kind: setAside
                                ? MoneyShapeKind.bill
                                : MoneyShapeKind.branch,
                          ),
                          if (bill.status == BillStatus.overdue) ...[
                            const SizedBox(width: 4),
                            const MoneyShape(kind: MoneyShapeKind.over),
                          ],
                        ],
                      ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StopWords(
                      title: _thisTitle(bill),
                      titleColor: bill.status == BillStatus.overdue
                          ? line.over
                          : null,
                      subtitle: bill.isPaid
                          ? null
                          : setAside
                          ? 'Set aside from $paidFrom until it’s paid'
                          : 'Not set aside',
                    ),
                    const SizedBox(height: 10),
                    _actions(),
                  ],
                ),
              ),
              if (bill.repeats)
                _Stop(
                  last: true,
                  dashed: true,
                  marker: const MoneyShape(kind: MoneyShapeKind.branch),
                  child: _StopWords(
                    title: 'Then ${AppDates.day(bill.nextDueDate)}',
                    subtitle: 'The next one appears when this is paid',
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FactRows(
          rows: [
            FactRow(
              key: const ValueKey('paidFrom'),
              label: 'Paid from',
              value: paidFrom,
              trailing: LineTextLink(
                label: 'Change',
                onTap: busy ? null : onChangeBudget,
                offset: 3,
              ),
            ),
            FactRow(
              label: 'Due time',
              value: bill.dueTime == null
                  ? BillVisuals.defaultDueTime.format(context)
                  : TimeOfDay(
                      hour: bill.dueTime!.hour,
                      minute: bill.dueTime!.minute,
                    ).format(context),
              sub: bill.dueTime == null ? 'the default' : null,
            ),
            FactRow(
              label: 'Reminder',
              value: !bill.reminderEnabled
                  ? 'Off'
                  : bill.reminderOffsetDays == 0
                  ? 'On the due date'
                  : '${bill.reminderOffsetDays} '
                        '${bill.reminderOffsetDays == 1 ? 'day' : 'days'} before',
            ),
            if (bill.note != null && bill.note!.trim().isNotEmpty)
              FactRow(label: 'Note', value: bill.note!.trim()),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Align(
          alignment: AlignmentDirectional.centerStart,
          // Ink with its trash icon, as Delete expense is: crimson is kept
          // for over (spec §1.1).
          child: LineOutlineButton(
            key: const Key('billDetailsDelete'),
            label: 'Delete bill',
            icon: Icons.delete_outline_rounded,
            onPressed: busy ? null : onDelete,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Added ${AppDates.dayWithYear(bill.createdAt)}',
          style: TextStyle(fontSize: 13, height: 1.35, color: muted),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
    final pane = padding;
    if (pane != null) return list(pane);
    return AppPageBody(builder: (context, padding) => list(padding));
  }

  /// "Due Tue 15 Dec, in 6 days", "Overdue since Tue 15 Dec", "Paid 15 Dec".
  static String _thisTitle(BillEntity bill) {
    if (bill.isPaid) {
      return bill.paidDate == null
          ? 'Paid'
          : 'Paid ${AppDates.day(bill.paidDate!)}';
    }
    final now = BillDetailsScreen.clock();
    final due = AppDates.weekday(bill.dueDate, now: now);
    final n = calendarDaysBetween(now, bill.dueDate);
    if (n < 0) return 'Overdue since $due';
    return 'Due $due, ${switch (n) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'in $n days',
    }}';
  }

  /// Paying, in this bill's row. The paid and unpaid sets cross-fade and
  /// the block resizes, so marking a bill paid reads as one change.
  Widget _actions() {
    final Widget child = bill.isPaid
        ? Align(
            key: const ValueKey('paidActions'),
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              label: 'Mark unpaid',
              icon: Icons.undo_rounded,
              onPressed: busy ? null : onMarkUnpaid,
            ),
          )
        // Paying is adding an expense (the pay sheet). Marking it paid
        // with no expense is the text link: for a linked bill that
        // releases the money set aside without spending it.
        : Column(
            key: ValueKey(
              bill.budgetId != null ? 'linkedUnpaidActions' : 'unpaidActions',
            ),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Arriving from the reminder, paying is what the person came
              // for: it is the page's one filled action.
              if (fromReminder)
                FilledButton.icon(
                  key: const Key('billDetailsMarkPaid'),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Mark paid'),
                  onPressed: busy ? null : onMarkPaidAndExpense,
                )
              else
                LineOutlineButton(
                  key: const Key('billDetailsMarkPaid'),
                  label: 'Mark paid',
                  icon: Icons.check_rounded,
                  onPressed: busy ? null : onMarkPaidAndExpense,
                ),
              LineTextLink(
                label: bill.budgetId != null
                    ? 'Paid outside this budget'
                    : 'Mark paid without an expense',
                onTap: busy ? null : onMarkPaid,
              ),
            ],
          );
    return Builder(
      builder: (context) => AppAnimatedSize(
        duration: AppMotion.respectReducedMotion(context, AppMotion.medium),
        curve: AppMotion.standardCurve,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: AppMotion.respectReducedMotion(context, AppMotion.standard),
          switchInCurve: AppMotion.enter,
          switchOutCurve: AppMotion.exit,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.topStart,
            children: [...previous, ?current],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// One stop on the bill's line: the 4 dp `spent` rail down its start (a
/// dashed `track` rail when [dashed]), its [marker] on the rail and its
/// words after 36 dp. The rail starts at the first stop's marker and ends
/// at the last's. A [raised] stop (this bill) sits on a `raised` fill;
/// with [arrive] (opened from its reminder) the fill starts with a 2 dp ink
/// edge that fades over 300 ms, none with reduced motion.
class _Stop extends StatelessWidget {
  final Widget marker;
  final Widget child;
  final bool first;
  final bool last;
  final bool raised;
  final bool arrive;
  final bool dashed;

  const _Stop({
    required this.marker,
    required this.child,
    this.first = false,
    this.last = false,
    this.raised = false,
    this.arrive = false,
    this.dashed = false,
  });

  /// Where a marker's centre sits below the stop's top.
  static const double _markTop = 24;

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: raised ? 6 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (!(first && last))
            PositionedDirectional(
              start: 8,
              width: 4,
              top: first ? _markTop : (raised ? -6 : 0),
              bottom: last ? null : (raised ? -6 : 0),
              height: last ? _markTop + (raised ? 6 : 0) : null,
              child: dashed
                  ? CustomPaint(painter: _DashPainter(color: line.track))
                  : ColoredBox(color: line.spent),
            ),
          if (raised)
            PositionedDirectional(
              start: 28,
              end: 0,
              top: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: line.raised,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          if (raised && arrive && !AppMotion.isReduced(context))
            PositionedDirectional(
              start: 28,
              end: 0,
              top: 0,
              bottom: 0,
              child: TweenAnimationBuilder<double>(
                key: const Key('billStopArrival'),
                tween: Tween(begin: 1, end: 0),
                duration: AppMotion.emphasized,
                curve: AppMotion.lineOut,
                builder: (context, edge, _) => DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: edge),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          PositionedDirectional(
            start: 0,
            width: 20,
            top: _markTop - 12,
            height: 24,
            child: OverflowBox(
              maxWidth: 48,
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 2),
                child: marker,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              raised ? 44 : 36,
              raised ? 12 : 4,
              raised ? 12 : 0,
              raised ? 12 : 4,
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// A 4 dp rail in dashes: the next date isn't here yet.
class _DashPainter extends CustomPainter {
  final Color color;

  const _DashPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 0.0; y < size.height; y += 8) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, (size.height - y).clamp(0, 4)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// A stop's words: the title, an optional muted line under it, and an
/// optional figure at the end.
class _StopWords extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? value;
  final Color? titleColor;
  final bool muted;

  const _StopWords({
    required this.title,
    this.subtitle,
    this.value,
    this.titleColor,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final mutedInk = theme.colorScheme.onSurfaceVariant;
    final type = context.appTypography;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
                      color: titleColor ?? (muted ? mutedInk : ink),
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: mutedInk,
                      ),
                    ),
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 12),
              Text(
                value!,
                semanticsLabel: CurrencyFormatter.forSpeech(value!),
                style: AppTypography.figureAt(
                  type.moneyBody,
                  size: 15,
                  weight: FontWeight.w700,
                ).copyWith(color: ink),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
