import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_amount_pad.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/refused_key_note.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../expenses/presentation/quick_add/add_parts.dart';
import '../../../expenses/presentation/quick_add/amount_entry.dart';
import '../../domain/entities/loan_entry.dart';
import '../../domain/entities/loan_failure.dart';
import '../../domain/services/loan_budgets.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/repayment_draft.dart';
import '../../domain/usecases/loan_repayment_usecase.dart';
import '../loan_access.dart';
import '../loan_actions.dart';
import '../loan_copy.dart';
import 'loan_budget_sheet.dart';
import 'loan_change_rows.dart';

/// Which figure of the sum the keys type.
enum _Field { repaid, left }

/// Records a repayment, or changes one, as the subtraction it is: what was
/// owed, less what was repaid, leaves what is still owed. Either of the
/// last two can be typed and the other works itself out.
///
/// It opens on the full amount, so one tap records a full repayment, and it
/// can't record more than is owed.
class RepaymentSheet extends StatefulWidget {
  final LoanLedger ledger;
  final LoanBudgets? budgets;
  final LoanEntry? editing;
  final ScaffoldMessengerState messenger;

  const RepaymentSheet({
    super.key,
    required this.ledger,
    required this.budgets,
    this.editing,
    required this.messenger,
  });

  static bool _opening = false;

  /// How long typing pauses before a screen reader is told the figures.
  static const announceDelay = Duration(milliseconds: 700);

  /// Records a repayment of [ledger]. True once one is saved.
  static Future<bool> record(BuildContext context, LoanLedger ledger) =>
      _show(context, ledger);

  /// Changes or removes [entry].
  static Future<bool> edit(
    BuildContext context,
    LoanLedger ledger,
    LoanEntry entry,
  ) => _show(context, ledger, editing: entry);

  static Future<bool> _show(
    BuildContext context,
    LoanLedger ledger, {
    LoanEntry? editing,
  }) async {
    if (_opening) return false;
    _opening = true;
    final LoanBudgets? budgets;
    try {
      budgets = await LoanAccess.budgets();
    } finally {
      _opening = false;
    }
    if (!context.mounted) return false;
    final messenger = ScaffoldMessenger.of(context);
    final key = GlobalKey<_RepaymentSheetState>();
    final saved = await AppBottomSheet.show<bool>(
      context: context,
      confirmClose: () =>
          key.currentState?._confirmClose() ?? Future.value(true),
      builder: (_) => RepaymentSheet(
        key: key,
        ledger: ledger,
        budgets: budgets,
        editing: editing,
        messenger: messenger,
      ),
    );
    return saved ?? false;
  }

  @override
  State<RepaymentSheet> createState() => _RepaymentSheetState();
}

class _RepaymentSheetState extends State<RepaymentSheet> {
  late final String _entryId = widget.editing?.id ?? const Uuid().v4();
  final RefusedKeyController _refused = RefusedKeyController();

  _Field _field = _Field.repaid;

  /// The first key replaces the figure it lands on.
  bool _fresh = true;
  late AmountEntry _repaid;

  /// What was typed as still owed; null while it works itself out.
  AmountEntry? _left;
  bool _rest = false;
  late DateTime _date;

  /// The budget wanted; [_budgetId] is the one that can take [_date].
  String? _wanted;
  String? _budgetId;
  bool _saving = false;
  Timer? _announce;
  String? _error;

  late final double _initialAmount;
  late final DateTime _initialDate;
  late final String? _initialBudget;

  LoanLedger get _ledger => widget.ledger;
  bool get _lent => _ledger.loan.isLent;
  bool get _isEdit => widget.editing != null;
  String get _currency => _ledger.loan.currency;
  String get _first => LoanCopy.first(_ledger.loan.person.name);
  AppLocalizations get _t => context.l10n;
  String _money(double v) => LoanCopy.money(v, _currency);

