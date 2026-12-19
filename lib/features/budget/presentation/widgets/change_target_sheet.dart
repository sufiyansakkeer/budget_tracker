import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../dashboard/presentation/widgets/safe_to_spend_copy.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../domain/services/budget_calculation_service.dart';
import '../../domain/services/safe_to_spend_calculator.dart';
import '../budget_form/budget_draft_preview.dart';
import '../../../../l10n/l10n.dart';

/// What Apply saves from [ChangeTargetSheet]: the set-asides (null = not
/// set), the budget amount and the end date.
@immutable
class TargetChange {
  final double? reserved;
  final double? savings;
  final double amount;
  final DateTime endDate;

  const TargetChange({
    required this.reserved,
    required this.savings,
    required this.amount,
    required this.endDate,
  });
}

/// "Change Today's Safe Spending": every lever on the amount in one sheet,
/// and nothing typed ever leaves it. The savings goal and kept aside are
/// fields; Budget amount opens in place as a field like them; End date
/// opens the date picker over the sheet. Each lever shows its own effect a
/// day under it, end-aligned ("No change" when nothing moves), checked as
/// it is typed: a value that can't be saved says why under its field,
/// drops out of the preview, and Apply waits for it.
///
/// The levers scroll; the preview (today and from tomorrow, each from →
/// to) and Apply stay pinned together at the foot of a sheet capped at 70%
/// of the screen. A failed save keeps the sheet open with a notice above
/// Apply; a saved change closes it with what changed ([show]'s result).
class ChangeTargetSheet extends StatefulWidget {
  final SafeToSpendInput input;

  /// The budget the levers change, for working out a new end date with
  /// the bills that fall in it ([readSources]); without it a new end date
  /// is worked out on [input] as it is.
  final BudgetEntity? budget;

  /// Saves the change; false when it couldn't be saved.
  final Future<bool> Function(TargetChange change) onApply;

  /// Reads, once, what a new end date needs (every bill and budget, the
  /// budget's expenses); null or a failed read leaves [input] as it is.
  final Future<BudgetDraftSources?> Function()? readSources;

  const ChangeTargetSheet({
    super.key,
    required this.input,
    required this.onApply,
    this.budget,
    this.readSources,
  });

  /// The sheet over [context]; completes with what to tell the user once
  /// the change is saved, or null when it was left. With something
  /// changed, a swipe down, a tap outside, Back or Close asks first.
  static Future<String?> show(
    BuildContext context, {
    required SafeToSpendInput input,
    required Future<bool> Function(TargetChange change) onApply,
    BudgetEntity? budget,
    Future<BudgetDraftSources?> Function()? readSources,
  }) {
    final key = GlobalKey<_ChangeTargetSheetState>();
    return AppBottomSheet.show<String>(
      context: context,
      confirmClose: () =>
          key.currentState?._confirmClose() ?? Future.value(true),
      builder: (_) => ChangeTargetSheet(
        key: key,
        input: input,
        budget: budget,
        onApply: onApply,
        readSources: readSources,
      ),
    );
  }

  @override
  State<ChangeTargetSheet> createState() => _ChangeTargetSheetState();
}

/// A lever's value: what it is now, and why it can't be used, if it can't.
typedef _Lever<T> = ({T value, String? error});

class _ChangeTargetSheetState extends State<ChangeTargetSheet> {
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  late final _savings = TextEditingController(
    text: _text(widget.input.savingsTarget),
  );
  late final _kept = TextEditingController(
    text: _text(widget.input.reservedAmount),
  );
  late final _amount = TextEditingController(
    text: MoneyInput.forInput(widget.input.budgetAmount),
  );
  late final SafeToSpendEntity _base = _calculator.calculate(widget.input);
  late DateTime _end = widget.input.endDate.dateOnly;

  /// Budget amount was tapped: it is a field now.
  bool _amountOpen = false;
  bool _saving = false;
  bool _saveFailed = false;
  BudgetDraftSources? _sources;

  static String _text(double? v) =>
      v == null || v == 0 ? '' : MoneyInput.forInput(v);

  String get _cur => widget.input.currency;
  String _money(double v) => AppMoney.format(v, currency: _cur);

  @override
  void dispose() {
    _savings.dispose();
    _kept.dispose();
    _amount.dispose();
    super.dispose();
  }

  // ── Levers ─────────────────────────────────────────────────────────────

  /// The budget amount: typed once opened, else as it is.
  _Lever<double> get _amountLever {
    final original = widget.input.budgetAmount;
    if (!_amountOpen) return (value: original, error: null);
    final v = double.tryParse(_amount.text.trim());
    if (v == null || v <= 0) {
      return (value: original, error: L10n.current.budgetTargetAboveZero);
    }
    if (!MoneyMath.isWithinLimit(v)) {
      return (
        value: original,
        error: L10n.current.budgetTargetBelowMax(MoneyMath.maxAmountLabel),
      );
    }
    return (value: v, error: null);
  }

