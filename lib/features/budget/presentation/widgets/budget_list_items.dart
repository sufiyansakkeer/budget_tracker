import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/app_track.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/status_chip.dart';
import '../start_next_period.dart';
import 'budget_visuals.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/constants/app_copy.dart';

/// Words for where a budget is in its period, shared by the list and the
/// details screen. Day counts are calendar days, today included.
abstract final class BudgetPeriodCopy {
  /// "23 days left", "Last day", "Starts 1 Nov", "Ended 31 Oct", "Archived".
  /// [withToday] says that today is one of the days left, for beside
  /// [dayOf], which counts today too ("23 days left, incl. today", with a
  /// no-break space so the qualifier never splits).
  static String when(
    BudgetEntity budget,
    DateTime now, {
    bool withToday = false,
  }) {
    switch (budget.phaseOn(now)) {
      case BudgetPhase.running:
        final left = budget.daysRemaining(now);
        if (left <= 1) return 'Last day';
        return '$left days left${withToday ? ', incl.\u00A0today' : ''}';
      case BudgetPhase.upcoming:
        return 'Starts ${AppDates.day(budget.startDate, now: now)}';
      case BudgetPhase.ended:
        return 'Ended ${AppDates.day(budget.endDate, now: now)}';
      case BudgetPhase.archived:
        return 'Archived';
    }
  }

  /// "Day 9 of 31" while running; null otherwise.
  static String? dayOf(BudgetEntity budget, DateTime now) {
    if (budget.phaseOn(now) != BudgetPhase.running) return null;
    return 'Day ${budget.daysElapsed(now)} of ${budget.totalDays}';
  }

  /// "1 – 31 Oct" (or across months, "15 Oct – 14 Nov"), with the year
  /// when the period isn't in the current year ("1 – 31 Oct 2025").
  static String range(BudgetEntity budget, {DateTime? now}) =>
      AppDates.span(budget.startDate, budget.endDate, now: now);

  /// "₹25,103 left of ₹60,000" / "₹1,200 over ₹60,000".
  static String leftLine(BudgetEntity budget) {
    final total = AppMoney.format(
      budget.monthlyAmount,
      currency: budget.currency,
    );
    final remaining = budget.remainingAmount;
    return remaining < 0
        ? '${AppMoney.format(-remaining, currency: budget.currency)} over $total'
        : '${AppMoney.format(remaining, currency: budget.currency)} left of '
              '$total';
  }
}

/// How much of a budget is used, with a tick where today falls in its
/// period. The fill is neutral; it turns critical only once the budget is
/// overspent, a fact rather than a threshold.
class BudgetUsageTrack extends StatelessWidget {
  final BudgetEntity budget;
  final DateTime now;
  final double height;

  const BudgetUsageTrack({
    super.key,
    required this.budget,
    required this.now,
    this.height = AppSizes.progressThin,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = budget.monthlyAmount;
    final spent = amount - budget.remainingAmount;
    final share = amount <= 0 ? 0.0 : spent / amount;
    // Drawing geometry only: the screen reader hears the real share, so
    // an overspent budget reads "125%", not "100%".
    final used = share.clamp(0.0, 1.0);
    final running = budget.phaseOn(now) == BudgetPhase.running;
    final elapsed = budget.totalDays <= 0
        ? 0.0
        : budget.daysElapsed(now) / budget.totalDays;
    return AppTrack(
      value: used,
      height: height,
      color: budget.remainingAmount < 0
          ? context.tone(AppTone.critical).accent
          : theme.colorScheme.onSurfaceVariant,
      markers: [
        if (running)
          TrackMarker(position: elapsed, color: theme.colorScheme.onSurface),
      ],
      semanticLabel: 'Budget used',
      semanticValue: '${(share < 0 ? 0 : share * 100).round()}%',
    );
  }
}

/// Where a budget is in its period, under its name. The active budget says
/// so and, unless it runs today, where it is ("Active · Ended"), so an ended
/// active budget never reads as a healthy one.
class BudgetStatusChip extends StatelessWidget {
  final BudgetEntity budget;
  final bool isActive;
  final DateTime now;

