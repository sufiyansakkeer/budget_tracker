import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/currency/money_math.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/navigation/push_unique.dart';
import '../start_next_period.dart';
import 'budget_visuals.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';

/// Words for where a budget is in its period, shared by the list and the
/// details screen. Day counts are calendar days, today included.
abstract final class BudgetPeriodCopy {
  static AppLocalizations get _t => L10n.current;

  /// "23 days left", "Last day", "Starts 1 Nov", "Ended 31 Oct", "Archived".
  static String when(BudgetEntity budget, DateTime now) {
    switch (budget.phaseOn(now)) {
      case BudgetPhase.running:
        final left = budget.daysRemaining(now);
        if (left <= 1) return _t.budgetLastDay;
        return _t.budgetDaysLeft(left);
      case BudgetPhase.upcoming:
        return _t.budgetStartsDay(AppDates.day(budget.startDate, now: now));
      case BudgetPhase.ended:
        return _t.budgetEndedDay(AppDates.day(budget.endDate, now: now));
      case BudgetPhase.archived:
        return _t.budgetArchivedLabel;
    }
  }

  /// "1 – 31 Oct" (or across months, "15 Oct – 14 Nov"), with the year
  /// when the period isn't in the current year ("1 – 31 Oct 2025").
  static String range(BudgetEntity budget, {DateTime? now}) =>
      AppDates.span(budget.startDate, budget.endDate, now: now);

  /// Where an ended budget's next period already is: "December is already
  /// running, 1 – 30 Dec."; one still to come or over: "December carries on
  /// from it, 1 – 31 Jan."
  static String carriedOn(BudgetEntity next, DateTime now) =>
      next.phaseOn(now) == BudgetPhase.running
      ? _t.budgetAlreadyRunning(next.name, range(next, now: now))
      : _t.budgetCarriesOn(next.name, range(next, now: now));

  /// "Open December".
  static String open(BudgetEntity budget) => _t.budgetOpenNamed(budget.name);

  /// "₹25,103 left of ₹60,000" / "₹1,200 over ₹60,000".
  static String leftLine(BudgetEntity budget) {
    final total = AppMoney.format(
      budget.monthlyAmount,
      currency: budget.currency,
    );
    final remaining = budget.remainingAmount;
    return remaining < 0
        ? _t.budgetOverOf(
            AppMoney.format(-remaining, currency: budget.currency),
            total,
          )
        : _t.budgetLeftOf(
            AppMoney.format(remaining, currency: budget.currency),
            total,
          );
  }
}

/// A budget whose period is over, with "Start new budget period". For the active
/// budget it is a caution: Home has no daily figure until a budget runs.
class EndedBudgetNotice extends StatelessWidget {
  final BudgetEntity budget;
  final bool isActive;

  /// The budget that already carries on from this one
  /// ([StartNextPeriod.carriedOnBy]): the notice then points to it instead
  /// of offering a second start.
  final BudgetEntity? carriedOnBy;

  /// "Today", for whether [carriedOnBy] runs.
  final DateTime? now;

  const EndedBudgetNotice({
    super.key,
    required this.budget,
    required this.isActive,
    this.carriedOnBy,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final carryOn = l10n.budgetCarryOnHint;
    final title = l10n.budgetEndedOn(budget.name, AppDates.day(budget.endDate));
    final next = carriedOnBy;
    if (next != null) {
      return AppNotice(
        tone: isActive ? AppTone.caution : AppTone.neutral,
        icon: Icons.event_busy_rounded,
        title: title,
        message: BudgetPeriodCopy.carriedOn(next, now ?? DateTime.now()),
        action: TextButton(
          onPressed: () => context.pushUnique('/app/budgets/${next.id}'),
          child: Text(BudgetPeriodCopy.open(next)),
        ),
      );
    }
    return AppNotice(
      tone: isActive ? AppTone.caution : AppTone.neutral,
      icon: Icons.event_busy_rounded,
      title: title,
      message: isActive ? '${l10n.budgetNoSafeUntilRuns} $carryOn' : carryOn,
      action: TextButton(
        onPressed: () => StartNextPeriod.open(context, budget.id),
        child: Text(l10n.planStartNewPeriod),
      ),
    );
  }
}

/// One budget on All budgets: its name (with
/// "Active" on the active one), its dates and where it is in them, a 180 dp
/// bar at its own scale, and what is left, to spend or over. The whole row
/// opens the budget.
class BudgetRow extends StatelessWidget {
  final BudgetEntity budget;
  final DateTime now;
  final VoidCallback onTap;

  /// The active budget: "✓ Active" after its name.
  final bool isActive;

  /// What money lent and borrowed did to what is left, signed. It is never
  /// spending, so the bar and "over" leave it out.
  final double loanEffect;

  const BudgetRow({
    super.key,
    required this.budget,
    required this.now,
    required this.onTap,
    this.isActive = false,
    this.loanEffect = 0,
  });

