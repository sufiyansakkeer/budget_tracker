import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/l10n.dart';
import '../../../expenses/presentation/quick_add/add_parts.dart';
import '../../../pay_later/presentation/widgets/tab_form_parts.dart';
import '../../domain/services/loan_budget_effect.dart';
import '../../domain/services/loan_budgets.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/repayment_draft.dart';
import '../../domain/usecases/loan_repayment_usecase.dart';
import '../loan_access.dart';
import '../loan_actions.dart';
import '../loan_copy.dart';
import 'loan_budget_sheet.dart';
import 'loan_change_rows.dart';

/// "Mark as settled": was the rest repaid, or let go? A repayment is
/// recorded as one; letting go moves no money.
class SettleLoanSheet extends StatefulWidget {
  final LoanLedger ledger;
  final LoanBudgets? budgets;
  final ScaffoldMessengerState messenger;

  const SettleLoanSheet({
    super.key,
    required this.ledger,
    required this.budgets,
    required this.messenger,
  });

  /// True once the loan is settled.
  static Future<bool> show(BuildContext context, LoanLedger ledger) async {
    final budgets = await LoanAccess.budgets();
    if (!context.mounted) return false;
    final messenger = ScaffoldMessenger.of(context);
    final key = GlobalKey<_SettleLoanSheetState>();
    final saved = await AppBottomSheet.show<bool>(
      context: context,
      // Stays while it saves, so what it wrote is always announced.
      confirmClose: () async => !(key.currentState?._saving ?? false),
      builder: (_) => SettleLoanSheet(
        key: key,
        ledger: ledger,
        budgets: budgets,
        messenger: messenger,
      ),
    );
    return saved ?? false;
  }

  @override
  State<SettleLoanSheet> createState() => _SettleLoanSheetState();
}

class _SettleLoanSheetState extends State<SettleLoanSheet> {
  final String _entryId = const Uuid().v4();
  bool _letGo = false;
  late DateTime _date = _ledger.today;
  late String? _wanted = RepaymentDraft.wantedBudget(_ledger);
  late String? _budgetId = _budgetFor();
  bool _saving = false;
  String? _error;

  LoanLedger get _ledger => widget.ledger;
  bool get _lent => _ledger.loan.isLent;
  AppLocalizations get _t => context.l10n;

  String? _budgetFor() {
    final budgets = widget.budgets;
    return budgets == null
        ? null
        : RepaymentDraft.budgetFor(_ledger, budgets, date: _date);
  }

  LoanLedger get _after => RepaymentDraft(
    ledger: _ledger,
    amount: _letGo ? 0 : _ledger.outstanding,
    letRestGo: _letGo,
    date: _date,
    budgetId: _budgetId,
  ).after;

