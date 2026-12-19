import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/entities/expense_failure.dart';
import '../../domain/entities/pay_later_failure.dart';
import '../../domain/entities/tab_ledger.dart';
import '../../domain/usecases/tab_charge_usecase.dart';
import '../tab_charge_copy.dart';
import 'tab_tile.dart';
import 'tab_visuals.dart';

/// How [CheckTotalSheet] ended.
sealed class CheckTotalOutcome {
  const CheckTotalOutcome();
}

/// The difference was added to the tab as [charge] and, with "Add and
/// settle up", paid ([paymentId], [paid]). [settleFailed]: the charge is
/// in but the payment isn't.
final class ChargeAdded extends CheckTotalOutcome {
  final ExpenseEntity charge;
  final String? paymentId;
  final double? paid;
  final bool settleFailed;

  const ChargeAdded(
    this.charge, {
    this.paymentId,
    this.paid,
    this.settleFailed = false,
  });
}

/// Their total is less: record a payment of [amount] instead.
final class PaymentInstead extends CheckTotalOutcome {
  final double amount;
  const PaymentInstead(this.amount);
}

/// Their total is less and a purchase looks wrong: open it.
final class OpenPurchase extends CheckTotalOutcome {
  final String expenseId;
  const OpenPurchase(this.expenseId);
}

/// What their total says about the tab, once typing has paused.
enum _Answer { empty, more, big, less, same }

/// "Check the total" (the spec): the other side's total against the tab.
/// Sized to sit above the number keyboard: the field, a compare row whose
/// difference rolls on every key, then, 250 ms after the last key, what
/// the difference means and what to do about it.
///
/// More: add the difference as a charge (an ordinary purchase on the tab
/// named by its reason), or add it and settle up. More than double the tab
/// asks to check the total first. Less: a purchase may be wrong or a
/// payment missing. The same: nothing to do.
///
/// The answer cross-fades and rises 8 dp (200 ms in, 160 ms out) when its
/// kind changes; within a kind it updates in place, so a chosen reason
/// stays and a warning isn't announced again. The main button keeps its
/// place: only its label and whether it can be pressed change. Reduced
/// motion: at once.
class CheckTotalSheet extends StatefulWidget {
  final TabLedger ledger;
  final TabChargeUseCase charges;
  final Map<String, ExpenseCategory> categories;
  final DateTime Function() clock;

  /// Their total, already typed in the payment sheet.
  final double? initialTotal;

  /// Opened from the payment sheet, where they meant to pay: "Add and
  /// settle up" is the filled button.
  final bool settleFirst;

  const CheckTotalSheet({
    super.key,
    required this.ledger,
    required this.charges,
    this.categories = const {},
    required this.clock,
    this.initialTotal,
    this.settleFirst = false,
  });

  static Future<CheckTotalOutcome?> show(
    BuildContext context, {
    required TabLedger ledger,
    required TabChargeUseCase charges,
    Map<String, ExpenseCategory> categories = const {},
    DateTime Function()? clock,
    double? initialTotal,
    bool settleFirst = false,
  }) {
    final key = GlobalKey<_CheckTotalSheetState>();
    return AppBottomSheet.show<CheckTotalOutcome>(
      context: context,
      // A save in flight can't be walked away from.
      confirmClose: () => Future.value(!(key.currentState?._saving ?? false)),
      builder: (_) => CheckTotalSheet(
        key: key,
        ledger: ledger,
        charges: charges,
        categories: categories,
        clock: clock ?? DateTime.now,
        initialTotal: initialTotal,
        settleFirst: settleFirst,
      ),
    );
  }

  @override
  State<CheckTotalSheet> createState() => _CheckTotalSheetState();
}

class _CheckTotalSheetState extends State<CheckTotalSheet> {
  /// How long typing pauses before the answer redraws.
  static const Duration settle = Duration(milliseconds: 250);

  /// How long a save runs before the button says so.
  static const Duration slow = Duration(milliseconds: 400);

  static List<String> get _reasons => [
    TabChargeCopy.delivery,
    TabChargeCopy.serviceCharge,
    TabChargeCopy.other,
  ];

  late final MoneyMath _money;
  late final TextEditingController _total;
  late final String _expenseId;
  late final String _paymentId;
  late DateTime _date;
  late final Future<TabChargeTarget?> _target;
  TabChargeTarget? _targetNow;

  /// Their total as the answer shows it: [_typed] once typing pauses.
  int? _shown;
  Timer? _pause;