  RepaymentDraft get _draft => RepaymentDraft(
    ledger: _ledger,
    editing: widget.editing,
    amount: _repaid.value,
    letRestGo: _rest,
    date: _date,
    budgetId: _budgetId,
  );

  /// More typed as still owed than was owed.
  bool get _leftTooMuch => (_left?.value ?? 0) > _draft.owed;

  bool get _bad => _draft.over > 0 || _leftTooMuch;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    _date = editing?.date.dateOnly ?? _ledger.today;
    _repaid = AmountEntry.of(editing?.amount ?? _ledger.outstanding, _currency);
    final budgets = widget.budgets;
    _budgetId = editing != null
        ? editing.budgetId
        : budgets == null
        ? null
        : RepaymentDraft.budgetFor(_ledger, budgets, date: _date);
    _wanted = editing != null
        ? _budgetId
        : RepaymentDraft.wantedBudget(_ledger);
    _initialAmount = _repaid.value;
    _initialDate = _date;
    _initialBudget = _budgetId;
  }

  @override
  void dispose() {
    _announce?.cancel();
    _refused.dispose();
    super.dispose();
  }

  bool get _isDirty =>
      _repaid.value != _initialAmount ||
      _date != _initialDate ||
      _budgetId != _initialBudget ||
      _rest;

  Future<bool> _confirmClose() {
    if (_saving) return Future.value(false);
    if (!_isDirty) return Future.value(true);
    final box = context.findRenderObject() as RenderBox?;
    return ConfirmationDialog.show(
      context: context,
      title: _isEdit ? _t.payLaterDiscardChanges : _t.loanDiscardRepayment,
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

  // ── Typing ─────────────────────────────────────────────────────────────

  void _focus(_Field field) => setState(() {
    _field = field;
    _fresh = true;
    _left = null;
  });

  void _onKey(AmountPadKey key) {
    if (_saving) return;
    final typing = _field == _Field.repaid
        ? _repaid
        : _left ?? AmountEntry.of(_draft.left, _currency);
    final from = _fresh ? typing.clear() : typing;
    final refusal = from.refusal(key);
    if (refusal != null) {
      _refused.refuse(refusal);
      return;
    }
    final next = switch (key) {
      DigitKey(:final digit) => from.digit(digit),
      DecimalKey() => from.decimal(),
      BackspaceKey() => from.backspace(),
    };
    setState(() => _type(next));
    _announceSoon();
  }

  /// With a screen reader on, says both figures once the keys stop: each
  /// changes with the other, and neither row has the focus.
  void _announceSoon() {
    _announce?.cancel();
    _announce = Timer(RepaymentSheet.announceDelay, () {
      if (!mounted || !MediaQuery.accessibleNavigationOf(context)) return;
      final repaid = _money(_repaid.value);
      final left = _money(_left?.value ?? _draft.left);
      SemanticsService.announce(
        CurrencyFormatter.forSpeech(
          _bad
              ? '${LoanCopy.repaidBy(_ledger.loan)} $repaid'
              : '${LoanCopy.repaidBy(_ledger.loan)} $repaid. '
                    '${_t.loanStillOwed} $left',
        ),
        Directionality.of(context),
      );
    });
  }

  void _type(AmountEntry next) {
    _fresh = false;
    _error = null;
    if (_field == _Field.left) {
      _left = next;
      _repaid = AmountEntry.of(_draft.repaidFor(next.value), _currency);
    } else {
      _repaid = next;
      if (_draft.rest <= 0) _rest = false;
    }
  }

  void _useAll() => setState(() {
    _field = _Field.repaid;
    _repaid = AmountEntry.of(_draft.owed, _currency);
    _left = null;
    _fresh = true;
  });

  void _toggleRest() {
    AppHaptics.selection();
    setState(() {
      _rest = !_rest;
      _field = _Field.repaid;
      _left = null;
      _fresh = true;
    });
  }

  // ── The date and the budget ────────────────────────────────────────────

  Future<void> _pickDate() async {
    final first = _ledger.principal.date.dateOnly;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.isBefore(first) ? _date : first,
      lastDate: _ledger.today,
      helpText: _t.loanPaidOnHelp,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked.dateOnly;
      _error = null;
      final budgets = widget.budgets;
      if (budgets != null) {
        _budgetId = RepaymentDraft.refit(
          _wanted,
          _ledger,
          budgets,
          date: _date,
        );
      }
    });
  }

  Future<void> _pickBudget(LoanBudgets budgets) async {
    final choice = await LoanBudgetSheet.show(
      context,
      budgets: budgets,
      currency: _currency,
      date: _date,
      selected: _budgetId,
      leaves: !_lent,
    );
    if (choice == null || !mounted) return;
    setState(() {
      _wanted = _budgetId = choice.id;
      _error = null;
    });
  }

  /// Why this isn't income or spending, and who pays it.
  String? _why(LoanBudgets budgets) {
    final holder = _lent ? null : budgets.byId(_ledger.loan.setAsideBudgetId);
    final budget = budgets.byId(_budgetId);
    final moved = LoanCopy.movedBudget(
      budgets,
      wanted: _wanted,
      used: _budgetId,
    );
    if (moved != null) return moved;
    if (budget == null) {
      return holder == null
          ? _t.loanEffectNoChange
          : _t.loanWhyNoBudgetHeld(holder.name);
    }
    if (budgets.hasEnded(budget)) {
      return holder == null || holder.id == budget.id
          ? _t.loanWhyEnded(budget.name)
          : _t.loanWhyEndedHeld(budget.name, holder.name);
    }
    if (_lent) return _t.loanWhyOwnMoney;
    return holder == null
        ? _t.loanWhyGivingBack
        : holder.id == budget.id
        ? _t.loanWhyFromSetAside(holder.name)
        : _t.loanWhyOtherPays(budget.name, holder.name);
  }

  // ── Saving ─────────────────────────────────────────────────────────────

  bool get _canSave => !_bad && _repaid.value > 0 && !_saving;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repayments = getIt<LoanRepaymentUseCase>();
    final draft = _draft;
    final editing = widget.editing;
    final result = editing == null
        ? await repayments.record(
            entryId: _entryId,
            loanId: _ledger.loan.id,
            amount: draft.amount,
            date: draft.date,
            budgetId: draft.budgetId,
            letRestGo: draft.letGo > 0,
          )
        : await repayments.update(
            entryId: editing.id,
            amount: draft.amount,
            date: draft.date,
            budgetId: draft.budgetId,
            note: editing.note,
          );
    if (editing != null) {
      _finish(
        result,
        (_) => _t.loanRepaymentChanged,
        undo: () => repayments.update(
          entryId: editing.id,
          amount: editing.amount,
          date: editing.date,
          budgetId: editing.budgetId,
          note: editing.note,
        ),
      );
      return;
    }
    _finish(
      result,
      (after) => after.isOpen
          ? _t.loanRecorded(_money(draft.amount), _money(after.outstanding))
          : draft.letGo > 0
          ? _t.loanSettledBoth(_money(draft.amount), _money(draft.letGo))
          : _lent
          ? _t.loanRepaidFullThey(_first)
          : _t.loanRepaidFullYou,
      undo: () => repayments.remove([
        _entryId,
        if (draft.letGo > 0) '${_entryId}_rest',
      ]),
    );
  }

  Future<void> _remove(LoanEntry entry) async {
    if (_saving) return;
    setState(() => _saving = true);
    final repayments = getIt<LoanRepaymentUseCase>();
    _finish(
      await repayments.remove([entry.id]),
      (_) => _t.loanRepaymentRemoved,
      undo: () => repayments.putBack([entry]),
    );
  }

  void _finish(
    LoanResult<LoanLedger> result,
    String Function(LoanLedger after) message, {
    required LoanWriteCall undo,
  }) {
    if (!mounted) return;
    final error = LoanActions.closeSheet(
      context,
      result,
      messenger: widget.messenger,
      budgets: widget.budgets,
      message: message,
      undo: undo,
    );
    if (error == null) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final large = AppSizes.isLargeText(context);
    final chip = AddChip(
      key: const Key('repaymentDate'),
      icon: Icons.calendar_today_outlined,
      label: LoanCopy.dayOrToday(_date, _ledger.today),
      onTap: _pickDate,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(
          title: _isEdit
              ? _t.loanEditRepayment
              : _lent
              ? _t.loanNameRepays(_first)
              : _t.loanRepayName(_first),
          trailing: large ? null : chip,
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.mlg,
            0,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mlg),
            child: _body(context, large ? chip : null),
          ),
        ),
        _dock(context),
      ],
    );
  }

  Widget _body(BuildContext context, Widget? dateChip) {
    final scheme = Theme.of(context).colorScheme;
    final draft = _draft;
    final budgets = widget.budgets;
    final muted = LineType.bodyLarge.copyWith(color: scheme.onSurfaceVariant);
    final owed = _money(draft.owed);
    final why = budgets == null || _bad ? null : _why(budgets);
    // Something is left to let go of, on a new repayment.
    final canLetGo =
        !_isEdit && !_bad && (_rest || (draft.amount > 0 && draft.rest > 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dateChip != null) ...[dateChip, const SizedBox(height: 8)],
        RefusedKeyNote(
          controller: _refused,
          figure: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _lent
                              ? _t.loanNameOwes(_first)
                              : LoanCopy.sideTitle(_ledger.loan.direction),
                          style: muted,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        child: Text(
                          owed,
                          semanticsLabel: CurrencyFormatter.speechLabel(owed),
                          style: loanFigure(
                            context,
                            16,
                          ).copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _SumRow(
                key: const Key('repaymentRepaid'),
                label: LoanCopy.repaidBy(_ledger.loan),
                sign: '−',
                figure: _figure(_repaid, typing: _field == _Field.repaid),
                spoken: _money(_repaid.value),
                active: _field == _Field.repaid,
                replaces: _fresh,
                onTap: () => _focus(_Field.repaid),
              ),
              if (_rest)
                _SumRow(
                  key: const Key('repaymentLetGo'),
                  label: _t.loanLetGo,
                  sign: '−',
                  figure: _money(draft.letGo),
                  spoken: _money(draft.letGo),
                ),
              Container(
                height: 2,
                margin: const EdgeInsets.symmetric(vertical: 6),
                color: scheme.onSurface,
              ),
              _SumRow(
                key: const Key('repaymentLeft'),
                label: _t.loanStillOwed,
                figure: draft.over > 0
                    ? '—'
                    : _figure(
                        _left ?? AmountEntry.of(draft.left, _currency),
                        typing: _field == _Field.left && _left != null,
                      ),
                spoken: _money(_left?.value ?? draft.left),
                active: _field == _Field.left,
                replaces: _fresh,
                onTap: _rest ? null : () => _focus(_Field.left),
              ),
            ],
          ),
        ),
        if (draft.over > 0) ...[
          LoanCaution(
            _lent
                ? _t.loanTooMuchThey(_money(draft.over), _first)
                : _t.loanTooMuchYou(_money(draft.over), _first),
          ),
          const SizedBox(height: 8),
          LineOutlineButton(
            key: const Key('repaymentUseAll'),
            label: _t.loanUse(owed),
            onPressed: _useAll,
          ),
          const SizedBox(height: 12),
        ] else if (_leftTooMuch) ...[
          LoanCaution(_t.loanOnlyOwed(owed)),
          const SizedBox(height: 8),
          LineOutlineButton(
            key: const Key('repaymentClearLeft'),
            label: _t.commonClear,
            onPressed: () => _focus(_Field.left),
          ),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (budgets != null)
              AddChip(
                key: const Key('repaymentBudget'),
                label: LoanCopy.budgetChip(
                  budgets.byId(_budgetId)?.name,
                  leaves: !_lent,
                ),
                trailingIcon: Icons.keyboard_arrow_down_rounded,
                onTap: () => _pickBudget(budgets),
              ),
            if (canLetGo)
              AddChip(
                key: const Key('repaymentRest'),
                label: _t.loanLetRestGo,
                selected: _rest,
                onTap: _toggleRest,
              ),
          ],
        ),
        if (why != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FadeOnChange(
              changeKey: why,
              child: Text(
                why,
                key: const Key('repaymentWhy'),
                style: LineType.meta.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: LoanCaution(error, key: const Key('repaymentError')),
          ),
        if (widget.editing case final entry?)
          LineTextLink(
            key: const Key('repaymentRemove'),
            label: _t.loanRemoveRepayment,
            onTap: _saving ? null : () => _remove(entry),
          ),
        const SizedBox(height: 10),
      ],
    );
  }

  /// While typing, the digits exactly as typed ("1,250.", "0.5").
  String _figure(AmountEntry entry, {required bool typing}) {
    if (!typing || _fresh) return _money(entry.value);
    final whole = _money(1);
    return whole.replaceFirst('1', entry.display);
  }

  Widget _dock(BuildContext context) {
    final line = context.line;
    final draft = _draft;
    final budgets = widget.budgets;
    final label = _isEdit
        ? _t.loanSaveChanges
        : draft.letGo > 0
        ? _t.loanRecordAndLetGo(_money(draft.amount), _money(draft.letGo))
        : draft.amount > 0
        ? _t.loanRecordAmount(_money(draft.amount))
        : _t.loanRecordRepayment;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: line.navBg,
        border: Border(top: BorderSide(color: line.hair)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Above the pad: these rows come and go as the amount is typed,
            // and under it they would slide the keys from the next tap.
            if (budgets != null && !_bad)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: LoanChangeRows(
                  budgets: budgets,
                  after: draft.after,
                  always: _budgetId,
                ),
              ),
            AppAmountPad(
              showDecimal: _repaid.allowsDecimal,
              onKey: _onKey,
              onClear: () =>
                  setState(() => _type(AmountEntry.empty(_currency))),
            ),
            const SizedBox(height: 6),
            PrimaryButton(
              key: const Key('repaymentSave'),
              label: label,
              isLoading: _saving,
              onPressed: _canSave ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// A sum figure at [size], tabular.
TextStyle loanFigure(BuildContext context, double size) =>
    AppTypography.figureAt(
      context.appTypography.moneyTitle,
      size: size,
      weight: FontWeight.w800,
    );

/// One line of the sum. With [onTap] its figure can be typed: it sits on a
/// soft fill, and on the focus colour while the keys go to it ([active]).
class _SumRow extends StatelessWidget {
  final String label;
  final String sign;
  final String figure;
  final String spoken;
  final bool active;

  /// The next key replaces the figure, which shows as selected.
  final bool replaces;
  final VoidCallback? onTap;

  const _SumRow({
    super.key,
    required this.label,
    this.sign = '',
    required this.figure,
    required this.spoken,
    this.active = false,
    this.replaces = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = context.line;
    final box = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: onTap == null
          ? null
          : BoxDecoration(
              color: active && replaces
                  ? line.focus.withValues(alpha: 0.22)
                  : line.raised,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
            ),
      foregroundDecoration: onTap == null
          ? null
          : BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: active ? scheme.onSurface : line.track,
                  width: active ? 2 : 1,
                ),
              ),
            ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$sign$figure',
          maxLines: 1,
          style: loanFigure(context, 26).copyWith(color: scheme.onSurface),
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      selected: onTap == null ? null : active,
      label: label,
      value: CurrencyFormatter.forSpeech(spoken),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: line.raised,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  label,
                  style: LineType.rowTitle.copyWith(color: scheme.onSurface),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  heightFactor: 1,
                  child: box,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