  const BudgetStatusChip({
    super.key,
    required this.budget,
    required this.isActive,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final phase = budget.phaseOn(now);
    final (label, tone, icon) = switch (phase) {
      BudgetPhase.running when isActive => (
        'Active',
        AppTone.positive,
        Icons.check_circle_rounded,
      ),
      BudgetPhase.running => (
        'Not active',
        AppTone.neutral,
        Icons.radio_button_off_rounded,
      ),
      BudgetPhase.upcoming => (
        AppTerms.notStarted,
        AppTone.info,
        Icons.schedule_rounded,
      ),
      // Ended while Home still follows it: something to act on.
      BudgetPhase.ended => (
        'Ended',
        isActive ? AppTone.caution : AppTone.neutral,
        Icons.event_busy_rounded,
      ),
      BudgetPhase.archived => (
        'Archived',
        AppTone.neutral,
        Icons.archive_rounded,
      ),
    };
    return StatusChip.tone(
      wrapLabel: true,
      label: isActive && phase != BudgetPhase.running
          ? 'Active · $label'
          : label,
      tone: tone,
      icon: icon,
    );
  }
}

/// A budget whose period is over, with "Start next period". For the active
/// budget it is a caution: Home has no daily figure until a budget runs.
class EndedBudgetNotice extends StatelessWidget {
  final BudgetEntity budget;
  final bool isActive;

  const EndedBudgetNotice({
    super.key,
    required this.budget,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    const carryOn =
        'Start the next period to carry on with the same amount and '
        'set-asides.';
    return AppNotice(
      tone: isActive ? AppTone.caution : AppTone.neutral,
      icon: Icons.event_busy_rounded,
      title: '${budget.name} ended ${AppDates.day(budget.endDate)}',
      message: isActive
          ? "Home has no Today's Safe Spending until a budget runs today. "
                '$carryOn'
          : carryOn,
      action: TextButton(
        onPressed: () => StartNextPeriod.open(context, budget.id),
        child: const Text('Start next period'),
      ),
    );
  }
}

/// One budget on All budgets (C4 "Rows with money bars"): its name (with
/// "Active" on the active one), its dates and where it is in them, a 180 dp
/// bar at its own scale, and what is left, to spend or over. The whole row
/// opens the budget.
class BudgetRow extends StatelessWidget {
  final BudgetEntity budget;
  final DateTime now;
  final VoidCallback onTap;

  /// The active budget: "✓ Active" after its name.
  final bool isActive;

  const BudgetRow({
    super.key,
    required this.budget,
    required this.now,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final type = context.appTypography;
    final phase = budget.phaseOn(now);
    final upcoming = phase == BudgetPhase.upcoming;
    final over = !upcoming && budget.remainingAmount < 0;
    final when = BudgetPeriodCopy.when(budget, now);
    final meta =
        '${BudgetPeriodCopy.range(budget, now: now)}, '
        '${when[0].toLowerCase()}${when.substring(1)}';
    final amount = upcoming
        ? budget.monthlyAmount
        : budget.remainingAmount.abs();
    final word = upcoming ? 'to spend' : (over ? 'over' : 'left');
    final figure = AppMoney.format(amount, currency: budget.currency);
    final stacked = AppSizes.isLargeText(context);
    final status = !isActive
        ? null
        : phase == BudgetPhase.running
        ? 'Active'
        : 'Active, ${switch (phase) {
            BudgetPhase.upcoming => AppTerms.notStarted.toLowerCase(),
            BudgetPhase.ended => 'ended',
            _ => 'archived',
          }}';

    return Semantics(
      key: ValueKey('budget_${budget.id}'),
      container: true,
      button: true,
      onTap: onTap,
      label: CurrencyFormatter.forSpeech(
        '${budget.name}${status == null ? '' : ', $status'}, $meta, '
        '$figure $word',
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
                    _MoneyBar(budget: budget, upcoming: upcoming),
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
                    ).copyWith(color: over ? line.over : ink),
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

  const _MoneyBar({required this.budget, required this.upcoming});

  static const double _width = 180;
  static const double _height = 10;
  static const double _overPiece = 20;

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final ink = Theme.of(context).colorScheme.onSurface;
    final total = budget.monthlyAmount;
    final spent = total - budget.remainingAmount;
    final over = budget.remainingAmount < 0;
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