  /// The chosen reason's index in [_reasons].
  int? _reason;

  /// "The total is right" was tapped for a total over double the tab.
  bool _bigChecked = false;

  bool _saving = false;
  bool _slow = false;
  Timer? _slowTimer;
  String? _error;

  /// Today's amount before and after the charge, for [_previewFor].
  ({SafeToSpendEntity before, SafeToSpendEntity after})? _preview;
  (int, DateTime)? _previewFor;

  String get _currency => widget.ledger.tab.currency;
  DateTime get _today => widget.clock().dateOnly;
  int get _owedUnits => _money.toUnits(widget.ledger.owed);

  @override
  void initState() {
    super.initState();
    _money = MoneyMath.forCurrency(_currency);
    _expenseId = const Uuid().v4();
    _paymentId = const Uuid().v4();
    _date = _today;
    final initial = widget.initialTotal;
    _total = TextEditingController(
      text: initial == null ? '' : MoneyInput.forInput(initial),
    );
    _shown = _typed;
    _target = widget.charges.targetFor(widget.ledger)
      ..then((t) {
        if (!mounted) return;
        setState(() => _targetNow = t);
        _loadPreview();
      });
  }

  @override
  void dispose() {
    _pause?.cancel();
    _slowTimer?.cancel();
    _total.dispose();
    super.dispose();
  }

  // ── Money ──────────────────────────────────────────────────────────────

  /// Their total in units: null while empty or not a number; zero counts.
  int? get _typed {
    final text = _total.text.trim();
    if (text.isEmpty || MoneyInput.decimalsError(text, _currency) != null) {
      return null;
    }
    final value = double.tryParse(text);
    if (value == null || value < 0 || !MoneyMath.isWithinLimit(value)) {
      return null;
    }
    return _money.toUnits(value);
  }

  String _format(int units) =>
      AppMoney.format(_money.toAmount(units), currency: _currency);

  _Answer get _answer {
    final total = _shown;
    if (total == null) return _Answer.empty;
    final diff = total - _owedUnits;
    if (diff == 0) return _Answer.same;
    if (diff < 0) return _Answer.less;
    final big = _owedUnits > 0 && total > 2 * _owedUnits;
    return big && !_bigChecked ? _Answer.big : _Answer.more;
  }

  int get _diff => (_shown ?? _owedUnits) - _owedUnits;

  String get _note =>
      _reason == null || _reasons[_reason!] == TabChargeCopy.other
      ? TabChargeCopy.extraCharge
      : _reasons[_reason!];

  // ── Typing ─────────────────────────────────────────────────────────────

  void _changed(String _) {
    _pause?.cancel();
    final reduced = AppMotion.isReduced(context);
    setState(() => _error = null);
    if (reduced) {
      _apply();
    } else {
      _pause = Timer(settle, _apply);
    }
  }

  /// Shows the answer for what is typed now. True when it changed.
  bool _apply() {
    _pause?.cancel();
    final typed = _typed;
    if (!mounted || typed == _shown) return false;
    setState(() => _shown = typed);
    _loadPreview();
    return true;
  }

  Future<void> _loadPreview() async {
    final target = _targetNow;
    final diff = _diff;
    if (target == null || diff <= 0) return;
    final key = (diff, _date);
    if (_previewFor == key) return;
    _previewFor = key;
    final preview = await widget.charges.preview(
      target,
      amount: _money.toAmount(diff),
      date: _date,
    );
    if (!mounted || _previewFor != key) return;
    setState(() => _preview = preview);
  }