  void _choose(bool letGo) {
    if (letGo == _letGo || _saving) return;
    AppHaptics.selection();
    setState(() {
      _letGo = letGo;
      _error = null;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _ledger.principal.date.dateOnly,
      lastDate: _ledger.today,
      helpText: _t.loanPaidOnHelp,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked.dateOnly;
      if (widget.budgets case final budgets?) {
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
      currency: _ledger.loan.currency,
      date: _date,
      selected: _budgetId,
      leaves: !_lent,
    );
    if (choice == null || !mounted) return;
    setState(() => _wanted = _budgetId = choice.id);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repayments = getIt<LoanRepaymentUseCase>();
    final letGo = _letGo;
    final amount = LoanCopy.money(_ledger.outstanding, _ledger.loan.currency);
    final result = letGo
        ? await repayments.letGo(entryId: _entryId, loanId: _ledger.loan.id)
        : await repayments.record(
            entryId: _entryId,
            loanId: _ledger.loan.id,
            amount: _ledger.outstanding,
            date: _date,
            budgetId: _budgetId,
          );
    if (!mounted) return;
    final error = LoanActions.closeSheet(
      context,
      result,
      messenger: widget.messenger,
      budgets: widget.budgets,
      message: (_) => letGo
          ? _t.loanSettledLetGo(amount)
          : _lent
          ? _t.loanRepaidFullThey(LoanCopy.first(_ledger.loan.person.name))
          : _t.loanRepaidFullYou,
      undo: () => repayments.remove([_entryId]),
    );
    if (error == null) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    final name = LoanCopy.first(_ledger.loan.person.name);
    final amount = LoanCopy.money(_ledger.outstanding, _ledger.loan.currency);
    final budgets = widget.budgets;
    final holder = _lent
        ? null
        : budgets?.byId(_ledger.loan.setAsideBudgetId)?.name;
    return _SheetFrame(
      title: t.loanSettleTitle,
      foot: PrimaryButton(
        key: const Key('settleSave'),
        label: _letGo ? t.loanLetAmountGo(amount) : t.loanRecordAmount(amount),
        isLoading: _saving,
        onPressed: _save,
      ),
      children: [
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: t.loanWhatHappened,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SettleRhythmRow(
                key: const Key('settleRepaid'),
                first: true,
                title: _lent ? t.loanTheyRepaidRest(name) : t.loanIRepaidRest,
                sub: t.loanRecordedAsRepayment,
                selected: !_letGo,
                onTap: () => _choose(false),
              ),
              SettleRhythmRow(
                key: const Key('settleLetGo'),
                title: _lent ? t.loanILetGo : t.loanTheyLetGo(name),
                sub: t.loanSettledNoMoney,
                selected: _letGo,
                onTap: () => _choose(true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (!_letGo)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (budgets != null)
                AddChip(
                  key: const Key('settleBudget'),
                  label: LoanCopy.budgetChip(
                    budgets.byId(_budgetId)?.name,
                    leaves: !_lent,
                  ),
                  trailingIcon: Icons.keyboard_arrow_down_rounded,
                  onTap: () => _pickBudget(budgets),
                ),
              AddChip(
                key: const Key('settleDate'),
                icon: Icons.calendar_today_outlined,
                label: LoanCopy.dayOrToday(_date, _ledger.today),
                onTap: _pickDate,
              ),
            ],
          )
        else
          Text(
            holder == null
                ? t.loanWhyNoMoney
                : t.loanWhyNoMoneyHeld(holder, amount),
            style: LineType.meta.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        if (LoanCopy.movedBudget(budgets, wanted: _wanted, used: _budgetId)
            case final moved? when !_letGo)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              moved,
              style: LineType.meta.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (budgets != null)
          LoanChangeRows(
            budgets: budgets,
            after: _after,
            always: _letGo ? null : _budgetId,
          ),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LoanCaution(error),
          ),
      ],
    );
  }
}

/// Asks before a loan stops counting, showing what comes back to each
/// budget and what it does to today's amount.
abstract final class CancelLoanSheet {
  static Future<bool> show(BuildContext context, LoanLedger ledger) => _confirm(
    context,
    ledger,
    after: ledger.copyWith(
      loan: ledger.loan.copyWith(cancelledAt: ledger.today),
    ),
    title: L10n.current.loanCancelTitle,
    body: L10n.current.loanCancelBody,
    keep: L10n.current.loanKeepIt,
    go: L10n.current.loanCancel,
    showsBudgets: true,
  );
}

/// Asks before money that was let go counts as owed again.
abstract final class CountAgainSheet {
  static Future<bool> show(BuildContext context, LoanLedger ledger) {
    final t = L10n.current;
    final name = LoanCopy.first(ledger.loan.person.name);
    final amount = LoanCopy.money(ledger.writtenOff, ledger.loan.currency);
    return _confirm(
      context,
      ledger,
      after: ledger.copyWith(
        entries: [
          for (final e in ledger.entries)
            if (e.id == ledger.principal.id ||
                LoanBudgetEffect.cashUnits(
                      ledger.loan,
                      e,
                      MoneyMath.forCurrency(ledger.loan.currency),
                    ) !=
                    0)
              e,
        ],
      ),
      title: t.loanCountAgainTitle,
      body: ledger.loan.isLent
          ? t.loanOwesAgain(name, amount)
          : t.loanYouOweAgain(name, amount),
      keep: t.loanLeaveIt,
      go: t.loanCountAgain,
    );
  }
}

Future<bool> _confirm(
  BuildContext context,
  LoanLedger ledger, {
  required LoanLedger after,
  required String title,
  required String body,
  required String keep,
  required String go,
  bool showsBudgets = false,
}) async {
  final budgets = await LoanAccess.budgets();
  if (!context.mounted) return false;
  final sure = await AppBottomSheet.show<bool>(
    context: context,
    builder: (context) => _SheetFrame(
      title: title,
      foot: _TwoButtons(
        keep: LineOutlineButton(
          key: const Key('loanSheetKeep'),
          label: keep,
          labelAlign: TextAlign.center,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        go: PrimaryButton(
          buttonKey: const Key('loanSheetGo'),
          label: go,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ),
      children: [
        Text(
          body,
          style: LineType.bodyLarge.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (budgets != null) ...[
          if (showsBudgets) _BudgetsBack(ledger: ledger, budgets: budgets),
          LoanChangeRows(budgets: budgets, after: after, canStillSave: false),
        ],
      ],
    ),
  );
  return sure ?? false;
}

/// What each budget gets back, or gives back, when a loan stops counting.
class _BudgetsBack extends StatelessWidget {
  final LoanLedger ledger;
  final LoanBudgets budgets;

  const _BudgetsBack({required this.ledger, required this.budgets});

  @override
  Widget build(BuildContext context) {
    final money = MoneyMath.forCurrency(ledger.loan.currency);
    final units = <String, int>{};
    for (final e in ledger.entries) {
      final id = e.budgetId;
      if (id == null) continue;
      units[id] =
          (units[id] ?? 0) - LoanBudgetEffect.cashUnits(ledger.loan, e, money);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: id, value: u) in units.entries)
          if (budgets.byId(id) case final budget? when u != 0)
            _row(context, budget, money.toAmount(u)),
      ],
    );
  }

  Widget _row(BuildContext context, BudgetEntity budget, double back) {
    final scheme = Theme.of(context).colorScheme;
    final amount =
        '${back > 0 ? '+' : '−'}'
        '${LoanCopy.money(back.abs(), budget.currency)}';
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.line.hair)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    budget.name,
                    style: LineType.rowTitle.copyWith(color: scheme.onSurface),
                  ),
                  if (budgets.hasEnded(budget))
                    Text(
                      context.l10n.loanEndedRecord,
                      style: LineType.meta.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              amount,
              semanticsLabel: CurrencyFormatter.forSpeech(amount),
              style: AppTypography.figureAt(
                context.appTypography.moneyBody,
                weight: FontWeight.w700,
              ).copyWith(color: scheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

/// Side by side while both labels fit; one above the other at large text.
class _TwoButtons extends StatelessWidget {
  final Widget keep;
  final Widget go;

  const _TwoButtons({required this.keep, required this.go});

  @override
  Widget build(BuildContext context) => AppSizes.isLargeText(context)
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [go, const SizedBox(height: 8), keep],
        )
      : Row(
          children: [
            Expanded(child: keep),
            const SizedBox(width: 12),
            Expanded(child: go),
          ],
        );
}

/// A sheet with its title, a body that scrolls and a pinned foot.
class _SheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget foot;

  const _SheetFrame({
    required this.title,
    required this.children,
    required this.foot,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSheetHeader(title: title),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.smd,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: foot,
      ),
    ],
  );
}
