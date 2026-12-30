import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../dashboard/presentation/widgets/free_to_spend_summary.dart';
import '../../../dashboard/presentation/widgets/safe_to_spend_copy.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../../reports/presentation/widgets/report_headline.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'budget_track.dart';
import 'money_map.dart';
import '../../../../l10n/l10n.dart';

/// Another budget for the "Other budgets" list: its figures when they could
/// be worked out.
typedef OtherBudget = (BudgetEntity budget, SafeToSpendEntity? figures);

/// Plan → Budget (spec §3.5): the budget's total, the whole budget in the
/// platform grammar with its bracket and key, how today's amount is worked
/// out, one cell per day of the period, the forecast, the actions ("Edit
/// budget", "Start new budget period") and the other budgets, each worked
/// out on its own.
///
/// Presents the engine's [SafeToSpendEntity]; computes nothing but
/// proportions.
class BudgetPeriodView extends StatelessWidget {
  final BudgetEntity budget;
  final SafeToSpendEntity e;
  final int expenseCount;
  final List<OtherBudget> others;

  /// The title row (name and status, switch, menu) on the tab; null under
  /// an app bar.
  final Widget? title;
  final VoidCallback onShowWorking;
  final VoidCallback onChangeTarget;
  final VoidCallback onOpenBills;
  final VoidCallback? onOpenLoans;
  final VoidCallback onOpenSpent;
  final VoidCallback onAllBudgets;
  final ValueChanged<BudgetEntity> onOpenOther;

  /// "Edit budget"; hidden when null.
  final VoidCallback? onEdit;

  /// "Start new budget period": in the period's last 7 days an outline
  /// button under the track. Hidden when null.
  final VoidCallback? onStartNewPeriod;

  /// Before the last 7 days, the action itself under the track (the
  /// spec): the link "Paid early? Start new budget period", which opens the
  /// sheet on Today, as "paid early" asks. Falls back to
  /// [onStartNewPeriod] when null.
  final VoidCallback? onPaidEarly;

  /// Notes and notices that stay with the budget, after the actions.
  final List<Widget> footer;

  const BudgetPeriodView({
    super.key,
    required this.budget,
    required this.e,
    required this.expenseCount,
    required this.others,
    this.title,
    required this.onShowWorking,
    required this.onChangeTarget,
    required this.onOpenBills,
    this.onOpenLoans,
    required this.onOpenSpent,
    required this.onAllBudgets,
    required this.onOpenOther,
    this.onEdit,
    this.onStartNewPeriod,
    this.onPaidEarly,
    this.footer = const [],
    this.note,
    this.showDaily = false,
  });

  /// What an expense just added changed, under the track (spec §5 demo 4).
  final Widget? note;

  /// The daily amount in the key (a budget that isn't the active one).
  final bool showDaily;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final type = context.appTypography;
    final sub = TextStyle(fontSize: 14, height: 1.45, color: muted);
    final dark = theme.brightness == Brightness.dark;
    final total = LineCopy.amount(e.budgetAmount, e.currency);
    final around = PlanCopy.around(PlanCopy.budgetAmount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?title,
        Text(PlanCopy.activeRange(e), style: sub),
        const SizedBox(height: 14),
        // A new total (Change target, an edit) cross-fades in place, as the
        // key's figures beside it do.
        FadeSwap(
          key: const Key('budgetTotalSwap'),
          swapKey: total,
          child: Text.rich(
            TextSpan(
              children: [
                if (around.before.isNotEmpty) TextSpan(text: around.before),
                TextSpan(
                  text: total,
                  style: type.sheetFigure.copyWith(
                    color: ink,
                    letterSpacing: -0.96,
                  ),
                ),
                TextSpan(text: around.after),
              ],
            ),
            style: TextStyle(fontSize: 15, color: muted),
            semanticsLabel: CurrencyFormatter.forSpeech(
              PlanCopy.budgetAmount(total),
            ),
          ),
        ),
        const SizedBox(height: 6),
        MoneyMap(
          safeToSpend: e,
          heading: false,
          onOpenSpent: onOpenSpent,
          onOpenBills: onOpenBills,
          onOpenLoans: onOpenLoans,
          onChangeTarget: onChangeTarget,
          onShowWorking: onShowWorking,
          note: onStartNewPeriod == null
              ? note
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [?note, _startNew(context)],
                ),
          showDaily: showDaily,
        ),
        _Section(
          title: PlanCopy.howWorkedOut,
          child: Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: theme.cardTheme.color ?? theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(LineShapes.card),
              border: dark ? Border.all(color: line.hair) : null,
            ),
            child: SafeToSpendWorkingList(entity: e, showNote: false),
          ),
        ),
        _Section(
          title: PlanCopy.daysLeft(e),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              // The strip says what it shows on itself: today's mark and
              // the period's two ends, labelled (no caption).
              BudgetDayCells(
                totalDays: e.totalDays,
                day: e.daysPassed,
                todayLabel: PlanCopy.stripToday(e.daysPassed),
                startLabel: AppDates.dayMonth(e.startDate),
                endLabel: AppDates.dayMonth(e.endDate),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 28),
          child: _Forecast(e: e),
        ),
        if (onEdit != null)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: LineOutlineButton(
                key: const Key('budgetEdit'),
                label: PlanCopy.editBudget,
                icon: Icons.edit_outlined,
                onPressed: onEdit,
              ),
            ),
          ),
        ...footer,
        _Section(
          title: PlanCopy.otherBudgets,
          action: LineTextLink(
            label: PlanCopy.allBudgets,
            onTap: onAllBudgets,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: others.isEmpty
                ? Text(PlanCopy.noOtherBudgets, style: sub)
                : DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: line.hair)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, other) in others.indexed)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: i == 0
                                  ? null
                                  : Border(top: BorderSide(color: line.hair)),
                            ),
                            child: _OtherRow(
                              other: other,
                              onTap: () => onOpenOther(other.$1),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

extension on BudgetPeriodView {
  /// The days that show "Start new budget period" as a button.
  static const int _lastDays = 7;

  Widget _startNew(BuildContext context) {
    if (e.remainingDays <= _lastDays) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: LineOutlineButton(
            key: const Key('budgetStartNewPeriod'),
            label: PlanCopy.startNewPeriod,
            icon: Icons.keyboard_tab_rounded,
            onPressed: onStartNewPeriod,
          ),
        ),
      );
    }
    // The action itself, worded as the sheet it opens, in the page's link
    // style. It opens on Today: "Paid early?" asks to end this period now.
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: LineTextLink(
          key: const Key('budgetPaidEarly'),
          label: PlanCopy.paidEarly,
          onTap: onPaidEarly ?? onStartNewPeriod,
        ),
      ),
    );
  }
}