  Future<void> _pickDate() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: TabChargeCopy.chargeDateHelp,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked.dateOnly;
      _preview = null;
    });
    _loadPreview();
  }

  // ── Saving ─────────────────────────────────────────────────────────────

  Future<void> _save({required bool settle}) async {
    if (_saving) return;
    // A tap within the pause saves what the button shows: if typing has
    // moved on, the button catches up first.
    if (_apply()) return;
    final target = await _target;
    final diff = _diff;
    if (!mounted || target == null || diff <= 0) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    _slowTimer = Timer(slow, () {
      if (mounted) setState(() => _slow = true);
    });
    final added = await widget.charges.add(
      tabId: widget.ledger.tab.id,
      target: target,
      amount: _money.toAmount(diff),
      date: _date,
      note: _note,
      expenseId: _expenseId,
    );
    switch (added) {
      case ExpenseError(:final failure):
        debugPrint('[error] Adding a charge: ${failure.message}');
        _slowTimer?.cancel();
        if (!mounted) return;
        setState(() {
          _saving = false;
          _slow = false;
          _error = failure.type == ExpenseErrorType.invalidInput
              ? failure.message
              : TabChargeCopy.saveFailed;
        });
      case ExpenseSuccess(:final data):
        String? paymentId;
        double? paid;
        var settleFailed = false;
        if (settle) {
          final result = await widget.charges.settle(
            widget.ledger.tab.id,
            paymentId: _paymentId,
          );
          switch (result) {
            case PayLaterSuccess(data: final amount):
              if (amount > 0) {
                paymentId = _paymentId;
                paid = amount;
              }
            case PayLaterError(:final failure):
              debugPrint('[error] Settling after a charge: ${failure.message}');
              settleFailed = true;
          }
        }
        _slowTimer?.cancel();
        if (!mounted) return;
        _saving = false;
        Navigator.of(context).pop(
          ChargeAdded(
            data,
            paymentId: paymentId,
            paid: paid,
            settleFailed: settleFailed,
          ),
        );
    }
  }

  // ── Layout ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduced = AppMotion.isReduced(context);
    final tab = widget.ledger.tab;
    final answer = _answer;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final typed = _typed;
    final live = typed == null ? null : typed - _owedUnits;
    final diffText = live == null
        ? '–'
        : live > 0
        ? '+${_format(live)}'
        : live < 0
        ? '−${_format(-live)}'
        : _format(0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(
          title: TabChargeCopy.title,
          subtitle: TabChargeCopy.subtitle(tab.name, _format(_owedUnits)),
          autofocusClose: widget.initialTotal != null,
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xs),
                AppAmountField(
                  key: const Key('checkTotalField'),
                  controller: _total,
                  currency: _currency,
                  label: TabChargeCopy.fieldLabel,
                  autofocus: widget.initialTotal == null,
                  errorText: MoneyInput.decimalsError(
                    _total.text.trim(),
                    _currency,
                  ),
                  onChanged: _changed,
                ),
                const SizedBox(height: AppSpacing.sm),
                // The difference rolls on every key, ahead of the answer.
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: 4,
                  children: [
                    Text(
                      TabChargeCopy.thisTab(_format(_owedUnits)),
                      style: muted,
                    ),
                    MergeSemantics(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${TabChargeCopy.difference} ', style: muted),
                          // "+₹40" and "−₹40" read left to right in every
                          // language: the sign stays before the amount.
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: RepaintBoundary(
                              child: RollingText(
                                diffText,
                                key: const Key('checkTotalDifference'),
                                style: (muted ?? const TextStyle()).copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _easeHeight(
                  AnimatedSwitcher(
                    duration: reduced ? Duration.zero : AppMotion.standard,
                    reverseDuration: reduced
                        ? Duration.zero
                        : AppMotion.crossFade,
                    switchInCurve: AppMotion.lineOut,
                    switchOutCurve: AppMotion.lineIn,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: AlignmentDirectional.topStart,
                      children: [...previous, if (current != null) current],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.04),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(answer),
                      child: _body(answer, muted),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      key: const Key('checkTotalError'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: _buttons(answer),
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

  Widget _body(_Answer answer, TextStyle? muted) {
    final theme = Theme.of(context);
    return switch (answer) {
      _Answer.empty => Text(TabChargeCopy.emptyHint, style: muted),
      _Answer.same => Semantics(
        liveRegion: true,
        child: Text(TabChargeCopy.same, style: theme.textTheme.bodyLarge),
      ),
      _Answer.big => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              TabChargeCopy.bigWarning,
              key: const Key('checkTotalBigWarning'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          LineTextLink(
            key: const Key('checkTotalBigConfirm'),
            label: TabChargeCopy.totalIsRight,
            onTap: () => setState(() => _bigChecked = true),
          ),
        ],
      ),
      _Answer.more => _more(muted),
      _Answer.less => _less(muted),
    };
  }

  Widget _more(TextStyle? muted) {
    final theme = Theme.of(context);
    final target = _targetNow;
    final today = _today;
    final category = target == null
        ? null
        : widget.categories[target.categoryId]?.name;
    final day = _date == today
        ? TabChargeCopy.today
        : TabChargeCopy.onDay(TabTile.formatDay(_date, today: today));
    final preview = _preview;
    final previewKey = (_diff, _date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_owedUnits > 0 && (_shown ?? 0) > 2 * _owedUnits) ...[
          Text(TabChargeCopy.bigChecked, style: muted),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (target == null)
          Text(TabChargeCopy.noBudget, style: muted)
        else ...[
          FadeSwap(
            swapKey: (
              day,
              preview != null && _previewFor == previewKey ? preview : null,
            ),
            alignment: AlignmentDirectional.topStart,
            child: Text(
              [
                TabChargeCopy.counted(category ?? widget.ledger.tab.name, day),
                if (preview != null && _previewFor == previewKey)
                  TabChargeCopy.leftToday(preview.before, preview.after),
              ].join(' '),
              key: const Key('checkTotalBudgetLine'),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineTextLink(
              key: const Key('checkTotalDate'),
              label: TabChargeCopy.changeDate,
              onTap: _saving ? null : _pickDate,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(TabChargeCopy.reasonLabel, style: muted),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final (i, reason) in _reasons.indexed)
              ChoiceChip(
                key: Key('checkTotalReason_$i'),
                label: Text(reason),
                selected: _reason == i,
                onSelected: _saving
                    ? null
                    : (on) => setState(() => _reason = on ? i : null),
              ),
          ],
        ),
      ],
    );
  }

  Widget _less(TextStyle? muted) {
    final theme = Theme.of(context);
    final today = _today;
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    final owing = [
      for (final line in widget.ledger.purchases.reversed)
        if (_money.toUnits(line.owes) > 0) line,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          TabChargeCopy.less(_format(-_diff)),
          key: const Key('checkTotalLess'),
          style: theme.textTheme.bodyMedium,
        ),
        // iOS's number pad has no Done key: this puts it away.
        if (keyboardUp)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineTextLink(
              key: const Key('checkTotalShowPurchases'),
              label: TabChargeCopy.showPurchases,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        for (final line in owing)
          ListTile(
            key: Key('checkTotalPurchase_${line.expense.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              purchaseTitle(
                line.expense,
                categoryName: widget.categories[line.expense.categoryId]?.name,
              ),
            ),
            subtitle: Text(
              TabTile.formatDay(line.expense.date, today: today),
              style: muted,
            ),
            trailing: Text(
              AppMoney.format(line.owes, currency: _currency),
              style: theme.textTheme.bodyLarge,
            ),
            onTap: () =>
                Navigator.of(context).pop(OpenPurchase(line.expense.id)),
          ),
      ],
    );
  }

  /// The main button keeps its place for every answer; the second one
  /// comes and goes under it.
  Widget _buttons(_Answer answer) {
    final reduced = AppMotion.isReduced(context);
    final diff = _diff;
    final ready = _targetNow != null && !_saving;
    final String label;
    final VoidCallback? onMain;
    Widget? second;
    switch (answer) {
      case _Answer.empty:
        label = TabChargeCopy.addTheDifference;
        onMain = null;
      case _Answer.big:
        label = TabChargeCopy.checkTheAmount;
        onMain = null;
      case _Answer.more:
        final charge = TabChargeCopy.addCharge(_format(diff));
        final both = TabChargeCopy.addAndSettle(_format(_shown ?? 0));
        label = widget.settleFirst ? both : charge;
        onMain = ready ? () => _save(settle: widget.settleFirst) : null;
        second = OutlinedButton(
          key: const Key('checkTotalSecond'),
          onPressed: ready ? () => _save(settle: !widget.settleFirst) : null,
          child: Text(widget.settleFirst ? charge : both),
        );
      case _Answer.less:
        final amount = _money.toAmount(-diff);
        label = TabChargeCopy.recordPayment(_format(-diff));
        onMain = () => Navigator.of(context).pop(PaymentInstead(amount));
        second = TextButton(
          key: const Key('checkTotalSecond'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(TabChargeCopy.keepAsIs),
        );
      case _Answer.same:
        label = TabChargeCopy.done;
        onMain = () => Navigator.of(context).pop();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryButton(
          buttonKey: const Key('checkTotalMain'),
          label: _slow ? TabChargeCopy.adding : label,
          isLoading: _slow,
          onPressed: onMain,
        ),
        _easeHeight(
          AnimatedSwitcher(
            duration: reduced ? Duration.zero : AppMotion.standard,
            reverseDuration: reduced ? Duration.zero : AppMotion.crossFade,
            child: second == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    key: ValueKey(answer),
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: SizedBox(width: double.infinity, child: second),
                  ),
          ),
        ),
      ],
    );
  }
}
