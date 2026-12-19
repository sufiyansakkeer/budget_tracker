import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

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
import '../../../../core/widgets/change_motion.dart';
import '../widgets/bill_line_motion.dart';
import '../widgets/bill_list_motion.dart';
import '../../../../l10n/l10n.dart';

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

class _BillDetailsScreenState extends State<BillDetailsScreen>
    with TickerProviderStateMixin {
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

  // ---- The paid ending (spec: the line steps on) ----

  /// The line's pieces, measured across a change so they glide.
  final BillFlipBoard _board = BillFlipBoard();

  /// The raised fill of each bill's own stop (a pane cross-fades from one
  /// bill to the next, both on screen for a moment).
  final Map<String, GlobalKey> _fillKeys = {};
  GlobalKey get _fillKey => _fillKeyOf(widget.billId);
  GlobalKey _fillKeyOf(String billId) =>
      _fillKeys.putIfAbsent(billId, GlobalKey.new);

  /// The ending's beats, on frames.
  late final AnimationController _timeline;
  List<(int, VoidCallback)> _beats = const [];
  int _nextBeat = 0;

  /// The raised fill moving to the next stop.
  late final AnimationController _fill;
  Rect? _fillFrom;

  /// The rail drawing solid down to the next stop.
  late final AnimationController _rail;
  late final CurvedAnimation _railCurve;
  String? _railStop;
  bool _railBelowMarker = false;

  /// The next date's old words, fading where they were.
  late final AnimationController _ghost;
  late final Animation<double> _ghostOpacity;
  ({Rect from, String title, String subtitle})? _ghostWords;

  _DetailsEnding? _ending;

  /// What the page keeps showing until the payments it changes have been
  /// read again (so nothing arrives a beat late), at most [_loadHold].
  _Shown? _frozen;
  _Shown? _lastShown;
  Timer? _holdCap;
  static const Duration _loadHold = Duration(seconds: 2);

  /// What each payment made on this visit did, under its stop.
  final Map<String, String> _effects = {};

  /// The stop a payment made on this visit came from (its occurrence).
  final Map<String, String> _occOf = {};

  /// Payments older than the last three fold into one row; frozen per bill
  /// for the visit so a payment doesn't reshuffle the line.
  int? _foldHidden;
  String? _foldFor;
  bool _foldOpen = false;

  @override
  void initState() {
    super.initState();
    _timeline = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
      animationBehavior: AnimationBehavior.preserve,
    )..addListener(_onTimeline);
    _fill = AnimationController(
      vsync: this,
      duration: BillFillMove.duration,
      value: 1,
    )..addStatusListener(_onFillStatus);
    _rail = AnimationController(
      vsync: this,
      duration: BillFillMove.duration,
      value: 1,
    )..addStatusListener(_onRailStatus);
    _railCurve = CurvedAnimation(parent: _rail, curve: AppMotion.lineInOut);
    _ghost = AnimationController(
      vsync: this,
      duration: BillGhost.duration,
      value: 1,
    )..addStatusListener(_onGhostStatus);
    _ghostOpacity = Tween(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _ghost, curve: AppMotion.lineIn));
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
      _settleAll();
      _ending = null;
      _frozen = null;
      _foldOpen = false;
      context.read<BillBloc>().add(BillLoadById(widget.billId));
      _loadPayments();
    }
  }

  @override
  void dispose() {
    // Left before its ending finished: the notice (and its Undo) still
    // comes, on the messenger the ending kept, after the frame (the tree is
    // locked while it is torn down).
    if (_ending case final e? when !e.noticeShown) {
      e.noticeShown = true;
      scheduleMicrotask(() => _presentNotice(e));
    }
    _holdCap?.cancel();
    _budgetSubscription?.cancel();
    _railCurve.dispose();
    _timeline.dispose();
    _fill.dispose();
    _rail.dispose();
    _ghost.dispose();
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
    return _budgetsLoaded
        ? context.l10n.billBudgetGone
        : context.l10n.billBudgetUnnamed;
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
        _freezeFold(id, payments.length);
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
      title: context.l10n.billDeleteTitle,
      message: context.l10n.billDeleteMessage(bill.title),
      confirmLabel: context.l10n.commonDelete,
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
          tooltip: context.l10n.billEditTooltip,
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
        appBar: AppBar(title: Text(context.l10n.billTitle), actions: [edit]),
        body: body,
      );
    }
    // A pane: the header row is the app bar, in line with the content.
    final theme = Theme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // The back button sits at the start, the edit button at the end.
          padding: EdgeInsetsDirectional.only(
            start:
                (rtl ? padding!.right : padding!.left) -
                (pane.onBack == null ? 0 : 12),
            end: (rtl ? padding.left : padding.right) - 12,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                if (pane.onBack case final onBack?)
                  IconButton(
                    key: const Key('billPaneBack'),
                    icon: const BackButtonIcon(),
                    tooltip: context.l10n.billBackToBillsTooltip,
                    onPressed: onBack,
                  ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l10n.billTitle,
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
              state.message ??
              (wasDelete
                  ? context.l10n.billDeleted
                  : context.l10n.billUpdatedShort);
          final undo = state.undo;
          bloc.add(const BillClearMessage());
          // A payment: the page takes it in steps once the sheet has gone.
          final settled = undo?.settled;
          if (!wasDelete &&
              undo != null &&
              settled != null &&
              settled.bill.id == widget.billId) {
            _startEnding(
              _DetailsEnding(
                before: undo.before.bill,
                settled: settled,
                undo: undo,
                message: undo.notice == null
                    ? _paidMessage(undo.before.bill, settled.amount)
                    : message,
                effect: _effectOf(undo, settled, setAside: _setAside(undo)),
                bloc: bloc,
                messenger: messenger,
              ),
            );
            return;
          }
          _settleAll();
          _ending = null;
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
            _holdUntilLoaded();
          }
        } else if (state.status == BillBlocStatus.loaded &&
            widget.payOnArrival &&
            !_payOffered &&
            state.selectedBill?.id == widget.billId) {
          _payOffered = true;
          final bill = state.selectedBill!;
          if (!bill.isPaid) {
            BillPaySheet.show(context, bill, endsWithTick: true);
          }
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
              state.message ?? context.l10n.billFinishFailed,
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
            title: context.l10n.billOpenFailedTitle,
            message: context.l10n.billOpenFailedMessage,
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
            title: context.l10n.billNotFound,
            message: context.l10n.billMayBeDeleted,
            actionLabel: context.l10n.billBackToBills,
            actionIcon: Icons.arrow_back_rounded,
            onAction: () =>
                context.canPop() ? context.pop() : context.go('/app/bills'),
          );
        } else {
          final view = _view(shown);
          final bill = view.bill;
          _lastShown = view.look == null && !view.hideEnd
              ? _Shown(bill, view.payments)
              : _lastShown;
          final linkedBudget = bill.budgetId == null
              ? null
              : _budgetsById[bill.budgetId];
          child = _Details(
            key: ValueKey(pane == null ? 'details' : 'details_${bill.id}'),
            bill: bill,
            paidFrom: _paidFromLabel(bill),
            linkedBudget: linkedBudget,
            setAside: BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
              bill,
              linkedBudget,
              BillDetailsScreen.clock(),
            ),
            padding: panePadding,
            fromReminder: widget.fromReminder,
            payments: view.payments,
            paymentsFailed: view.failed,
            busy: state.isBusy,
            line: _LineMotion(
              board: _board,
              fillKey: _fillKeyOf(bill.id),
              fillFrom: _fillFrom,
              fill: _fill,
              rail: _railCurve,
              railStop: _railStop,
              railBelowMarker: _railBelowMarker,
              ghost: _ghostWords,
              ghostOpacity: _ghostOpacity,
              look: view.look,
              hideEnd: view.hideEnd,
              effects: _effects,
              occOf: _occOf,
              foldHidden: _foldFor == bill.id && !_foldOpen
                  ? _foldHidden ?? 0
                  : 0,
              onOpenFold: _openFold,
              onTouch: _settleIfMoving,
            ),
            onMarkPaid: () => bill.budgetId == null
                ? BillPaymentDialogs.markPaid(context, bill)
                : BillPaymentDialogs.paidOutsideBudget(
                    context,
                    bill,
                    budget: linkedBudget,
                    today: BillDetailsScreen.clock(),
                  ),
            onMarkPaidAndExpense: () =>
                BillPaySheet.show(context, bill, endsWithTick: true),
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

  /// What the page shows for [stateBill]: during a payment's ending, the
  /// bill as it was until the step, then as it is; while a change's
  /// payments are read again, the page as it was.
  _View _view(BillEntity stateBill) {
    final own = _paymentsBillId == stateBill.id;
    final payments = own ? _payments : const <BillPaymentRecord>[];
    final failed = own && _paymentsFailed;
    final e = _ending;
    if (e != null && e.settled.bill.id == stateBill.id) {
      switch (e.phase) {
        case _Phase.waiting:
          return _View(e.before, e.oldPayments, false);
        case _Phase.ticked when e.repeats:
          return _View(e.before, e.oldPayments, false, look: e.look);
        case _Phase.ticked:
          return _View(e.settled.bill, payments, failed, hideEnd: true);
        case _Phase.stepped || _Phase.done:
          // Until the bloc has read the bill again it still has it as it
          // was; then whatever it reads wins.
          final bill = stateBill == e.before ? e.settled.bill : stateBill;
          return _View(bill, payments, failed);
      }
    }
    if (_frozen case final f? when f.bill.id == stateBill.id) {
      return _View(f.bill, f.payments, false);
    }
    return _View(stateBill, payments, failed);
  }

  /// A change's payments are read again before the page shows it (at most
  /// [_loadHold]); then the line glides to it.
  void _holdUntilLoaded() {
    final shown = _lastShown;
    _frozen = shown;
    if (shown != null) setState(() {});
    var released = false;
    void release() {
      if (released || !mounted) return;
      released = true;
      _holdCap?.cancel();
      if (_frozen == null) return;
      _board.capture();
      setState(() => _frozen = null);
      _board.arm(reduced: AppMotion.isReduced(context));
    }

    _holdCap?.cancel();
    _holdCap = Timer(_loadHold, release);
    _loadPayments().whenComplete(release);
  }

  /// "Electricity paid, ₹1,850. ": the amount recorded, which the pay
  /// sheet lets the person change.
  static String _paidMessage(BillEntity bill, double amount) =>
      L10n.current.billPaidHead(
        bill.title,
        AppMoney.format(amount, currency: bill.currency),
      );

  /// The occurrence paid had been set aside by its budget.
  bool _setAside(BillUndo undo) {
    final bill = undo.before.bill;
    final id = bill.budgetId;
    return id != null &&
        BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
          bill,
          _budgetsById[id],
          BillDetailsScreen.clock(),
        );
  }

  /// What the payment did, said under its stop; only what is known:
  /// - "Came out of today: ₹169.18 left today": it changed today;
  /// - "From what December set aside. Today’s amount stays ₹868.18.": paid
  ///   from the budget that set it aside, today's amount the same before
  ///   and after (the sheet's preview says so);
  /// - "From what December set aside": the same, with no preview;
  /// - "Recorded in December": an expense in that budget, nothing more
  ///   known;
  /// - "Marked paid, no expense recorded".
  static String _effectOf(
    BillUndo undo,
    BillSettled settled, {
    required bool setAside,
  }) {
    final t = L10n.current;
    final notice = undo.notice;
    final from = settled.budgetName;
    if (from == null) return t.billEffectNoExpense;
    if (notice != null && notice.changesToday) {
      final words = notice.words.trim().replaceAll(RegExp(r'[.।]$'), '');
      return t.billEffectToday(notice.figure, words);
    }
    if (setAside && settled.budgetId == undo.before.bill.budgetId) {
      final stays = notice?.todayAmount;
      return stays == null
          ? t.billEffectFromSetAside(from)
          : t.billEffectFromSetAsideStays(from, stays);
    }
    return t.billEffectRecordedIn(from);
  }

  void _startEnding(_DetailsEnding e) {
    _settleAll();
    final own = _paymentsBillId == e.before.id;
    e.oldPayments = own ? _payments : const [];
    setState(() {
      _ending = e;
      _frozen = null;
    });
    var begun = false;
    void begin() {
      if (begun || !mounted || !identical(_ending, e)) return;
      begun = true;
      _holdCap?.cancel();
      // Once the pay sheet has dropped.
      MotionHold.after(() {
        if (mounted && identical(_ending, e) && e.phase == _Phase.waiting) {
          _tick(e);
        }
      });
    }

    _holdCap?.cancel();
    _holdCap = Timer(_loadHold, begin);
    _loadPayments().whenComplete(begin);
  }

  /// The payment just read, against the payments before it.
  void _takePayment(_DetailsEnding e) {
    final before = {for (final p in e.oldPayments) p.id};
    final made = [
      for (final p in _payments)
        if (!before.contains(p.id)) p,
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final paid = made.isEmpty ? null : made.last;
    e.payment = paid;
    if (paid != null) {
      _effects[paid.id] = e.effect;
      _occOf[paid.id] = _stopIdOf(e.before.dueDate);
    }
  }

  /// The occurrence turns paid where it stands; then the line steps on.
  void _tick(_DetailsEnding e) {
    _takePayment(e);
    if (AppMotion.isReduced(context)) {
      // The sheet's tick and its dwell were the moment; the rest at once.
      _step(e, reduced: true);
      _notice(e);
      return;
    }
    setState(() => e.phase = _Phase.ticked);
    // The buttons fade (120 ms) and an 80 ms beat, then the step; the page
    // scrolls by the overlap, if any, then the notice rises.
    _play([
      (_stepAt, () => _step(e)),
      (_stepAt + 280, () => _reveal(e)),
      (_stepAt + 440, () => _notice(e)),
    ]);
  }

  static const int _stepAt = 200;

  /// The raised fill moves on to the next stop, the rail draws solid to it,
  /// and the rest glides; a one-time bill's line runs on to its end mark.
  void _step(_DetailsEnding e, {bool reduced = false}) {
    if (!mounted) return;
    _board.capture();
    final fill = _fillKey.currentContext?.findRenderObject();
    final thenId = _stopIdOf(e.before.nextDueDate);
    if (!reduced && e.repeats) {
      if (fill is RenderBox && fill.attached && fill.hasSize) {
        _fillFrom = fill.localToGlobal(Offset.zero) & fill.size;
      }
      final words = _board.capturedRectOf(_wordsId(thenId, then: true));
      if (words != null) {
        _ghostWords = (
          from: words,
          title: L10n.current.billThenDate(AppDates.day(e.before.nextDueDate)),
          subtitle: _Details.thenWords,
        );
      }
    }
    setState(() {
      e.phase = _Phase.stepped;
      if (!reduced) {
        _railStop = e.repeats ? thenId : _stopIdOf(e.before.dueDate);
        _railBelowMarker = !e.repeats;
      }
    });
    _board.arm(reduced: reduced);
    if (reduced) return;
    if (_fillFrom != null) _fill.forward(from: 0);
    if (_ghostWords != null) _ghost.forward(from: 0);
    _rail
      ..duration = e.repeats ? BillFillMove.duration : _endRail
      ..forward(from: 0);
  }

  static const Duration _endRail = Duration(milliseconds: 200);

  void _onFillStatus(AnimationStatus s) {
    if (s.isCompleted && _fillFrom != null && mounted) {
      setState(() => _fillFrom = null);
    }
  }

  void _onRailStatus(AnimationStatus s) {
    if (s.isCompleted && _railStop != null && mounted) {
      setState(() => _railStop = null);
    }
  }

  void _onGhostStatus(AnimationStatus s) {
    if (s.isCompleted && _ghostWords != null && mounted) {
      setState(() => _ghostWords = null);
    }
  }

  void _notice(_DetailsEnding e) {
    if (!identical(_ending, e)) return;
    e.phase = _Phase.done;
    if (e.noticeShown) return;
    e.noticeShown = true;
    _presentNotice(e);
  }

  /// The notice outlives the page (it is on the app's messenger): Undo
  /// only lands the page's motion if the page is still there.
  void _presentNotice(_DetailsEnding e) {
    if (!e.messenger.mounted) return;
    BillPaymentDialogs.presentUndo(
      message: e.message,
      bloc: e.bloc,
      undo: e.undo,
      messenger: e.messenger,
      asPayment: true,
      onUndone: () {
        if (mounted) _settleAll();
      },
    );
  }

  /// If the next date would sit under the notice, the page scrolls by that
  /// overlap only, keeping the paid stop on screen (at large text the next
  /// stop's last action clears the notice first).
  void _reveal(_DetailsEnding e) {
    final here = _fillKey.currentContext?.findRenderObject();
    if (here is! RenderBox || !here.attached || !here.hasSize) return;
    final viewport = RenderAbstractViewport.maybeOf(here);
    if (viewport is! RenderViewportBase || !viewport.hasSize) return;
    final position = viewport.offset;
    if (position is! ScrollPosition || !position.hasContentDimensions) return;
    final top = viewport.localToGlobal(Offset.zero).dy;
    final bottom = top + viewport.size.height;
    final last = here.localToGlobal(Offset.zero).dy + here.size.height;
    final paid = e.repeats
        ? _board.layoutRectOf(_wordsId(_stopIdOf(e.before.dueDate)))
        : null;
    final first = paid?.top ?? here.localToGlobal(Offset.zero).dy;
    final need = last - (bottom - _noticeRoom(e));
    final topGap = first - top - 16;
    final big = MediaQuery.textScalerOf(context).scale(10) >= 15;
    double d;
    if (first < top) {
      d = topGap;
    } else if (need > 0) {
      d = big ? need : math.min(need, topGap);
    } else {
      return;
    }
    if (d.abs() < 0.5) return;
    final to = (position.pixels + d).clamp(0.0, position.maxScrollExtent);
    if (AppMotion.isReduced(context)) {
      position.jumpTo(to);
    } else {
      position.animateTo(
        to,
        duration: const Duration(milliseconds: 240),
        curve: AppMotion.lineOut,
      );
    }
  }

  /// The notice's height and its 16 dp gap, as it will be laid out.
  double _noticeRoom(_DetailsEnding e) {
    final width = MediaQuery.sizeOf(context).width;
    final words = TextPainter(
      text: TextSpan(
        text: '${e.message}₹0,000.00 ${L10n.current.lineLeftToday}.',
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
    return height + 16;
  }

  /// Opening the fold: the older payments fade in where they belong, the
  /// rest glides.
  void _openFold() {
    _settleAll();
    _board.capture();
    setState(() => _foldOpen = true);
    _board.arm(reduced: AppMotion.isReduced(context));
  }

  /// A tap or scroll mid-step lands everything at once.
  void _settleIfMoving() {
    final e = _ending;
    if (e == null || e.phase == _Phase.waiting || e.phase == _Phase.done) {
      return;
    }
    _settleAll();
  }

  /// Everything in flight lands; the notice is up if it wasn't yet.
  void _settleAll() {
    _timeline.stop();
    _beats = const [];
    _board.settle();
    _fill.value = 1;
    _rail.value = 1;
    _ghost.value = 1;
    final e = _ending;
    if (e != null && e.phase != _Phase.done) {
      if (e.phase == _Phase.waiting) _takePayment(e);
      e.phase = _Phase.stepped;
      _notice(e);
    }
    if (!mounted) return;
    setState(() {
      _fillFrom = null;
      _railStop = null;
      _ghostWords = null;
    });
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

  /// The fold's count, frozen the first time this bill's payments are read.
  void _freezeFold(String billId, int count) {
    if (_foldFor == billId) return;
    _foldFor = billId;
    _foldOpen = false;
    final hidden = count - _Details.keepPayments;
    _foldHidden = hidden >= _Details.foldAtLeast ? hidden : 0;
  }
}

/// A stop's id: its occurrence's due date, kept as a stop moves from the
/// next date to this one, and from this one into the past.
String _stopIdOf(DateTime due) => 'occ_${due.year}-${due.month}-${due.day}';

/// A stop's words as a piece of the line; the next date's own ("Then …")
/// are a piece of their own, so they fade rather than travel.
String _wordsId(String stopId, {bool then = false}) =>
    then ? 'w_${stopId}_then' : 'w_$stopId';

/// The page as it was, while a change's payments are read again.
class _Shown {
  final BillEntity bill;
  final List<BillPaymentRecord> payments;

  const _Shown(this.bill, this.payments);
}

class _View {
  final BillEntity bill;
  final List<BillPaymentRecord> payments;
  final bool failed;

  /// The bill's own stop, paid ahead of the step.
  final _PaidLook? look;

  /// A one-time bill's end mark waits for the step.
  final bool hideEnd;

  const _View(
    this.bill,
    this.payments,
    this.failed, {
    this.look,
    this.hideEnd = false,
  });
}

enum _Phase { waiting, ticked, stepped, done }

/// One payment's ending on the page.
class _DetailsEnding {
  final BillEntity before;
  final BillSettled settled;
  final BillUndo undo;
  final String message;
  final String effect;
  final BillBloc bloc;
  final ScaffoldMessengerState messenger;

  _Phase phase = _Phase.waiting;
  List<BillPaymentRecord> oldPayments = const [];
  BillPaymentRecord? payment;
  bool noticeShown = false;

  _DetailsEnding({
    required this.before,
    required this.settled,
    required this.undo,
    required this.message,
    required this.effect,
    required this.bloc,
    required this.messenger,
  });

  bool get repeats => before.repeats;

  _PaidLook get look => _PaidLook(
    title: L10n.current.billPaidDate(AppDates.day(settled.paidOn)),
    value: AppMoney.format(
      payment?.amount ?? before.amount,
      currency: payment?.currency ?? before.currency,
    ),
    effect: effect,
  );
}

/// The bill's own stop, paid where it stands, ahead of the step.
class _PaidLook {
  final String title;
  final String value;
  final String effect;

  const _PaidLook({
    required this.title,
    required this.value,
    required this.effect,
  });
}

/// The line's motion, handed to the page.
class _LineMotion {
  final BillFlipBoard board;
  final GlobalKey fillKey;
  final Rect? fillFrom;
  final Animation<double> fill;
  final Animation<double> rail;
  final String? railStop;
  final bool railBelowMarker;
  final ({Rect from, String title, String subtitle})? ghost;
  final Animation<double> ghostOpacity;
  final _PaidLook? look;
  final bool hideEnd;
  final Map<String, String> effects;
  final Map<String, String> occOf;
  final int foldHidden;
  final VoidCallback onOpenFold;
  final VoidCallback onTouch;

  const _LineMotion({
    required this.board,
    required this.fillKey,
    required this.fillFrom,
    required this.fill,
    required this.rail,
    required this.railStop,
    required this.railBelowMarker,
    required this.ghost,
    required this.ghostOpacity,
    required this.look,
    required this.hideEnd,
    required this.effects,
    required this.occOf,
    required this.foldHidden,
    required this.onOpenFold,
    required this.onTouch,
  });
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
///
/// Payments older than the last [keepPayments] fold into one row on the
/// rail when [foldAtLeast] or more would be hidden; it opens in place.
class _Details extends StatelessWidget {
  final BillEntity bill;
  final String paidFrom;

  /// The budget it is linked to, when it can be named.
  final BudgetEntity? linkedBudget;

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
  final _LineMotion line;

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
    required this.linkedBudget,
    required this.setAside,
    this.padding,
    this.fromReminder = false,
    required this.payments,
    required this.paymentsFailed,
    required this.busy,
    required this.line,
    required this.onMarkPaid,
    required this.onMarkPaidAndExpense,
    required this.onMarkUnpaid,
    required this.onChangeBudget,
    required this.onDelete,
  });

  /// How many of the latest payments stay out of the fold.
  static const int keepPayments = 3;

  /// The fewest payments worth folding: a fold of one or two saves nothing.
  static const int foldAtLeast = 3;

  /// Under the next date, before it is due.
  static String get thenWords => L10n.current.billThenWords;

  /// "monthly", "every 2 months", "one-time".
  static String _repeats(BillEntity bill) {
    final t = L10n.current;
    if (!bill.isRecurring) return t.repeatOneTimeWord;
    final n = bill.recurrenceInterval;
    return switch (bill.recurrenceType) {
      RecurrenceType.none => t.repeatOneTimeWord,
      RecurrenceType.weekly =>
        n > 1 ? t.repeatEveryWeeks(n) : t.repeatWeeklyWord,
      RecurrenceType.monthly =>
        n > 1 ? t.repeatEveryMonths(n) : t.repeatMonthlyWord,
      RecurrenceType.yearly =>
        n > 1 ? t.repeatEveryYears(n) : t.repeatYearlyWord,
    };
  }

  /// Why this occurrence isn't set aside: "Not linked, so not set aside",
  /// "Due after December ends, so not set aside yet", or plainly "Not set
  /// aside" (its budget is archived, ended or in another currency).
  String _notSetAside() {
    final t = L10n.current;
    if (bill.budgetId == null) return t.billNotLinkedNotSetAside;
    final budget = linkedBudget;
    final today = BillDetailsScreen.clock();
    if (budget != null &&
        !budget.isArchived &&
        budget.currency == bill.currency &&
        calendarDaysBetween(today, budget.endDate) >= 0 &&
        calendarDaysBetween(budget.endDate, bill.dueDate) > 0) {
      return t.billDueAfterBudgetEnds(budget.name);
    }
    return t.billNotSetAside;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final linked = bill.budgetId != null;
    final mutedBody = TextStyle(fontSize: 15, height: 1.45, color: muted);

    Widget list(EdgeInsets padding) =>
        NotificationListener<ScrollStartNotification>(
          onNotification: (n) {
            if (n.dragDetails != null) line.onTouch();
            return false;
          },
          child: Listener(
            onPointerDown: (_) => line.onTouch(),
            child: ListView(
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
                  linked
                      ? context.l10n.billDetailsSubFrom(
                          bill.category.label,
                          _repeats(bill),
                          paidFrom,
                        )
                      : context.l10n.billDetailsSub(
                          bill.category.label,
                          _repeats(bill),
                        ),
                  style: mutedBody,
                ),
                const SizedBox(height: 20),
                Semantics(
                  container: true,
                  explicitChildNodes: true,
                  label: context.l10n.billLineLabel,
                  child: _line(context),
                ),
                // Each its own piece: they glide as the line changes length.
                for (final (i, part) in _facts(context, muted).indexed)
                  BillFlip(board: line.board, id: 'facts_$i', child: part),
              ],
            ),
          ),
        );
    final pane = padding;
    if (pane != null) return list(pane);
    return AppPageBody(builder: (context, padding) => list(padding));
  }

  /// The line: older payments (folded), the latest ones, this occurrence
  /// on its raised fill, then the next date (or a one-time bill's end).
  Widget _line(BuildContext context) {
    final lineColors = context.line;
    final history = [...payments]
      ..sort((a, b) => a.paidDate.compareTo(b.paidDate));
    // A one-time bill's payment shows once: on its own stop.
    final own = !bill.repeats && bill.isPaid && history.isNotEmpty
        ? history.removeLast()
        : null;
    final hidden = line.foldHidden.clamp(0, history.length);
    final look = line.look;
    final hereId = _stopIdOf(bill.dueDate);

    final stops = <_StopSpec>[
      if (hidden > 0)
        _StopSpec(
          id: 'fold',
          marker: const BranchDot(mark: BranchMark.older),
          child: _FoldRow(
            count: hidden,
            since: history.first.paidDate,
            onOpen: line.onOpenFold,
          ),
        ),
      for (final (i, p) in history.skip(hidden).indexed)
        _StopSpec(
          id: line.occOf[p.id] ?? 'pay_${p.id}',
          marker: const BranchDot(mark: BranchMark.paid),
          // Opening the fold: the first four 30 ms apart, from above.
          enterRise: -4,
          enterDelay: Duration(milliseconds: 30 * math.min(i, 3)),
          child: _StopWords(
            title: context.l10n.billPaidDate(AppDates.day(p.paidDate)),
            subtitle: line.effects[p.id],
            value: AppMoney.format(p.amount, currency: p.currency),
          ),
        ),
      if (paymentsFailed)
        _StopSpec(
          id: 'failed',
          marker: const BranchDot(mark: BranchMark.older),
          child: _StopWords(title: context.l10n.billHistoryFailed, muted: true),
        ),
      _StopSpec(
        id: hereId,
        raised: true,
        marker: _hereMarker(look),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StopWords(
              title: look?.title ?? _thisTitle(bill),
              titleColor: look == null && bill.status == BillStatus.overdue
                  ? lineColors.over
                  : null,
              value:
                  look?.value ??
                  (bill.isPaid
                      ? AppMoney.format(
                          own?.amount ?? bill.amount,
                          currency: own?.currency ?? bill.currency,
                        )
                      : null),
              subtitle:
                  look?.effect ??
                  (bill.isPaid
                      ? (own == null ? null : line.effects[own.id])
                      : setAside
                      ? context.l10n.billSetAsideUntilPaid(paidFrom)
                      : _notSetAside()),
            ),
            const SizedBox(height: 10),
            // Paid where it stands: its buttons fade before the step.
            IgnorePointer(
              ignoring: look != null,
              child: ExcludeSemantics(
                excluding: look != null,
                child: AnimatedOpacity(
                  opacity: look == null ? 1 : 0,
                  duration: AppMotion.respectReducedMotion(
                    context,
                    AppMotion.micro,
                  ),
                  curve: AppMotion.lineIn,
                  child: _actions(),
                ),
              ),
            ),
          ],
        ),
      ),
      if (bill.repeats)
        _StopSpec(
          id: _stopIdOf(bill.nextDueDate),
          then: true,
          dashed: true,
          marker: const MoneyShape(kind: MoneyShapeKind.branch),
          enterRise: -6,
          enterDelay: const Duration(milliseconds: 160),
          child: _StopWords(
            title: context.l10n.billThenDate(AppDates.day(bill.nextDueDate)),
            subtitle: thenWords,
          ),
        )
      else if (bill.isPaid && !line.hideEnd)
        _StopSpec(
          id: 'end',
          marker: const _EndMark(),
          enterRise: -6,
          enterDelay: const Duration(milliseconds: 160),
          child: _StopWords(
            title: context.l10n.billNothingMoreDue,
            subtitle: context.l10n.billOneTimeBill,
          ),
        ),
    ];

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, spec) in stops.indexed)
          _Stop(
            key: ValueKey(spec.id),
            board: line.board,
            markerId: 'mk_${spec.id}',
            wordsId: _wordsId(spec.id, then: spec.then),
            enterRise: spec.enterRise,
            enterDelay: spec.enterDelay,
            first: i == 0,
            last: i == stops.length - 1,
            raised: spec.raised,
            dashed: spec.dashed,
            arrive: spec.raised && fromReminder,
            fillKey: spec.raised ? line.fillKey : null,
            fillHidden: spec.raised && line.fillFrom != null,
            railGrow: line.railStop == spec.id ? line.rail : null,
            railBelowMarker: line.railBelowMarker,
            railWasDashed: !line.railBelowMarker,
            marker: spec.marker,
            child: spec.child,
          ),
      ],
    );
    final ghost = line.ghost;
    final from = line.fillFrom;
    if (ghost == null && from == null) return column;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (from != null)
          Positioned.fill(
            child: BillFillMove(
              anchor: line.fillKey,
              from: from,
              animation: line.fill,
              color: lineColors.raised,
            ),
          ),
        column,
        if (ghost != null)
          Positioned.fill(
            child: BillGhost(
              from: ghost.from,
              opacity: line.ghostOpacity,
              child: _StopWords(title: ghost.title, subtitle: ghost.subtitle),
            ),
          ),
      ],
    );
  }

  /// This occurrence's marker: the bill square when set aside, the dashed
  /// one when not (as on Home), the crossed ring when overdue; the paid
  /// ring once paid, growing in as it turns.
  Widget _hereMarker(_PaidLook? look) {
    final paid = look != null || bill.isPaid;
    return BillShapeSwap(
      swapKey: paid
          ? 'paid'
          : '${setAside ? 'bill' : 'branch'}'
                '${bill.status == BillStatus.overdue ? '_over' : ''}',
      pop: true,
      alignment: AlignmentDirectional.centerStart,
      child: paid
          ? const BranchDot(mark: BranchMark.paid, size: 16)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MoneyShape(
                  kind: setAside ? MoneyShapeKind.bill : MoneyShapeKind.branch,
                ),
                if (bill.status == BillStatus.overdue) ...[
                  const SizedBox(width: 4),
                  const MoneyShape(kind: MoneyShapeKind.over),
                ],
              ],
            ),
    );
  }

  List<Widget> _facts(BuildContext context, Color muted) => [
    const SizedBox(height: AppSpacing.md),
    FactRows(
      rows: [
        FactRow(
          key: const ValueKey('paidFrom'),
          label: context.l10n.billPaidFrom,
          value: paidFrom,
          trailing: LineTextLink(
            label: context.l10n.commonChange,
            onTap: busy ? null : onChangeBudget,
            offset: 3,
          ),
        ),
        FactRow(
          label: context.l10n.billDueTime,
          value: bill.dueTime == null
              ? BillVisuals.defaultDueTime.format(context)
              : TimeOfDay(
                  hour: bill.dueTime!.hour,
                  minute: bill.dueTime!.minute,
                ).format(context),
          sub: bill.dueTime == null ? context.l10n.billTheDefault : null,
        ),
        FactRow(
          label: context.l10n.billReminder,
          value: !bill.reminderEnabled
              ? context.l10n.billOff
              : bill.reminderOffsetDays == 0
              ? context.l10n.billOnDueDate
              : context.l10n.billDaysBefore(bill.reminderOffsetDays),
        ),
        if (bill.note != null && bill.note!.trim().isNotEmpty)
          FactRow(label: context.l10n.commonNote, value: bill.note!.trim()),
      ],
    ),
    const SizedBox(height: AppSpacing.lg),
    Align(
      alignment: AlignmentDirectional.centerStart,
      // Ink with its trash icon, as Delete expense is: crimson is kept
      // for over (spec §1.1).
      child: LineOutlineButton(
        key: const Key('billDetailsDelete'),
        label: context.l10n.billDeleteBill,
        icon: Icons.delete_outline_rounded,
        onPressed: busy ? null : onDelete,
      ),
    ),
    const SizedBox(height: AppSpacing.md),
    Text(
      context.l10n.billAddedOn(AppDates.dayWithYear(bill.createdAt)),
      style: TextStyle(fontSize: 13, height: 1.35, color: muted),
    ),
    const SizedBox(height: AppSpacing.md),
  ];

  /// "Due Tue 15 Dec, in 6 days", "Overdue since Tue 15 Dec", "Paid 15 Dec".
  static String _thisTitle(BillEntity bill) {
    final t = L10n.current;
    if (bill.isPaid) {
      return bill.paidDate == null
          ? t.billStatusPaid
          : t.billPaidDate(AppDates.day(bill.paidDate!));
    }
    final now = BillDetailsScreen.clock();
    final due = AppDates.weekday(bill.dueDate, now: now);
    final n = calendarDaysBetween(now, bill.dueDate);
    if (n < 0) return t.billOverdueSince(due);
    return switch (n) {
      0 => t.billDueDayToday(due),
      1 => t.billDueDayTomorrow(due),
      _ => t.billDueDayInDays(n, due),
    };
  }

  /// Paying, in this bill's row. The paid and unpaid sets cross-fade and
  /// the block resizes, so marking a bill paid reads as one change.
  Widget _actions() {
    final Widget child = bill.isPaid
        ? Align(
            key: const ValueKey('paidActions'),
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              label: L10n.current.billMarkUnpaid,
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
                  label: Text(L10n.current.billMarkPaid),
                  onPressed: busy ? null : onMarkPaidAndExpense,
                )
              else
                LineOutlineButton(
                  key: const Key('billDetailsMarkPaid'),
                  label: L10n.current.billMarkPaid,
                  icon: Icons.check_rounded,
                  onPressed: busy ? null : onMarkPaidAndExpense,
                ),
              LineTextLink(
                label: bill.budgetId != null
                    ? L10n.current.billPaidOutsideThisBudget
                    : L10n.current.billMarkPaidNoExpense,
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

/// One stop of the line, before it is laid out.
class _StopSpec {
  final String id;
  final Widget marker;
  final Widget child;
  final bool raised;
  final bool dashed;

  /// The next date ("Then …"): its words are a piece of their own.
  final bool then;
  final double enterRise;
  final Duration enterDelay;

  const _StopSpec({
    required this.id,
    required this.marker,
    required this.child,
    this.raised = false,
    this.dashed = false,
    this.then = false,
    this.enterRise = 6,
    this.enterDelay = const Duration(milliseconds: 40),
  });
}

/// Older payments behind one row on the rail: "10 earlier payments, Since
/// 14 Nov 2025". It opens in place.
class _FoldRow extends StatelessWidget {
  final int count;
  final DateTime since;
  final VoidCallback onOpen;

  const _FoldRow({
    required this.count,
    required this.since,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final words = context.l10n.billEarlierPayments(count);
    return Semantics(
      button: true,
      expanded: false,
      child: InkWell(
        key: const Key('billPaymentsFold'),
        onTap: onOpen,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          children: [
            Expanded(
              child: _StopWords(
                title: words,
                subtitle: context.l10n.billSinceDate(AppDates.day(since)),
              ),
            ),
            Icon(Icons.expand_more_rounded, size: 20, color: muted),
          ],
        ),
      ),
    );
  }
}

/// A one-time bill's line stops here: a short bar across the rail.
class _EndMark extends StatelessWidget {
  const _EndMark();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 2),
    child: SizedBox(
      width: 12,
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.line.spent,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

/// One stop on the bill's line: the 4 dp `spent` rail down its start (a
/// dashed `track` rail when [dashed]), its [marker] on the rail and its
/// words after 36 dp. The rail starts at the first stop's marker and ends
/// at the last's. A [raised] stop (this bill) sits on a `raised` fill;
/// with [arrive] (opened from its reminder) the fill starts with a 2 dp ink
/// edge that fades over 300 ms, none with reduced motion.
///
/// Its marker and words are pieces of the line ([BillFlip]): across a
/// change they glide from where they were. [railGrow] draws the rail solid
/// from the top (or from the marker, [railBelowMarker]) over what was
/// there.
class _Stop extends StatelessWidget {
  final BillFlipBoard board;
  final String markerId;
  final String wordsId;
  final double enterRise;
  final Duration enterDelay;
  final Widget marker;
  final Widget child;
  final bool first;
  final bool last;
  final bool raised;
  final bool arrive;
  final bool dashed;
  final GlobalKey? fillKey;
  final bool fillHidden;
  final Animation<double>? railGrow;
  final bool railBelowMarker;
  final bool railWasDashed;

  const _Stop({
    super.key,
    required this.board,
    required this.markerId,
    required this.wordsId,
    required this.enterRise,
    required this.enterDelay,
    required this.marker,
    required this.child,
    this.first = false,
    this.last = false,
    this.raised = false,
    this.arrive = false,
    this.dashed = false,
    this.fillKey,
    this.fillHidden = false,
    this.railGrow,
    this.railBelowMarker = false,
    this.railWasDashed = false,
  });

  /// Where a marker's centre sits below the stop's top.
  static const double _markTop = 24;

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final railTop = first ? _markTop : (raised ? -6.0 : 0.0);
    Widget rail = CustomPaint(
      painter: _RailPainter(
        color: dashed ? line.track : line.spent,
        dashed: dashed,
        grow: railGrow,
        growFrom: railBelowMarker ? _markTop - railTop : 0,
        underlay: railWasDashed && railGrow != null ? line.track : null,
      ),
    );
    if (railGrow != null) rail = RepaintBoundary(child: rail);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: raised ? 6 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (!(first && last))
            PositionedDirectional(
              start: 8,
              width: 4,
              top: railTop,
              bottom: last ? null : (raised ? -6 : 0),
              height: last ? _markTop - railTop : null,
              child: rail,
            ),
          if (raised)
            PositionedDirectional(
              start: 28,
              end: 0,
              top: 0,
              bottom: 0,
              child: KeyedSubtree(
                key: fillKey,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fillHidden ? Colors.transparent : line.raised,
                    borderRadius: BorderRadius.circular(12),
                  ),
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
                child: BillFlip(
                  board: board,
                  id: markerId,
                  enterRise: enterRise,
                  enterDelay: enterDelay,
                  child: marker,
                ),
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
            child: BillFlip(
              board: board,
              id: wordsId,
              enterRise: raised ? 0 : enterRise,
              enterDelay: raised
                  ? const Duration(milliseconds: 100)
                  : enterDelay,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// A stop's 4 dp rail: solid `spent`, or in dashes (`track`) where the next
/// date isn't here yet. While [grow] runs, the part below [growFrom] draws
/// down from it (scaleY from the top) over [underlay]'s dashes.
class _RailPainter extends CustomPainter {
  final Color color;
  final bool dashed;
  final Animation<double>? grow;
  final double growFrom;
  final Color? underlay;

  _RailPainter({
    required this.color,
    required this.dashed,
    this.grow,
    this.growFrom = 0,
    this.underlay,
  }) : super(repaint: grow);

  @override
  void paint(Canvas canvas, Size size) {
    final t = grow?.value ?? 1;
    if (t >= 1) {
      _draw(canvas, size.width, 0, size.height, color, dashed);
      return;
    }
    final from = growFrom.clamp(0.0, size.height);
    if (from > 0) _draw(canvas, size.width, 0, from, color, dashed);
    if (underlay case final u?) {
      _draw(canvas, size.width, from, size.height, u, true);
    }
    _draw(
      canvas,
      size.width,
      from,
      from + (size.height - from) * t.clamp(0.0, 1.0),
      color,
      dashed,
    );
  }

  static void _draw(
    Canvas canvas,
    double width,
    double top,
    double bottom,
    Color color,
    bool dashed,
  ) {
    if (bottom <= top) return;
    final paint = Paint()..color = color;
    if (!dashed) {
      canvas.drawRect(Rect.fromLTRB(0, top, width, bottom), paint);
      return;
    }
    // 4 dp dashes every 8 dp, counted from the rail's top.
    for (var y = (top / 8).floor() * 8.0; y < bottom; y += 8) {
      final a = math.max(y, top);
      final b = math.min(y + 4, bottom);
      if (b > a) canvas.drawRect(Rect.fromLTRB(0, a, width, b), paint);
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.color != color ||
      old.dashed != dashed ||
      old.grow != grow ||
      old.growFrom != growFrom ||
      old.underlay != underlay;
}

/// A stop's words: the title, an optional muted line under it, and an
/// optional figure at the end. A change of words cross-fades where they
/// stand (the title's colour changes at once).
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
    final subtitle = this.subtitle;
    final value = this.value;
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
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      color: titleColor ?? (muted ? mutedInk : ink),
                    ),
                    child: FadeSwap(
                      swapKey: title,
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.45,
                          fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  FadeSwap(
                    swapKey: subtitle,
                    child: subtitle == null
                        ? const SizedBox.shrink()
                        : Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: mutedInk,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            FadeSwap(
              swapKey: value,
              alignment: AlignmentDirectional.centerEnd,
              child: value == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: Text(
                        value,
                        semanticsLabel: CurrencyFormatter.forSpeech(value),
                        style: AppTypography.figureAt(
                          type.moneyBody,
                          size: 15,
                          weight: FontWeight.w700,
                        ).copyWith(color: ink),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
