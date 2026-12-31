import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../domain/entities/pay_later_failure.dart';
import '../../domain/entities/pay_later_tab.dart';
import '../../domain/entities/tab_ledger.dart';
import '../../domain/usecases/tab_payment_usecase.dart';
import '../bloc/tab_detail_bloc.dart';
import '../bloc/tab_detail_event.dart';
import '../bloc/tab_detail_state.dart';
import '../../domain/usecases/tab_charge_usecase.dart';
import '../tab_charge_copy.dart';
import '../widgets/already_counted_label.dart';
import '../widgets/check_total_sheet.dart';
import '../widgets/payment_sheet.dart';
import '../widgets/settle_up.dart';
import '../widgets/tab_tile.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../widgets/tab_branch_line.dart';
import '../../../../l10n/l10n.dart';

enum _MenuAction { archive, unarchive, delete }

/// One tab: what it owes as the big figure, then
/// its purchases and payments in date order down to the settle-up, which
/// offers "Settle up ₹1,240" (one tap settles the whole amount today, with
/// Undo: [SettleUp]); "Add to tab" and "Record a part payment" under it.
class TabDetailScreen extends StatefulWidget {
  final String tabId;

  const TabDetailScreen({super.key, required this.tabId});

  @override
  State<TabDetailScreen> createState() => _TabDetailScreenState();
}

class _TabDetailScreenState extends State<TabDetailScreen> {
  TabDetailBloc get _bloc => context.read<TabDetailBloc>();

  /// The whole amount has just been paid: the branch ticks until the
  /// ledger shows it.
  bool _settling = false;

  /// The settle-up's payment is recorded: [_settling] ends with the next
  /// ledger, settled or not (a purchase may have landed meanwhile, or Undo
  /// come quickly), so the rows and the button show the ledger again.
  bool _recorded = false;

  /// A payment from the sheet has paid the tab off and its ending waits
  /// for the sheet to drop: the ledger on screen is already out of date,
  /// so Settle up and Record a part payment wait too.
  bool _clearing = false;

  DateTime get _today => _bloc.clock().dateOnly;

  @override
  void initState() {
    super.initState();
    _lastMessageId = context.read<TabDetailBloc>().state.messageId;
    context.read<TabDetailBloc>().add(TabDetailStarted(widget.tabId));
  }

  /// The last message shown, so a ledger change alone shows nothing.
  int? _lastMessageId;

  void _show(String message) {
    AppSnack.show(context, message);
  }

