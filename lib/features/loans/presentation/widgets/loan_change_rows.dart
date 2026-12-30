import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/coming_up.dart' show RollingText;
import '../../domain/services/loan_budgets.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';
import 'loan_mark.dart';
import 'loan_parts.dart';

/// What a change does to today's amount, before it is saved: "Today’s
/// amount ₹868.18 → ₹413.63", one row per running budget it touches, and
/// how short it would leave one.
class LoanChangeRows extends StatelessWidget {
  final LoanBudgets budgets;

  /// The loan as it would be.
  final LoanLedger after;

  /// The budget chosen: shown even when its figure stays the same.
  final String? always;

  /// Says a short budget can still be saved (the forms).
  final bool canStillSave;

  const LoanChangeRows({
    super.key,
    required this.budgets,
    required this.after,
    this.always,
    this.canStillSave = true,
  });

  @override
  Widget build(BuildContext context) {
    final changes = budgets.changes(after, always: always);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final change in changes) ...[
          _row(context, change),
          if (change.shortBy > 0) _short(context, change),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, LoanBudgetChange change) {
    final scheme = Theme.of(context).colorScheme;
    final t = context.l10n;
    final currency = change.budget.currency;
    final label = LoanCopy.todayLabel(change, budgets);
    final before = LoanCopy.daily(change.before.dailySafeToSpend, currency);
    final after = LoanCopy.daily(change.after.dailySafeToSpend, currency);
    final same = before == after;
    final figure = loanAmountStyle(context, size: 15);
    return Semantics(
      key: Key('loanChange_${change.budget.id}'),
      label: CurrencyFormatter.forSpeech(
        same ? t.loanStays(label, after) : t.loanBecomes(label, before, after),
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              label,
              style: LineType.rowTitle.copyWith(color: scheme.onSurface),
            ),
            if (same)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(after, style: figure),
                  const SizedBox(width: 6),
                  Text(
                    t.loanNoChange,
                    style: LineType.meta.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    before,
                    style: figure.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: scheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  RollingText(after, style: figure),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _short(BuildContext context, LoanBudgetChange change) {
    final t = context.l10n;
    final words = t.loanWillBeShort(
      change.budget.name,
      LoanCopy.money(change.shortBy, change.budget.currency),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: LoanCaution(
        canStillSave ? '$words ${t.loanCanStillSave}' : words,
        // Each keystroke changes it: said once it settles, not at once.
        live: false,
      ),
    );
  }
}

/// Words that need attention, with the overdue cross.
class LoanCaution extends StatelessWidget {
  final String text;
  final bool live;

  const LoanCaution(this.text, {super.key, this.live = true});

  @override
  Widget build(BuildContext context) {
    final over = context.line.over;
    return Semantics(
      liveRegion: live,
      label: CurrencyFormatter.forSpeech(text),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: LoanOverdueCross(color: over),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: LineType.meta.copyWith(
                color: over,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
