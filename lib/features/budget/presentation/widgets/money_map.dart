import 'package:flutter/material.dart';

import '../../../dashboard/presentation/line/home_copy.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'budget_track.dart';
import '../../../../l10n/l10n.dart';

/// Where a budget's whole amount is (spec §3.5 items 3–5): the budget
/// track in the platform grammar, its bracket ("₹24,000 left in this
/// budget") and a key row for each part: spent, bills due, kept aside, the
/// savings goal and what is free to spend.
///
/// Bills that couldn't be read read "Unavailable" and draw nothing, never
/// "₹0" (gap G4); set-asides the budget doesn't have read "Not set"; free
/// money that bills and set-asides overrun reads "… short", in `over`, and
/// draws nothing.
///
/// All figures are the engine's ([SafeToSpendEntity]); nothing is computed
/// here but the track's proportions.
class MoneyMap extends StatelessWidget {
  final SafeToSpendEntity safeToSpend;

  /// "Where the ₹30,000 is" above the track; off where the budget's total
  /// is already stated just above (Plan → Budget).
  final bool heading;

  /// Each key row opens what it stands for, when given.
  final VoidCallback? onOpenSpent;
  final VoidCallback? onOpenBills;
  final VoidCallback? onOpenLoans;
  final VoidCallback? onChangeTarget;
  final VoidCallback? onShowWorking;

  /// Between the track and its key: what an expense just added changed
  /// (Plan → Budget, spec §5 demo 4).
  final Widget? note;

  /// Adds "Free to spend a day" under Free to spend: on a budget that isn't
  /// the active one, whose daily amount Home doesn't show.
  final bool showDaily;

  const MoneyMap({
    super.key,
    required this.safeToSpend,
    this.heading = true,
    this.onOpenSpent,
    this.onOpenBills,
    this.onOpenLoans,
    this.onChangeTarget,
    this.onShowWorking,
    this.note,
    this.showDaily = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = safeToSpend;
    final c = e.currency;
    String amt(double v) => LineCopy.amount(v, c);
    final kept = e.reservedAmount ?? 0;
    final savings = e.remainingSavingsTarget ?? 0;
    final title = context.l10n.budgetMoneyMapTitle(
      AppMoney.format(e.budgetAmount, currency: c),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading) ...[
          Semantics(
            header: true,
            child: Text(
              title,
              semanticsLabel: CurrencyFormatter.speechLabel(title),
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        BudgetTrack(
          budget: e.budgetAmount,
          spent: e.periodSpent,
          lent: e.loanEffect < 0 ? -e.loanEffect : 0,
          bills: e.upcomingCommitments,
          payBack: e.loansSetAside,
          kept: kept,
          savings: savings,
          free: e.freeToSpend,
          shortfall: e.shortfall,
          billsAvailable: e.commitmentsAvailable,
          currency: c,
          left: e.availableBalance < 0 ? -e.balanceAmount : e.availableBalance,
          words: e.balanceReading == BalanceReading.short
              ? PlanCopy.shortOf
              : null,
        ),
        const SizedBox(height: 12),
        ?note,
        BudgetKey(
          entries: [
            BudgetKeyEntry(
              shape: MoneyShapeKind.spent,
              label: PlanCopy.spent,
              value: amt(e.periodSpent),
              onTap: onOpenSpent,
            ),
            if (e.loanEffect != 0)
              BudgetKeyEntry(
                shape: MoneyShapeKind.lent,
                id: 'loans',
                label: HomeCopy.lentAndBorrowed,
                value: HomeCopy.signed(e.loanEffect, c),
                onTap: onOpenLoans,
              ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.bill,
              label: PlanCopy.billsDue,
              value: !e.commitmentsAvailable
                  ? PlanCopy.unavailable
                  : e.billsSetAside > 0
                  ? amt(e.billsSetAside)
                  : PlanCopy.none,
              onTap: onOpenBills,
            ),
            if (e.loansSetAside > 0)
              BudgetKeyEntry(
                shape: MoneyShapeKind.payBack,
                id: 'payBack',
                label: HomeCopy.toPayBack,
                value: amt(e.loansSetAside),
                onTap: onOpenLoans,
              ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.kept,
              label: PlanCopy.keptAside,
              value: kept > 0 ? amt(kept) : PlanCopy.notSet,
              onTap: onChangeTarget,
            ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.save,
              label: PlanCopy.savingsGoal,
              value: savings > 0 ? amt(savings) : PlanCopy.notSet,
              onTap: onChangeTarget,
            ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.day,
              id: PlanCopy.freeToSpend,
              label: e.commitmentsAvailable
                  ? PlanCopy.freeToSpend
                  : PlanCopy.freeToSpendNoBills,
              value: e.shortfall > 0
                  ? PlanCopy.short(e.shortfall, c)
                  : LineCopy.safeShort(e.freeToSpend, c),
              warn: e.shortfall > 0,
              onTap: onShowWorking,
            ),
            if (showDaily)
              BudgetKeyEntry(
                shape: MoneyShapeKind.day,
                id: 'perDay',
                label: PlanCopy.freeToSpendADay,
                value: LineCopy.safeShort(e.dailySafeToSpend, c),
                sub: PlanCopy.daysLeft(e),
                onTap: onShowWorking,
              ),
          ],
        ),
      ],
    );
  }
}
