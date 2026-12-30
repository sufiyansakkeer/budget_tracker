import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../l10n/l10n.dart';
import '../../../pay_later/presentation/widgets/tab_form_parts.dart';
import '../../domain/services/loan_budgets.dart';
import '../loan_copy.dart';

/// Which budget the money left or reached; [LoanBudgetChoice.id] is null
/// for "No budget".
typedef LoanBudgetChoice = ({String? id});

/// The budgets a movement can name, with what each has a day, and "No
/// budget".
class LoanBudgetSheet extends StatelessWidget {
  final LoanBudgets budgets;
  final String currency;
  final DateTime date;
  final String? selected;

  /// Money leaves the budget, rather than reaching it.
  final bool leaves;

  const LoanBudgetSheet({
    super.key,
    required this.budgets,
    required this.currency,
    required this.date,
    required this.selected,
    required this.leaves,
  });

  static Future<LoanBudgetChoice?> show(
    BuildContext context, {
    required LoanBudgets budgets,
    required String currency,
    required DateTime date,
    required String? selected,
    required bool leaves,
  }) => AppBottomSheet.show<LoanBudgetChoice>(
    context: context,
    builder: (_) => LoanBudgetSheet(
      budgets: budgets,
      currency: currency,
      date: date,
      selected: selected,
      leaves: leaves,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final choices = budgets.choices(
      currency: currency,
      date: date,
      keep: selected,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(
          title: leaves ? t.loanWhichBudgetLeave : t.loanWhichBudgetInto,
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            children: [
              for (final (i, b) in choices.indexed)
                SettleRhythmRow(
                  key: Key('loanBudget_${b.id}'),
                  first: i == 0,
                  title: b.name,
                  sub: switch (budgets.figures(b.id)) {
                    final f? => t.loanADayFor(
                      f.remainingDays,
                      LoanCopy.daily(f.dailySafeToSpend, b.currency),
                    ),
                    null => t.loanBudgetEnded,
                  },
                  selected: b.id == selected,
                  onTap: () => Navigator.of(context).pop((id: b.id)),
                ),
              SettleRhythmRow(
                key: const Key('loanBudget_none'),
                first: choices.isEmpty,
                title: t.loanNoBudget,
                sub: t.loanMoneyElsewhere,
                selected: selected == null,
                onTap: () => Navigator.of(context).pop((id: null)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