  /// A set-aside typed in [c]: empty is not set; more than the budget
  /// amount can't be saved and says so with the figure.
  _Lever<double?> _setAside(TextEditingController c, double? original) {
    final text = c.text.trim();
    if (text.isEmpty) return (value: null, error: null);
    final v = double.tryParse(text);
    if (v == null || v < 0) {
      return (value: original, error: L10n.current.budgetTargetZeroOrMore);
    }
    final amount = _amountLever.value;
    if (v > amount) {
      return (
        value: original,
        error: L10n.current.budgetTargetNotAboveBudget(_money(amount)),
      );
    }
    return (value: v <= 0 ? null : v, error: null);
  }

  _Lever<double?> get _savingsLever =>
      _setAside(_savings, widget.input.savingsTarget);
  _Lever<double?> get _keptLever =>
      _setAside(_kept, widget.input.reservedAmount);

  bool get _hasError =>
      _amountLever.error != null ||
      _savingsLever.error != null ||
      _keptLever.error != null;

  /// Whether closing now would lose a change.
  bool get _isDirty {
    final i = widget.input;
    return _end != i.endDate.dateOnly ||
        _savings.text.trim() != _text(i.savingsTarget) ||
        _kept.text.trim() != _text(i.reservedAmount) ||
        (_amountOpen &&
            _amount.text.trim() != MoneyInput.forInput(i.budgetAmount));
  }

  Future<bool> _confirmClose() {
    if (_saving) return Future.value(false);
    if (!_isDirty) return Future.value(true);
    FocusManager.instance.primaryFocus?.unfocus();
    final box = context.findRenderObject() as RenderBox?;
    return ConfirmationDialog.show(
      context: context,
      title: context.l10n.budgetFormDiscardChanges,
      message: context.l10n.budgetFormChangesNotSaved,
      confirmLabel: context.l10n.commonDiscard,
      cancelLabel: context.l10n.commonKeepEditing,
      isDestructive: true,
      origin: box == null || !box.hasSize
          ? null
          : box.localToGlobal(box.size.center(Offset.zero)),
    );
  }

  // ── Figures ────────────────────────────────────────────────────────────

  /// The engine with these levers. A new end date is worked out with the
  /// bills in the new dates when they could be read ([BudgetDraftPreview]).
  SafeToSpendEntity _figures({
    required double amount,
    required DateTime end,
    required double? reserved,
    required double? savings,
  }) {
    final i = widget.input;
    final budget = widget.budget;
    final sources = _sources;
    if (end != i.endDate.dateOnly && budget != null && sources != null) {
      final draft = BudgetDraftPreview.of(
        budget.copyWith(
          monthlyAmount: amount,
          endDate: end,
          reservedAmount: reserved,
          savingsTarget: savings,
          clearReservedAmount: reserved == null,
          clearSavingsTarget: savings == null,
        ),
        sources: sources,
        today: i.today,
        editing: true,
      );
      if (draft != null) return draft.e;
    }
    return _calculator.calculate(
      SafeToSpendInput(
        budgetId: i.budgetId,
        budgetName: i.budgetName,
        currency: i.currency,
        startDate: i.startDate,
        endDate: end,
        today: i.today,
        budgetAmount: amount,
        periodSpent: i.periodSpent,
        todaySpent: i.todaySpent,
        committedSpentInPeriod: i.committedSpentInPeriod,
        committedSpentToday: i.committedSpentToday,
        commitments: i.commitments,
        currencyExcluded: i.currencyExcluded,
        unlinked: i.unlinked,
        reservedAmount: reserved,
        savingsTarget: savings,
        thresholds: i.thresholds,
      ),
    );
  }

  /// [_figures] with one lever changed and the others as they were.
  SafeToSpendEntity _only({
    double? amount,
    DateTime? end,
    _Lever<double?>? reserved,
    _Lever<double?>? savings,
  }) {
    final i = widget.input;
    return _figures(
      amount: amount ?? i.budgetAmount,
      end: end ?? i.endDate.dateOnly,
      reserved: reserved == null ? i.reservedAmount : reserved.value,
      savings: savings == null ? i.savingsTarget : savings.value,
    );
  }

  /// Tomorrow's target, or today's on the last day.
  static double _target(SafeToSpendEntity e) =>
      e.tomorrowIfNoMoreSpending ?? e.dailySafeToSpend;

  // ── Actions ────────────────────────────────────────────────────────────

  void _openAmount() => setState(() => _amountOpen = true);