/// A section: 28 dp above, a 20/700 heading (spec §1.3) and its body.
class _Section extends StatelessWidget {
  final String title;
  final Widget? action;
  final Widget child;

  const _Section({required this.title, this.action, required this.child});

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: ink,
                    ),
                  ),
                ),
              ),
              ?action,
            ],
          ),
          child,
        ],
      ),
    );
  }
}

/// Descriptions are capped at 34 em (spec §1.3).
class _Measure extends StatelessWidget {
  final Widget child;

  const _Measure({required this.child});

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 34 * 15),
      child: child,
    ),
  );
}

/// The forecast, as Reports words it (spec §3.5 item 8): "About ₹3,425
/// free on 30 Dec" and "Forecast, a guide only. …"; the engine's reason
/// while there isn't enough history yet.
class _Forecast extends StatelessWidget {
  final SafeToSpendEntity e;

  const _Forecast({required this.e});

  @override
  Widget build(BuildContext context) {
    final f = e.forecast;
    final margin = f?.projectedMargin;
    final average = f?.averageDaily;
    if (f != null && f.isReliable && margin != null && average != null) {
      return ReportForecast(
        margin: margin,
        average: average,
        endDate: e.endDate,
        currency: e.currency,
      );
    }
    final theme = Theme.of(context);
    return _Measure(
      child: Text(
        f == null
            ? context.l10n.budgetForecastNotRunning
            : SafeToSpendCopy.forecastInsufficient(f),
        style: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Another budget (spec §3.5 item 10): its name, "₹6,000, worked out on its
/// own", and its own amount a day. Budgets are never pooled.
class _OtherRow extends StatelessWidget {
  final OtherBudget other;
  final VoidCallback onTap;

  const _OtherRow({required this.other, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final type = context.appTypography;
    final (budget, f) = other;
    final String subtitle;
    if (f == null) {
      subtitle = AppDates.range(budget.startDate, budget.endDate);
    } else if (!f.isRunning) {
      subtitle = f.daysUntilStart > 0
          ? context.l10n.budgetStartsDay(AppDates.day(budget.startDate))
          : context.l10n.budgetEndedDay(AppDates.day(budget.endDate));
    } else {
      subtitle = PlanCopy.otherAmount(f.budgetAmount, f.currency);
    }
    final daily = f != null && f.isRunning
        ? LineCopy.safeFull(f.dailySafeToSpend, f.currency)
        : null;
    return Semantics(
      button: true,
      label: CurrencyFormatter.forSpeech(
        [
          budget.name,
          subtitle,
          if (daily != null) PlanCopy.amountADay(daily),
        ].join(context.l10n.commonListSeparator),
      ),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: context.line.raised,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Center(
                    child: Container(
                      width: 6,
                      height: 18,
                      decoration: BoxDecoration(
                        border: Border.all(color: muted, width: 2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (daily != null) ...[
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        daily,
                        style: AppTypography.figureAt(
                          type.moneyBody,
                          size: 15,
                          weight: FontWeight.w700,
                        ).copyWith(color: ink),
                      ),
                      Text(
                        PlanCopy.aDay,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