  /// "Book club archived" with Undo and its countdown, as a budget archive.
  /// Undo outlives the screen: once it has gone, the tab is unarchived
  /// through the use case and the outcome shown on the same messenger.
  void _showArchived(String message, PayLaterTab tab) {
    final bloc = _bloc;
    final manageTab = bloc.manageTab;
    final messenger = ScaffoldMessenger.of(context);
    AppSnack.presentUndo(
      messenger,
      key: const Key('tabArchivedUndo'),
      actionKey: const Key('tabArchivedUndoAction'),
      message: TextSpan(text: message),
      onUndo: () async {
        if (!bloc.isClosed) {
          bloc.add(const TabDetailUnarchiveRequested());
          return;
        }
        final result = await manageTab.unarchive(tab.id);
        if (result case PayLaterSuccess()) {
          RefreshBuses.payLater.notifyChanged();
        }
        if (!messenger.mounted) return;
        AppSnack.showOn(
          messenger,
          result is PayLaterSuccess
              ? _t.payLaterTabUnarchived(tab.name)
              : _t.payLaterCouldntUnarchive,
        );
      },
    );
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.payLaterPath);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TabDetailBloc, TabDetailState>(
      listenWhen: (previous, current) =>
          previous.messageId != current.messageId ||
          (_settling && previous.ledger != current.ledger),
      listener: (context, state) {
        final ledger = state.ledger;
        if (_settling &&
            ledger != null &&
            (_recorded || SettleUp.isSettled(ledger))) {
          setState(() {
            _settling = false;
            _recorded = false;
          });
        }
        if (state.messageId == _lastMessageId) return;
        _lastMessageId = state.messageId;
        final message = state.message;
        if (message != null && state.archived && ledger != null) {
          _showArchived(message, ledger.tab);
        } else if (message != null) {
          _show(message);
        }
        if (state.deleted) _close();
      },
      builder: (context, state) {
        final ledger = state.ledger;
        final Widget body;
        if (state.status == TabDetailStatus.notFound) {
          body = EmptyState(
            key: const ValueKey('missing'),
            icon: Icons.receipt_long_outlined,
            title: _t.payLaterTabNotFound,
            message: _t.payLaterMayBeDeleted,
            actionLabel: _t.payLaterBackToPayLater,
            actionIcon: Icons.arrow_back_rounded,
            onAction: _close,
          );
        } else if (ledger == null) {
          body = state.status == TabDetailStatus.error
              ? _LoadError(
                  key: const ValueKey('error'),
                  message:
                      state.errorMessage ?? TabDetailBloc.loadFailedMessage,
                  onRetry: () => _bloc.add(TabDetailStarted(widget.tabId)),
                )
              : const FormSkeleton(key: ValueKey('loading'), rows: 4);
        } else {
          body = KeyedSubtree(
            key: const ValueKey('content'),
            child: _content(context, state, ledger),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(ledger?.tab.name ?? _t.payLaterTab),
            actions: [
              if (ledger != null &&
                  state.status != TabDetailStatus.notFound) ...[
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: _t.payLaterEditTab,
                  onPressed: state.busy ? null : () => _edit(ledger),
                ),
                _menu(state, ledger),
              ],
            ],
          ),
          body: AppStateSwitcher(child: body),
        );
      },
    );
  }

  Widget _menu(TabDetailState state, TabLedger ledger) {
    final unused = ledger.purchases.isEmpty && ledger.payments.isEmpty;
    return PopupMenuButton<_MenuAction>(
      key: const Key('tabMoreMenu'),
      tooltip: _t.payLaterMore,
      enabled: !state.busy,
      popUpAnimationStyle: AppMotion.menuStyle(context),
      onSelected: (action) => switch (action) {
        _MenuAction.archive => _archive(ledger),
        _MenuAction.unarchive => _bloc.add(const TabDetailUnarchiveRequested()),
        _MenuAction.delete => _deleteTab(ledger),
      },
      itemBuilder: (_) => [
        if (ledger.tab.isArchived)
          PopupMenuItem(
            value: _MenuAction.unarchive,
            child: Text(_t.payLaterUnarchive),
          )
        else
          PopupMenuItem(
            value: _MenuAction.archive,
            child: Text(_t.payLaterArchive),
          ),
        // A used tab is archived instead: its history stays.
        if (unused)
          PopupMenuItem(
            value: _MenuAction.delete,
            child: Text(_t.payLaterDeleteTab),
          ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    TabDetailState state,
    TabLedger ledger,
  ) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final tab = ledger.tab;
    final today = _today;
    final owes = ledger.owed > 0;
    final busy = state.busy || _clearing;
    final contact = tab.contact?.trim();
    List<BranchRow> rowsOf({required bool settling}) => TabBranchLine.rows(
      ledger,
      today: today,
      wholeHistory: true,
      settling: settling,
      categoryNames: {
        for (final MapEntry(:key, :value) in state.categories.entries)
          key: value.name,
      },
    );
    final rows = rowsOf(settling: _settling);
    final ticks = _settling ? SettleUp.ticks(rowsOf(settling: false)) : 0;
    final owedText = AppMoney.format(ledger.owed, currency: tab.currency);
    final mutedBody = TextStyle(fontSize: 15, height: 1.45, color: muted);
    // What a payment, an edit or an Undo makes taller or shorter moves what
    // sits under it: each part glides to its new place.
    final token = Object.hash(ledger, _settling);
    Widget part(String key, Widget child) =>
        Glide(key: ValueKey('tabPart_$key'), token: token, child: child);
    return AppPageBody(
      builder: (context, padding) => ListView(
        padding: padding,
        // Each part brings its own: inside the list's it would never see
        // itself move.
        addRepaintBoundaries: false,
        children: [
          if (ledger.needsSettleDate) ...[
            AppNotice(
              tone: AppTone.caution,
              icon: Icons.event_outlined,
              title: _t.planSetDate,
              message: _t.payLaterSettleDatePassed,
              action: TextButton(
                onPressed: () => _edit(ledger),
                child: Text(_t.payLaterSetDate),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (tab.isArchived) ...[
            AppNotice(
              tone: AppTone.info,
              icon: Icons.inventory_2_outlined,
              title: _t.payLaterArchived,
              message: owes
                  ? _t.payLaterArchivedOwes
                  : ledger.credit > 0
                  ? _t.payLaterArchivedCredit
                  : _t.payLaterArchivedNoPurchases,
              // The way back stays in view after the Undo notice has gone.
              action: TextButton(
                key: const Key('tabNoticeUnarchive'),
                onPressed: busy
                    ? null
                    : () => _bloc.add(const TabDetailUnarchiveRequested()),
                child: Text(_t.payLaterUnarchive),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          part('kind', Text(PlanCopy.tabKind(tab), style: mutedBody)),
          if (contact != null && contact.isNotEmpty)
            part('contact', Text(contact, style: mutedBody)),
          const SizedBox(height: 10),
          // What it owes cross-fades as it changes (₹1,240 owed → Settled).
          part(
            'balance',
            FadeSwap(
              swapKey: (ledger.owed, ledger.credit, ledger.purchases.isEmpty),
              child: _Balance(key: const Key('tabBalance'), ledger: ledger),
            ),
          ),
          // Stays through a settle-up (the label never moves): what was
          // bought was counted when it was bought.
          if (ledger.purchases.isNotEmpty) ...[
            const SizedBox(height: 4),
            part(
              'counted',
              const AlreadyCountedLabel(key: Key('tabAlreadyCounted')),
            ),
          ],
          const SizedBox(height: 20),
          part(
            'branch',
            TabBranch(
              // Keeps its state (and sees its own settle-up) as what's
              // above it changes.
              key: const Key('tabBranch'),
              name: tab.name,
              rows: rows,
              arm: false,
              onRow: busy ? null : (row) => _openRow(state, ledger, row),
              endAction: owes
                  ? FadeAway(
                      gone: _settling,
                      delay: SettleUp.beforeBranch(ticks) - SettleUp.buttonOut,
                      child: LineOutlineButton(
                        key: const Key('tabSettleAllButton'),
                        label: PlanCopy.settleUpAmount(owedText),
                        semanticLabel: CurrencyFormatter.forSpeech(
                          PlanCopy.settleUpForAmount(tab.name, owedText),
                        ),
                        icon: Icons.payments_outlined,
                        // A part payment changes what it settles: the figure
                        // cross-fades.
                        fadeLabel: true,
                        onPressed: busy ? null : () => _settleAll(ledger),
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          // Archived tabs can't take new purchases.
          if (!tab.isArchived)
            part(
              'add',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LineOutlineButton(
                  key: const Key('tabAddButton'),
                  label: _t.payLaterAddToTab,
                  icon: Icons.add_rounded,
                  onPressed: busy
                      ? null
                      : () => context.pushUnique(
                          '/app/expenses/add?tab=${tab.id}',
                        ),
                ),
              ),
            ),
          if (owes)
            part(
              'record',
              FadeAway(
                gone: _settling,
                delay: SettleUp.beforeBranch(ticks) - SettleUp.buttonOut,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: LineTextLink(
                    key: const Key('tabRecordPaymentButton'),
                    label: _t.payLaterRecordPartPayment,
                    onTap: busy ? null : () => _recordPayment(state, ledger),
                  ),
                ),
              ),
            ),
          // Their total doesn't match the tab: add the difference, or find
          // what's wrong. Archived tabs can't take a charge.
          if (_bloc.charges != null &&
              !tab.isArchived &&
              ledger.purchases.isNotEmpty)
            part(
              'check',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LineTextLink(
                  key: const Key('tabCheckTotalLink'),
                  label: TabChargeCopy.link,
                  onTap: busy ? null : () => _checkTotal(state, ledger),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  /// A purchase opens its expense; a payment offers Edit and Delete.
  void _openRow(TabDetailState state, TabLedger ledger, BranchRow row) {
    if (row.expenseId case final id?) {
      context.pushUnique('/app/expenses/$id');
      return;
    }
    for (final line in ledger.payments) {
      if (line.payment.id == row.paymentId) {
        _paymentActions(state, ledger, line);
        return;
      }
    }
  }

  // ── Actions ────────────────────────────────────────────────────────────

  void _edit(TabLedger ledger) =>
      context.pushUnique('${AppRouter.payLaterPath}/${ledger.tab.id}/edit');

  /// "Settle up ₹1,240": the whole amount, today, in one tap ([SettleUp]).
  Future<void> _settleAll(TabLedger ledger) async {
    if (_settling || _clearing) return;
    final rows = TabBranchLine.rows(ledger, today: _today, wholeHistory: true);
    setState(() => _settling = true);
    final settled = await SettleUp.settle(
      messenger: ScaffoldMessenger.of(context),
      payments: _bloc.payments,
      ledger: ledger,
      today: _today,
      rows: rows,
      reduced: AppMotion.isReduced(context),
    );
    if (!mounted) return;
    if (settled) {
      _recorded = true;
    } else {
      setState(() => _settling = false);
    }
  }

  Future<void> _recordPayment(
    TabDetailState state,
    TabLedger ledger, {
    PaymentLine? editing,
    double? amount,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final payments = _bloc.payments;
    final today = _today;
    final reduced = AppMotion.isReduced(context);
    double? chargeTotal;
    final saved = await PaymentSheet.show(
      context,
      ledger: ledger,
      payments: payments,
      editing: editing,
      categories: state.categories,
      clock: _bloc.clock,
      initialAmount: amount,
      onAddCharge: _bloc.charges == null || ledger.tab.isArchived
          ? null
          : (total) => chargeTotal = total,
    );
    // Paying more than the tab owes: the extra is added as a charge first.
    if (chargeTotal case final total? when mounted) {
      await _checkTotal(state, ledger, total: total, settleFirst: true);
      return;
    }
    if (saved == null) return;
    // A recorded payment confirms like a recorded expense.
    AppHaptics.confirm();
    if (saved.clearedPaymentId case final paymentId?) {
      if (mounted) setState(() => _clearing = true);
      _endCleared(
        ledger,
        paymentId: paymentId,
        messenger: messenger,
        payments: payments,
        today: today,
        reduced: reduced,
      );
      return;
    }
    if (mounted) _show(saved.message);
  }

  /// "Total is different?": their total against the tab ([CheckTotalSheet]).
  /// A charge lands once the sheet has dropped (160 ms): the new row's dot
  /// pops in on the branch, what it owes changes, and Undo rises. With
  /// "Add and settle up" the rows tick paid in the same move. Reduced
  /// motion: at once.
  Future<void> _checkTotal(
    TabDetailState state,
    TabLedger ledger, {
    double? total,
    bool settleFirst = false,
  }) async {
    final charges = _bloc.charges;
    if (charges == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final reduced = AppMotion.isReduced(context);
    final outcome = await CheckTotalSheet.show(
      context,
      ledger: ledger,
      charges: charges,
      categories: state.categories,
      clock: _bloc.clock,
      initialTotal: total,
      settleFirst: settleFirst,
    );
    switch (outcome) {
      case null:
        return;
      case ChargeAdded():
        AppHaptics.confirm();
        if (!reduced) MotionHold.hold(AppMotion.sheetExit);
        MotionHold.after(
          () =>
              _charged(outcome, ledger, charges: charges, messenger: messenger),
        );
      case PaymentInstead(:final amount):
        if (mounted) await _recordPayment(state, ledger, amount: amount);
      case OpenPurchase(:final expenseId):
        if (mounted) context.pushUnique('/app/expenses/$expenseId');
    }
  }

  /// Every screen hears of the charge, then the notice with Undo, which
  /// takes back the charge and any payment made with it. Not tied to this
  /// screen: the charge is saved even if it has gone.
  static void _charged(
    ChargeAdded added,
    TabLedger ledger, {
    required TabChargeUseCase charges,
    required ScaffoldMessengerState messenger,
  }) {
    RefreshBuses.expenses.notifyChanged();
    RefreshBuses.payLater.notifyChanged();
    if (!messenger.mounted) return;
    final tab = ledger.tab;
    final charge = added.charge;
    final note = charge.note ?? TabChargeCopy.extraCharge;
    final money = MoneyMath.forCurrency(tab.currency);
    final owedAfter = math.max(
      0,
      money.toUnits(ledger.owed) -
          money.toUnits(ledger.credit) +
          money.toUnits(charge.amount),
    );
    String format(double amount) =>
        AppMoney.format(amount, currency: tab.currency);
    final paid = added.paid;
    final text = added.settleFailed
        ? TabChargeCopy.settleFailed(note)
        : paid != null
        ? TabChargeCopy.addedAndSettled(note, tab.name, format(paid))
        : TabChargeCopy.added(
            note,
            tab.name,
            format(money.toAmount(owedAfter)),
          );
    AppSnack.presentUndo(
      messenger,
      key: const Key('tabChargeSnackBar'),
      actionKey: const Key('tabChargeUndo'),
      message: TextSpan(text: text),
      onUndo: () async {
        final undone = await charges.undo(
          expenseId: charge.id,
          paymentId: added.paymentId,
        );
        if (undone) {
          RefreshBuses.expenses.notifyChanged();
          RefreshBuses.payLater.notifyChanged();
        } else if (messenger.mounted) {
          AppSnack.showOn(messenger, TabChargeCopy.undoFailed);
        }
      },
    );
  }

  /// A payment from the sheet that paid the tab off ends as "Settle up"
  /// does ([SettleUp.ending]): once the sheet has dropped (160 ms) the
  /// purchases tick and the button fades, then the branch takes the
  /// payment, the ring fills and Undo rises. The sheet left the news to
  /// this, so it runs even if the screen has gone. Reduced motion: all at
  /// once.
  void _endCleared(
    TabLedger ledger, {
    required String paymentId,
    required ScaffoldMessengerState messenger,
    required TabPaymentUseCase payments,
    required DateTime today,
    required bool reduced,
  }) {
    final rows = TabBranchLine.rows(ledger, today: today, wholeHistory: true);
    if (!reduced) MotionHold.hold(AppMotion.sheetExit);
    MotionHold.after(() {
      SettleUp.ending(
        messenger: messenger,
        payments: payments,
        ledger: ledger,
        paymentId: paymentId,
        rows: rows,
        reduced: reduced,
      );
      if (!mounted) return;
      setState(() {
        _clearing = false;
        _settling = true;
        _recorded = true;
      });
    });
  }

  Future<void> _paymentActions(
    TabDetailState state,
    TabLedger ledger,
    PaymentLine line,
  ) async {
    if (state.busy) return;
    final currency = ledger.tab.currency;
    final action = await AppBottomSheet.show<String>(
      context: context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: _t.payLaterPaymentOf(
              AppMoney.format(line.payment.amount, currency: currency),
            ),
            subtitle: _t.payLaterPaidOn(
              TabTile.formatDay(line.payment.paidDate, today: _today),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              children: [
                AppListRow(
                  leading: const Icon(Icons.edit_outlined),
                  title: _t.payLaterEditPayment,
                  onTap: () => Navigator.of(sheetContext).pop('edit'),
                ),
                AppListRow(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: context.tone(AppTone.critical).accent,
                  ),
                  title: _t.payLaterDeletePayment,
                  titleColor: context.tone(AppTone.critical).accent,
                  onTap: () => Navigator.of(sheetContext).pop('delete'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        await _recordPayment(state, ledger, editing: line);
      case 'delete':
        await _deletePayment(ledger, line);
    }
  }

  /// Names what the delete changes: the amount owed again (this payment's
  /// money comes off its purchases; other payments' credit may cover part
  /// of it), and any credit it takes away.
  Future<void> _deletePayment(TabLedger ledger, PaymentLine line) async {
    final tab = ledger.tab;
    final money = MoneyMath.forCurrency(tab.currency);
    final owed = money.toUnits(ledger.owed);
    final credit = money.toUnits(ledger.credit);
    final net = owed - credit + money.toUnits(line.payment.amount);
    final owedAgain = math.max<int>(0, net) - owed;
    final creditLost = credit - math.max<int>(0, -net);
    String format(int units) =>
        AppMoney.format(money.toAmount(units), currency: tab.currency);

    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: _t.payLaterDeletePaymentTitle,
      message: [
        owedAgain > 0
            ? _t.payLaterOwedAgain(format(owedAgain), tab.name)
            : _t.payLaterNothingOwedAgain,
        if (creditLost > 0)
          _t.payLaterCreditGoesDown(tab.name, format(creditLost)),
      ].join(' '),
      confirmLabel: _t.commonDelete,
      isDestructive: true,
    );
    if (confirmed && mounted) {
      _bloc.add(TabDetailPaymentDeleteRequested(line.payment.id));
    }
  }

  /// Archiving needs a settled tab; otherwise says why instead of trying.
  Future<void> _archive(TabLedger ledger) async {
    final tab = ledger.tab;
    final String? reason;
    if (ledger.owed > 0) {
      reason = _t.payLaterStillOwes(
        tab.name,
        AppMoney.format(ledger.owed, currency: tab.currency),
      );
    } else if (ledger.credit > 0) {
      reason = _t.payLaterHoldsCredit(
        tab.name,
        AppMoney.format(ledger.credit, currency: tab.currency),
      );
    } else {
      reason = null;
    }
    if (reason == null) {
      _bloc.add(const TabDetailArchiveRequested());
      return;
    }
    await AppDialog.show<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.inventory_2_outlined),
        title: Text(_t.payLaterCantArchiveYet, textAlign: TextAlign.center),
        content: Text(reason!, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_t.commonOk),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTab(TabLedger ledger) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: _t.payLaterDeleteTabTitle,
      message: _t.payLaterDeleteTabBody(ledger.tab.name),
      confirmLabel: _t.commonDelete,
      isDestructive: true,
    );
    if (confirmed && mounted) _bloc.add(const TabDetailDeleteRequested());
  }
}

/// What the tab owes as the big figure: "₹1,240 owed", "₹X in credit",
/// "Settled", or "Nothing yet" before any purchase.
class _Balance extends StatelessWidget {
  final TabLedger ledger;

  const _Balance({super.key, required this.ledger});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final type = context.appTypography;
    final currency = ledger.tab.currency;
    final double amount;
    final String word;
    if (ledger.owed > 0) {
      amount = ledger.owed;
      word = _t.payLaterOwedWord;
    } else if (ledger.credit > 0) {
      amount = ledger.credit;
      word = _t.payLaterInCreditWord;
    } else {
      return Text(
        ledger.purchases.isEmpty ? _t.payLaterNothingYet : _t.planSettled,
        style: AppTypography.figureAt(
          type.bracketFigure,
          size: 26,
          weight: FontWeight.w800,
        ).copyWith(color: ink),
      );
    }
    return MergeSemantics(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        children: [
          AppMoney(
            amount: amount,
            currency: currency,
            split: true,
            style: type.figure.copyWith(color: ink),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              word,
              style: TextStyle(fontSize: 17, height: 1.3, color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// The first load failed: a real error, with a way to try again.
class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: AppSpacing.pagePadding,
      children: [
        StatusCard(
          color: theme.colorScheme.error,
          icon: Icons.error_outline_rounded,
          title: _t.payLaterCouldntOpenTab,
          message: message,
          trailing: TextButton(
            onPressed: onRetry,
            child: Text(_t.commonTryAgain),
          ),
        ),
      ],
    );
  }
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