  Future<void> _pickEnd() async {
    final i = widget.input;
    final today = i.today.dateOnly;
    final earliest = i.startDate.dateOnly.addDays(1);
    final first = earliest.isAfter(today) ? earliest : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _end.isBefore(first) ? first : _end,
      firstDate: _end.isBefore(first) ? _end : first,
      lastDate: DateTime(2100),
      helpText: context.l10n.budgetFormEndDateHelp,
    );
    if (picked == null || !mounted) return;
    if (_sources == null && widget.readSources != null) {
      try {
        _sources = await widget.readSources!();
      } catch (e) {
        debugPrint('[error] Reading bills for a new end date: $e');
      }
      if (!mounted) return;
    }
    setState(() {
      _end = picked.dateOnly;
      _saveFailed = false;
    });
  }

  Future<void> _apply() async {
    if (_saving || _hasError) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final reserved = _keptLever.value;
    final savings = _savingsLever.value;
    final amount = _amountLever.value;
    final after = _figures(
      amount: amount,
      end: _end,
      reserved: reserved,
      savings: savings,
    );
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    var saved = false;
    try {
      saved = await widget.onApply(
        TargetChange(
          reserved: reserved,
          savings: savings,
          amount: amount,
          endDate: _end,
        ),
      );
    } catch (e) {
      debugPrint("[error] Changing Today's Safe Spending: $e");
    }
    if (!mounted) return;
    if (!saved) {
      setState(() {
        _saving = false;
        _saveFailed = true;
      });
      return;
    }
    Navigator.of(context).pop(_savedNotice(after));
  }

  /// "Today's Safe Spending updated. Today ₹822.72, from tomorrow about
  /// ₹847.61."
  String _savedNotice(SafeToSpendEntity after) {
    final t = L10n.current;
    if (!after.isRunning) return t.budgetTargetSaved;
    final today = SafeToSpendCopy.safeAmount(after.dailySafeToSpend, _cur);
    final tomorrow = after.tomorrowIfNoMoreSpending;
    return tomorrow == null
        ? t.budgetTargetSavedToday(today)
        : t.budgetTargetSavedTomorrow(
            today,
            SafeToSpendCopy.safeAmount(tomorrow, _cur),
          );
  }

  // ── Layout ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final i = widget.input;
    final today = i.today.dateOnly;
    final amount = _amountLever;
    final savings = _savingsLever;
    final kept = _keptLever;
    final after = _figures(
      amount: amount.value,
      end: _end,
      reserved: kept.value,
      savings: savings.value,
    );
    final baseTarget = _target(_base);
    double effectOf(SafeToSpendEntity e) => _target(e) - baseTarget;

    /// "−₹47.62 a day", end-aligned under its lever; "No change" when
    /// nothing moves. Spoken with its day.
    Widget effect(double perDay, {Key? key}) {
      final none = perDay.abs() < 0.005;
      final up = perDay > 0;
      final figure = _money(perDay.abs());
      return Align(
        key: key,
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Text(
            none
                ? context.l10n.budgetTargetNoChange
                : up
                ? context.l10n.budgetTargetUpADay(figure)
                : context.l10n.budgetTargetDownADay(figure),
            semanticsLabel: none
                ? context.l10n.budgetTargetNoChange
                : CurrencyFormatter.forSpeech(
                    up
                        ? context.l10n.budgetTargetMoreFromTomorrow(figure)
                        : context.l10n.budgetTargetLessFromTomorrow(figure),
                  ),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: none
                  ? scheme.onSurfaceVariant
                  : up
                  ? context.tone(AppTone.positive).accent
                  : context.tone(AppTone.caution).accent,
            ),
          ),
        ),
      );
    }

    final endChanged = _end != i.endDate.dateOnly;
    final levers = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppAmountField(
          key: const Key('targetSavingsField'),
          controller: _savings,
          currency: _cur,
          label: context.l10n.planSavingsGoal,
          helperText: context.l10n.budgetTargetSavingsHelp,
          errorText: savings.error,
          onChanged: (_) => setState(() => _saveFailed = false),
        ),
        if (savings.error == null)
          effect(
            effectOf(_only(savings: savings)),
            key: const Key('targetSavingsEffect'),
          ),
        const SizedBox(height: AppSpacing.sm),
        AppAmountField(
          key: const Key('targetKeptField'),
          controller: _kept,
          currency: _cur,
          label: context.l10n.planKeptAside,
          helperText: context.l10n.budgetTargetKeptHelp,
          errorText: kept.error,
          onChanged: (_) => setState(() => _saveFailed = false),
        ),
        if (kept.error == null)
          effect(
            effectOf(_only(reserved: kept)),
            key: const Key('targetKeptEffect'),
          ),
        if (_amountOpen) ...[
          const SizedBox(height: AppSpacing.sm),
          AppAmountField(
            key: const Key('targetAmountField'),
            controller: _amount,
            currency: _cur,
            label: context.l10n.budgetTargetAmount,
            helperText: context.l10n.budgetTargetWas(_money(i.budgetAmount)),
            errorText: amount.error,
            roundsDown: true,
            autofocus: true,
            onChanged: (_) => setState(() => _saveFailed = false),
          ),
          if (amount.error == null)
            effect(
              effectOf(_only(amount: amount.value)),
              key: const Key('targetAmountEffect'),
            ),
        ],
        const SizedBox(height: AppSpacing.sm),
        AppGroupedList(
          children: [
            AppListRow(
              key: const Key('targetEndDate'),
              leading: const Icon(Icons.event_outlined),
              title: context.l10n.budgetTargetEndDate,
              subtitle: endChanged
                  ? context.l10n.budgetTargetEndWas(
                      AppDates.weekday(_end, now: today),
                      AppDates.weekday(i.endDate, now: today),
                    )
                  : context.l10n.budgetTargetEndMoreDays(
                      AppDates.weekday(_end, now: today),
                    ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _saving ? null : _pickEnd,
            ),
            if (!_amountOpen)
              AppListRow(
                key: const Key('targetAmountRow'),
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: context.l10n.budgetTargetAmount,
                subtitle: _money(i.budgetAmount),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _saving ? null : _openAmount,
              ),
          ],
        ),
        if (endChanged)
          effect(effectOf(_only(end: _end)), key: const Key('targetEndEffect')),
      ],
    );

    final foot = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Preview(base: _base, after: after, currency: _cur),
        if (_saveFailed) ...[
          const SizedBox(height: AppSpacing.sm),
          AppNotice(
            key: const Key('targetSaveFailed'),
            tone: AppTone.caution,
            icon: Icons.error_outline_rounded,
            title: context.l10n.budgetTargetSaveFailed,
            message: context.l10n.budgetTargetNumbersKept,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          key: const Key('targetApply'),
          onPressed: _saving || _hasError ? null : _apply,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: Text(
            _saving
                ? context.l10n.budgetTargetApplying
                : context.l10n.commonApply,
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // At most 70% of the screen; the levers scroll, the preview and
        // Apply stay at the foot.
        final cap = MediaQuery.sizeOf(context).height * 0.7;
        final max = constraints.maxHeight.isFinite
            ? (constraints.maxHeight < cap ? constraints.maxHeight : cap)
            : cap;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: max),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: AppSheetHeader(
                  title: context.l10n.budgetTargetTitle,
                  padding: EdgeInsets.zero,
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  key: const Key('targetLevers'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: levers,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                child: foot,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Both days the change touches: "Today ₹868.18 → ₹822.72" and "From
/// tomorrow ₹895.23 → ₹847.61", each spoken "from … to …" (a budget that
/// doesn't run today shows its first day's amount alone).
class _Preview extends StatelessWidget {
  final SafeToSpendEntity base;
  final SafeToSpendEntity after;
  final String currency;

  const _Preview({
    required this.base,
    required this.after,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String money(double v) => SafeToSpendCopy.safeAmount(v, currency);

    final l10n = context.l10n;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    Widget row(String label, double from, double to, {bool over = false}) {
      final a = money(from);
      final b = money(to);
      final same = a == b;
      final extra = over ? l10n.budgetTargetOverBudgetTail : '';
      // "₹800 → ₹750" reads left to right in every language.
      final change = rtl ? '\u2066$a → $b\u2069' : '$a → $b';
      return Semantics(
        container: true,
        excludeSemantics: true,
        label: CurrencyFormatter.forSpeech(
          same
              ? l10n.budgetTargetRowSame(label, a)
              : over
              ? l10n.budgetTargetRowChangeOver(label, a, b)
              : l10n.budgetTargetRowChange(label, a, b),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                same ? a : '$change$extra',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final over =
        after.status == SafeToSpendStatus.overBudget &&
        base.status != SafeToSpendStatus.overBudget;
    final tomorrowFrom = base.tomorrowIfNoMoreSpending;
    final tomorrowTo = after.tomorrowIfNoMoreSpending;
    return Container(
      key: const Key('targetPreview'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.smd,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (base.isRunning) ...[
            row(
              l10n.commonToday,
              base.dailySafeToSpend,
              after.dailySafeToSpend,
              over: over,
            ),
            if (tomorrowFrom != null && tomorrowTo != null)
              row(l10n.budgetTargetFromTomorrow, tomorrowFrom, tomorrowTo),
          ] else
            row(
              l10n.budgetTargetADay,
              base.dailySafeToSpend,
              after.dailySafeToSpend,
            ),
        ],
      ),
    );
  }
}
