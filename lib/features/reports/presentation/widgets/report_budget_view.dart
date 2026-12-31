import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../domain/entities/report_budget_days.dart';
import '../../domain/entities/report_comparison.dart';
import '../../domain/services/report_budgets.dart';
import 'day_by_day_chart.dart';
import 'day_by_day_table.dart';
import 'day_figures.dart';
import 'report_copy.dart';
import 'report_cycle.dart';
import 'report_period_motion.dart';
import 'report_section.dart';
import 'report_summary.dart';

/// A budget's report beside another budget's: its summary, Day by day with
/// both budgets on one chart ([DayCompareChart]), the budget's days, Where
/// it went and, for an ended budget, the hand-over.
///
/// It stays in place when another budget is chosen, so nothing fades to a
/// copy of itself: the lines trade places, the figures and the bars move
/// from their old values to the new ones, and what stands below a part that
/// changed height glides (200 ms).
class ReportBudgetView extends StatefulWidget {
  final BudgetEntity budget;
  final ReportBudgetDays days;
  final ReportComparison comparison;
  final String currency;

  /// The big line, the track and the facts.
  final ReportSummary summary;

  /// "Where it went".
  final Widget whereItWent;

  /// The hand-over to the running budget; null for none.
  final Widget? handOver;
  final ValueChanged<DateTime> onOpenDay;

  const ReportBudgetView({
    super.key,
    required this.budget,
    required this.days,
    required this.comparison,
    required this.currency,
    required this.summary,
    required this.whereItWent,
    required this.handOver,
    required this.onOpenDay,
  });

  @override
  State<ReportBudgetView> createState() => _ReportBudgetViewState();
}

class _ReportBudgetViewState extends State<ReportBudgetView> {
  /// Every day of an ended budget is listed, after "See all 30 days".
  bool _all = false;

  @override
  void didUpdateWidget(ReportBudgetView old) {
    super.didUpdateWidget(old);
    if (old.budget.id != widget.budget.id) _all = false;
  }

  DayLine _line(BudgetEntity budget, ReportBudgetDays days) => DayLine(
    id: budget.id,
    name: days.ended ? budget.name : ReportCopy.soFar(budget.name),
    days: DayByDay.figuresOf(
      days.days,
      // Ended: no day is in progress.
      today: days.ended ? null : days.today,
      currency: widget.currency,
    ),
  );

  static Widget _section(Widget child) =>
      Padding(padding: const EdgeInsets.fromLTRB(20, 28, 20, 0), child: child);

  @override
  Widget build(BuildContext context) {
    final budget = widget.budget;
    final other = widget.comparison;
    final otherDays = other.days;
    final ended = widget.days.ended;
    final shown = _line(budget, widget.days);
    final handOver = widget.handOver;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportSummaryView(summary: widget.summary),
        Glide(
          token: budget.id,
          child: _section(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReportSection(
                  title: ReportCopy.dayByDay,
                  child: DayCompareChart(
                    shown: shown,
                    behind: otherDays == null
                        ? null
                        : _line(other.budget, otherDays),
                    dayCount: math.max(
                      ReportBudgets.length(budget),
                      ReportBudgets.length(other.budget),
                    ),
                    currency: widget.currency,
                    listedBelow: !ended || _all,
                  ),
                ),
                Glide(
                  token: budget.id,
                  child: PeriodSwap(
                    period: budget.id,
                    child: ended
                        ? _endedDays(shown.days)
                        : DayByDayList(
                            days: shown.days,
                            currency: widget.currency,
                            budgetId: budget.id,
                            onOpenDay: widget.onOpenDay,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Glide(token: budget.id, child: _section(widget.whereItWent)),
        Glide(
          token: budget.id,
          child: PeriodSwap(
            period: budget.id,
            child: handOver == null
                ? const SizedBox.shrink()
                : _section(handOver),
          ),
        ),
      ],
    );
  }

  /// The days an ended budget went over, or every day.
  Widget _endedDays(List<DayFigures> figures) => AppFadeSwap(
    child: _all
        ? Column(
            key: const ValueKey('allDays'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              const DayByDayTableKey(),
              const SizedBox(height: 6),
              DayByDayTable(
                days: figures,
                currency: widget.currency,
                onOpenDay: widget.onOpenDay,
              ),
            ],
          )
        : Padding(
            key: const ValueKey('daysOver'),
            padding: const EdgeInsets.only(top: 28),
            child: ReportDaysOver(
              days: widget.days.days,
              currency: widget.currency,
              onOpenDay: widget.onOpenDay,
              onSeeAll: () => setState(() => _all = true),
            ),
          ),
  );
}
