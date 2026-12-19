import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_disclosure.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../domain/entities/pay_later_failure.dart';
import '../../domain/entities/tab_ledger.dart';
import '../../domain/entities/tab_payment.dart';
import '../../domain/usecases/tab_payment_usecase.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../pay_later_failure_copy.dart';
import '../tab_charge_copy.dart';
import 'tab_tile.dart';
import 'tab_visuals.dart';
import '../../../../l10n/l10n.dart';

/// What [PaymentSheet] saved: the notice to show, and the new payment's id
/// when it paid the tab off ([cleared]).
@immutable
class PaymentSaved {
  final String message;
  final String? clearedPaymentId;

  const PaymentSaved(this.message, {this.clearedPaymentId});

  /// A new payment that left the tab owing nothing.
  bool get cleared => clearedPaymentId != null;
}

/// Records a payment on a tab, or edits one (spec §7 "Payment sheet"):
/// amount, the day it was paid (not after today), a note and, for a new
/// payment, "Choose what this pays". Shows what the tab will owe after it
/// before saving.
///
/// A new payment's id is made once, when the sheet opens, and sent with
/// every save attempt: if a save times out and is tried again, the use case
/// finds the first one instead of recording it twice. Save is disabled while
/// a save runs, but that is only for the eye; the id is the real guard.
///
/// On success it notifies [RefreshBuses.payLater] and closes with what to
/// tell the user ("Payment recorded", [PaymentSaved]); dismissed, it closes
/// with null. A new payment that pays the tab off closes with its id
/// instead and leaves the news to the caller, whose screen ends it as a
/// settle-up does (`SettleUp.ending`): the purchases tick first. Once
/// something is typed, a swipe down, a tap outside, Back or Close asks
/// before discarding it.
class PaymentSheet extends StatefulWidget {
  final TabLedger ledger;
  final TabPaymentUseCase payments;

  /// The payment to edit; null records a new one.
  final PaymentLine? editing;

  /// Opened from "Settle up": the amount starts at what the tab owes.
  final bool settleAll;

  /// Expense categories by id, to name purchases that have no note.
  final Map<String, ExpenseCategory> categories;
  final DateTime Function() clock;

  /// A new payment's amount to start with (their total was less than the
  /// tab: the difference is a payment).
  final double? initialAmount;

  /// A new payment above what the tab owes offers to add the difference
  /// as a charge first: the sheet closes and this gets their total. Null
  /// keeps the plain "You owe" error.
  final ValueChanged<double>? onAddCharge;

  const PaymentSheet({
    super.key,
    required this.ledger,
    required this.payments,
    this.editing,
    this.settleAll = false,
    this.categories = const {},
    required this.clock,
    this.initialAmount,
    this.onAddCharge,
  });

  static Future<PaymentSaved?> show(
    BuildContext context, {
    required TabLedger ledger,
    required TabPaymentUseCase payments,
    PaymentLine? editing,
    bool settleAll = false,
    Map<String, ExpenseCategory> categories = const {},
    DateTime Function()? clock,
    double? initialAmount,
    ValueChanged<double>? onAddCharge,
  }) {
    final key = GlobalKey<_PaymentSheetState>();
    return AppBottomSheet.show<PaymentSaved>(
      context: context,
      confirmClose: () =>
          key.currentState?._confirmClose() ?? Future.value(true),
      builder: (_) => PaymentSheet(
        key: key,
        ledger: ledger,
        payments: payments,
        editing: editing,
        settleAll: settleAll,
        categories: categories,
        clock: clock ?? DateTime.now,
        initialAmount: initialAmount,
        onAddCharge: onAddCharge,
      ),
    );
  }

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  late final String _paymentId;
  late final MoneyMath _money;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late DateTime _date;

  /// Chosen purchases' expense ids.
  final Set<String> _chosen = {};
  bool _saving = false;

  /// Save was tried: an empty amount now says so.
  bool _submitted = false;

  /// Why the last save failed.
  String? _saveError;

  /// Closing to add the extra as a charge: what was typed goes with it,
  /// so nothing is discarded.
  bool _handingOff = false;