  /// What was spent from [budget], loans left out.
  static double spentOf(BudgetEntity budget, double loanEffect) {
    final money = MoneyMath.forCurrency(budget.currency);
    return money.toAmount(
      money.toUnits(budget.monthlyAmount) -
          money.toUnits(budget.remainingAmount) +
          money.toUnits(loanEffect),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final type = context.appTypography;
    final phase = budget.phaseOn(now);
    final upcoming = phase == BudgetPhase.upcoming;
    final overspend = spentOf(budget, loanEffect) - budget.monthlyAmount;
    // Over only when nothing covers the overspend, as on the budget's page.
    final below = !upcoming && budget.remainingAmount < 0;
    final over = below && overspend > 0;
    final short = below && !over;
    final when = BudgetPeriodCopy.when(budget, now);
    final meta = context.l10n.budgetRowMeta(
      BudgetPeriodCopy.range(budget, now: now),
      '${when[0].toLowerCase()}${when.substring(1)}',
    );
    final amount = upcoming
        ? budget.monthlyAmount
        : over
        ? overspend
        : budget.remainingAmount.abs();
    final l10n = context.l10n;
    final word = upcoming
        ? l10n.budgetRowToSpend
        : over
        ? l10n.budgetRowOver
        : short
        ? l10n.budgetRowShort
        : l10n.budgetRowLeft;
    final figure = AppMoney.format(amount, currency: budget.currency);
    final spokenFigure = upcoming
        ? l10n.budgetRowToSpendSpoken(figure)
        : over
        ? l10n.budgetRowOverSpoken(figure)
        : short
        ? l10n.budgetRowShortSpoken(figure)
        : l10n.budgetRowLeftSpoken(figure);
    final stacked = AppSizes.isLargeText(context);
    final status = !isActive
        ? null
        : switch (phase) {
            BudgetPhase.running => l10n.budgetActive,
            BudgetPhase.upcoming => l10n.budgetActiveNotStarted,
            BudgetPhase.ended => l10n.budgetActiveEnded,
            _ => l10n.budgetActiveArchived,
          };

    return Semantics(
      key: ValueKey('budget_${budget.id}'),
      container: true,
      button: true,
      onTap: onTap,
      label: CurrencyFormatter.forSpeech(
        [
          budget.name,
          ?status,
          meta,
          spokenFigure,
        ].join(l10n.commonListSeparator),
      ),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: line.raised,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Flex(
            // At large text the amount goes under the words, so the name
            // and the bar keep the row's width.
            direction: stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _expandedUnless(
                stacked,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // An archived budget steps back in the muted text
                        // colour, which keeps its contrast (fading did not).
                        Text(
                          budget.name,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: phase == BudgetPhase.archived ? muted : ink,
                          ),
                        ),
                        if (status != null)
                          Row(
                            key: const ValueKey('activeBudgetChip'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_rounded, size: 16, color: ink),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    color: ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    Text(
                      meta,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _MoneyBar(
                      budget: budget,
                      upcoming: upcoming,
                      spent: spentOf(budget, loanEffect),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12, height: 8),
              Column(
                crossAxisAlignment: stacked
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.end,
                children: [
                  Text(
                    figure,
                    style: AppTypography.figureAt(
                      type.moneyBody,
                      size: 15,
                      weight: FontWeight.w800,
                    ).copyWith(color: over || short ? line.over : ink),
                  ),
                  Text(
                    word,
                    style: TextStyle(fontSize: 13, height: 1.35, color: muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _expandedUnless(bool stacked, Widget child) =>
    stacked ? child : Expanded(child: child);

/// A budget's 180 × 10 dp bar at its own scale: `spent`, then `brand` for
/// what is left, then a 4 dp `fg` stop; over, the spent piece runs to an
/// `over` end piece. A budget still to come is one `track` piece at 55 %.
class _MoneyBar extends StatelessWidget {
  final BudgetEntity budget;
  final bool upcoming;
  final double spent;

  const _MoneyBar({
    required this.budget,
    required this.upcoming,
    required this.spent,
  });

  static const double _width = 180;
  static const double _height = 10;
  static const double _overPiece = 20;

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final ink = Theme.of(context).colorScheme.onSurface;
    final total = budget.monthlyAmount;
    final over = spent > total && budget.remainingAmount < 0;
    Widget piece(double w, Color c, {double opacity = 1}) => Container(
      width: w,
      height: _height,
      margin: const EdgeInsetsDirectional.only(end: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: c.a * opacity),
        borderRadius: BorderRadius.circular(3),
      ),
    );
    // 180 dp, or less when large text leaves the row less room.
    return LayoutBuilder(
      builder: (context, constraints) {
        // Each piece is followed by a 2 dp gap, and the stop is 4 dp.
        final width = constraints.maxWidth.isFinite
            ? math.min(_width, math.max(0.0, constraints.maxWidth - 8))
            : _width;
        return _bar(width, piece, line, ink, total, spent, over);
      },
    );
  }

  Widget _bar(
    double width,
    Widget Function(double, Color, {double opacity}) piece,
    LineTokens line,
    Color ink,
    double total,
    double spent,
    bool over,
  ) {
    final overPiece = math.min(_overPiece, width / 4);
    final List<Widget> pieces;
    if (upcoming || total <= 0) {
      pieces = [piece(width, line.track, opacity: 0.55)];
    } else if (over) {
      pieces = [
        piece(math.max(0.0, width - overPiece - 2), line.spent),
        piece(overPiece, line.over),
      ];
    } else {
      final s = (spent / total).clamp(0.0, 1.0) * width;
      pieces = [
        if (s >= 2) piece(s - 2, line.spent),
        if (width - s >= 2) piece(width - s - 2, line.brand),
      ];
    }
    return ExcludeSemantics(
      child: SizedBox(
        height: 16,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...pieces,
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