  String get _currency => widget.ledger.tab.currency;
  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing?.payment;
    _paymentId = editing?.id ?? const Uuid().v4();
    _money = MoneyMath.forCurrency(_currency);
    _amount = TextEditingController(
      text: editing != null
          ? MoneyInput.forInput(editing.amount)
          : widget.settleAll
          ? MoneyInput.forInput(widget.ledger.owed)
          : widget.initialAmount != null
          ? MoneyInput.forInput(widget.initialAmount!)
          : '',
    );
    _note = TextEditingController(text: editing?.note ?? '');
    _date = (editing?.paidDate ?? widget.clock()).dateOnly;
    _initialAmount = _amount.text;
    _initialNote = _note.text;
    _initialDate = _date;
  }

  late final String _initialAmount;
  late final String _initialNote;
  late final DateTime _initialDate;

  /// Whether closing now would lose something the person entered.
  bool get _isDirty =>
      _amount.text.trim() != _initialAmount.trim() ||
      _note.text.trim() != _initialNote.trim() ||
      _date != _initialDate ||
      _chosen.isNotEmpty;

  /// Whether the sheet may close without saving: at once when nothing
  /// changed, else after the person agrees to discard. The question grows
  /// from the sheet's centre.
  Future<bool> _confirmClose() {
    if (_handingOff) return Future.value(true);
    if (!_isDirty || _saving) return Future.value(!_saving);
    FocusManager.instance.primaryFocus?.unfocus();
    final box = context.findRenderObject() as RenderBox?;
    return ConfirmationDialog.show(
      context: context,
      title: _isEdit ? _t.payLaterDiscardChanges : _t.payLaterDiscardPayment,
      message: _isEdit
          ? _t.payLaterChangesNotSaved
          : _t.payLaterEnteredNotSaved,
      confirmLabel: _t.commonDiscard,
      cancelLabel: _t.commonKeepEditing,
      isDestructive: true,
      origin: box == null || !box.hasSize
          ? null
          : box.localToGlobal(box.size.center(Offset.zero)),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  // ── Money ──────────────────────────────────────────────────────────────

  int get _owedUnits => _money.toUnits(widget.ledger.owed);

  /// The typed amount in units when it is a number above zero within the
  /// app's limit; otherwise null.
  int? get _typedUnits {
    final value = double.tryParse(_amount.text.trim());
    if (value == null || !MoneyMath.isWithinLimit(value)) return null;
    final units = _money.toUnits(value);
    return units > 0 ? units : null;
  }

  /// The most this payment may be: what the tab owes, plus (when editing)
  /// what this payment already covers. Only checked for a new payment or a
  /// raised one (see [_amountError]), as the use case does.
  int get _limitUnits {
    final editing = widget.editing;
    if (editing == null) return _owedUnits;
    final applied =
        _money.toUnits(editing.payment.amount) -
        _money.toUnits(editing.unapplied);
    return _owedUnits + applied;
  }

  /// The tab's balance after saving, signed: > 0 owed, < 0 in credit.
  /// A new payment: owed − amount, never below zero (as
  /// [TabPaymentUseCase.owedAfter]). An edit: purchases − payments with this
  /// payment's new amount.
  int get _balanceAfterUnits {
    final typed = _typedUnits;
    final editing = widget.editing;
    if (editing == null) return math.max(0, _owedUnits - (typed ?? 0));
    final old = _money.toUnits(editing.payment.amount);
    final net = _owedUnits - _money.toUnits(widget.ledger.credit);
    return net + old - (typed ?? old);
  }

  String _format(int units) =>
      AppMoney.format(_money.toAmount(units), currency: _currency);

  /// How far a new payment goes over what the tab owes, when the sheet can
  /// offer to add that as a charge; null otherwise.
  int? get _overBy {
    final typed = _typedUnits;
    if (widget.onAddCharge == null || _isEdit || typed == null) return null;
    if (MoneyInput.decimalsError(_amount.text.trim(), _currency) != null) {
      return null;
    }
    return typed > _owedUnits ? typed - _owedUnits : null;
  }

  /// "Add ⃄0.600 charge": the sheet closes and the caller opens "Check the
  /// total" with what was typed.
  void _addCharge() {
    final typed = _typedUnits;
    final onAddCharge = widget.onAddCharge;
    if (typed == null || onAddCharge == null) return;
    _handingOff = true;
    Navigator.of(context).pop();
    onAddCharge(_money.toAmount(typed));
  }

  /// "Pay ⃄7.000 only": the amount becomes what the tab owes.
  void _payOnly() => setState(() {
    _amount.text = MoneyInput.forInput(_money.toAmount(_owedUnits));
    _amount.selection = TextSelection.collapsed(offset: _amount.text.length);
    _saveError = null;
  });

  /// What is wrong with the amount, or null. Over the limit shows as soon as
  /// it is typed (for an edit, only when the amount is raised); empty or
  /// zero only once Save was tried.
  String? get _amountError {
    final text = _amount.text.trim();
    final decimals = MoneyInput.decimalsError(text, _currency);
    if (decimals != null) return decimals;
    final typed = _typedUnits;
    // Over what the tab owes, the bridge to a charge says it instead.
    if (_overBy != null) return null;
    if (typed == null) {
      return _submitted || text.isNotEmpty
          ? _t.payLaterEnterAmountAboveZero
          : null;
    }
    // An edit is only checked when it raises the amount, as the use case
    // does: a payment holding credit keeps its amount when just its date or
    // note changes, even though that amount is above owed + applied.
    final editing = widget.editing;
    final raised =
        editing == null || typed > _money.toUnits(editing.payment.amount);
    if (raised && typed > _limitUnits) {
      return _isEdit
          ? _t.payLaterPaymentUpTo(_format(_limitUnits))
          : _t.payLaterYouOweOnTab(_format(_owedUnits));
    }
    return null;
  }

  // ── Choosing purchases ────────────────────────────────────────────────

  List<PurchaseLine> get _owing => [
    for (final line in widget.ledger.purchases)
      if (_money.toUnits(line.owes) > 0) line,
  ];

  void _toggle(PurchaseLine line, bool chosen) {
    setState(() {
      if (chosen) {
        _chosen.add(line.expense.id);
      } else {
        _chosen.remove(line.expense.id);
      }
      final total = _money.sumUnits([
        for (final l in _owing)
          if (_chosen.contains(l.expense.id)) l.owes,
      ]);
      _amount.text = total == 0
          ? ''
          : MoneyInput.forInput(_money.toAmount(total));
      _saveError = null;
    });
  }

  // ── Saving ─────────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final today = widget.clock().dateOnly;
    final first = DateTime(2000);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: _date.isBefore(first) ? _date : first,
      lastDate: today,
      helpText: _t.payLaterPaidOnHelp,
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked.dateOnly;
        _saveError = null;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _submitted = true;
      _saveError = null;
    });
    final units = _typedUnits;
    if (units == null || _amountError != null || _overBy != null) return;
    setState(() => _saving = true);

    final amount = _money.toAmount(units);
    final note = _note.text.trim();
    final settles = _balanceAfterUnits == 0;
    final editing = widget.editing?.payment;
    final PayLaterResult<TabPayment> result;
    if (editing != null) {
      result = await widget.payments.update(
        editing.copyWith(
          amount: amount,
          paidDate: _date,
          note: note.isEmpty ? null : note,
          clearNote: note.isEmpty,
        ),
      );
    } else {
      result = await widget.payments.record(
        paymentId: _paymentId,
        tabId: widget.ledger.tab.id,
        amount: amount,
        paidDate: _date,
        note: note.isEmpty ? null : note,
        chosenExpenseIds: {..._chosen},
      );
    }
    if (!mounted) return;
    switch (result) {
      case PayLaterSuccess():
        final clears = editing == null && settles;
        // A payment that clears the tab is announced by the settle-up's
        // ending, once its purchases have ticked.
        if (!clears) RefreshBuses.payLater.notifyChanged();
        Navigator.of(context).pop(
          PaymentSaved(
            editing != null
                ? _t.payLaterPaymentUpdated
                : clears
                ? _t.payLaterTabSettled
                : _t.payLaterPaymentRecorded,
            clearedPaymentId: clears ? _paymentId : null,
          ),
        );
      case PayLaterError(:final failure):
        debugPrint(
          '[error] ${editing != null ? 'Editing' : 'Recording'} a payment: '
          '${failure.message}',
        );
        setState(() {
          _saving = false;
          _saveError = failure.shown(
            editing != null
                ? _t.payLaterCouldntSavePayment
                : _t.payLaterCouldntRecordPayment,
          );
        });
    }
  }

  // ── Layout ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tab = widget.ledger.tab;
    final owing = _owing;
    final balance = _balanceAfterUnits;
    final overBy = _overBy;
    final today = widget.clock().dateOnly;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(
          // Titled as the "Settle up" button that opens it.
          title: _isEdit
              ? _t.payLaterEditPayment
              : widget.settleAll
              ? PlanCopy.settleUp
              : _t.payLaterRecordPayment,
          subtitle: _t.payLaterTabYouOwe(tab.name, _format(_owedUnits)),
          // A new part payment's amount field takes focus instead.
          autofocusClose: _isEdit || widget.settleAll,
        ),
        // A column, not a lazy list: the amount field stays alive while the
        // purchases to choose from are scrolled into view.
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xs),
                AppAmountField(
                  key: const Key('paymentAmountField'),
                  hero: true,
                  controller: _amount,
                  currency: _currency,
                  autofocus: !_isEdit && !widget.settleAll,
                  errorText: _amountError,
                  onChanged: (_) => setState(() => _saveError = null),
                ),
                const SizedBox(height: AppSpacing.sm),
                // Over what the tab owes, the line becomes the bridge to a
                // charge (160 ms cross-fade, the height eased).
                _easeHeight(
                  FadeSwap(
                    swapKey: overBy == null,
                    alignment: AlignmentDirectional.topStart,
                    child: overBy == null
                        ? Text(
                            balance < 0
                                ? _t.payLaterInCreditAfter(_format(-balance))
                                : _t.payLaterOwedAfter(_format(balance)),
                            key: const Key('paymentOwedAfter'),
                            style: muted,
                          )
                        : _bridge(overBy),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  key: const Key('paymentDateButton'),
                  onPressed: _saving ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _date == today
                        ? _t.payLaterPaidToday
                        : _t.payLaterPaidOn(
                            TabTile.formatDay(_date, today: today),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const Key('paymentNoteField'),
                  controller: _note,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: _t.payLaterNoteOptional,
                    counterText: '',
                  ),
                ),
                if (!_isEdit && owing.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppDisclosure(
                    title: _t.payLaterChooseWhatThisPays,
                    summary: _chosen.isEmpty
                        ? _t.payLaterOldestFirst
                        : _t.payLaterChosen(_chosen.length),
                    child: Column(
                      children: [
                        for (final line in owing) _choiceRow(line, today),
                      ],
                    ),
                  ),
                ],
                if (_saveError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _saveError!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: PrimaryButton(
            buttonKey: const Key('paymentSaveButton'),
            onPressed: overBy == null ? _save : null,
            isLoading: _saving,
            icon: _isEdit || widget.settleAll
                ? Icons.check_rounded
                : Icons.add_rounded,
            label: _isEdit
                ? _t.payLaterSaveChanges
                : widget.settleAll
                ? PlanCopy.settleUp
                : _t.payLaterRecordPayment,
          ),
        ),
      ],
    );
  }

  /// [child] with its height changes eased (200 ms); at once with reduced
  /// motion (a zero-length AnimatedSize re-lays itself out mid-layout).
  Widget _easeHeight(Widget child) => AppMotion.isReduced(context)
      ? child
      : AnimatedSize(
          duration: AppMotion.standard,
          curve: AppMotion.lineOut,
          alignment: Alignment.topCenter,
          child: child,
        );

  /// "⃄0.600 more than this tab. If something was added, add it as a
  /// charge first." with "Add ⃄0.600 charge" and "Pay ⃄7.000 only".
  Widget _bridge(int overBy) {
    final theme = Theme.of(context);
    return Column(
      key: const Key('paymentBridge'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            TabChargeCopy.bridge(_format(overBy)),
            style: theme.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            OutlinedButton(
              key: const Key('paymentBridgeAddCharge'),
              onPressed: _saving ? null : _addCharge,
              child: Text(TabChargeCopy.addCharge(_format(overBy))),
            ),
            TextButton(
              key: const Key('paymentBridgePayOnly'),
              onPressed: _saving ? null : _payOnly,
              child: Text(TabChargeCopy.payOnly(_format(_owedUnits))),
            ),
          ],
        ),
      ],
    );
  }

  Widget _choiceRow(PurchaseLine line, DateTime today) {
    final expense = line.expense;
    final owes = AppMoney.format(line.owes, currency: _currency);
    return CheckboxListTile(
      key: Key('paymentChoose_${expense.id}'),
      contentPadding: EdgeInsets.zero,
      value: _chosen.contains(expense.id),
      onChanged: _saving ? null : (v) => _toggle(line, v ?? false),
      title: Text(
        purchaseTitle(
          expense,
          categoryName: widget.categories[expense.categoryId]?.name,
        ),
      ),
      subtitle: Text(
        _t.payLaterDayOwes(TabTile.formatDay(expense.date, today: today), owes),
      ),
    );
  }
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
