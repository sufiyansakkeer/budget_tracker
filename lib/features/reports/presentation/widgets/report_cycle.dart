import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../dashboard/presentation/line/home_copy.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../l10n/l10n.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/presentation/widgets/budget_track.dart';
import '../../../dashboard/presentation/line/home_not_started.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../plan/presentation/plan_copy.dart';
import 'day_by_day_table.dart';
import 'day_figures.dart';
import 'report_copy.dart';
import 'report_headline.dart';
import 'report_section.dart';

/// The page's side padding (spec §1.4).
const double _side = 20;

/// "December budget · Switch to Personal" under the title (spec §3.4): the
/// budget the page is about, by name, and the one way to switch it.
class ReportBudgetLine extends StatelessWidget {
  final String name;

  /// The one other running budget's name, or null for "Switch budget".
  final String? switchName;

  /// Null when there is nothing to switch to.
  final VoidCallback? onSwitch;

  const ReportBudgetLine({
    super.key,
    required this.name,
    this.switchName,
    this.onSwitch,
  });

  static const Key switchKey = ValueKey('reportsSwitchBudget');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final style = LineType.body.copyWith(color: muted);
    final label = ReportCopy.switchTo(switchName);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _side),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(ReportCopy.budgetLine(name), style: style),
          if (onSwitch != null) ...[
            ExcludeSemantics(child: Text(' · ', style: style)),
            TextButton(
              key: switchKey,
              onPressed: onSwitch,
              // The theme's text button: ink words, a brand underline.
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 2),
              ),
              child: Text(label),
            ),
          ],
        ],
      ),
    );
  }
}

/// One budget period the report can be about.
@immutable
class ReportCyclePeriod {
  /// The budget's id.
  final String id;

  /// "November".
  final String name;

  /// "Ended 30 Nov", "Day 9 of 30".
  final String meta;

  const ReportCyclePeriod({
    required this.id,
    required this.name,
    required this.meta,
  });
}

/// The budget periods side by side (spec §3.4 item 3): the one that ended
/// and the running one, each its name over where it stands. The chosen
/// one is filled `fg`. Stacked from 150 % text.
class ReportCycleChips extends StatelessWidget {
  final List<ReportCyclePeriod> periods;

  /// The chosen period's id; null when the page shows other dates.
  final String? selected;
  final ValueChanged<String> onSelected;

  const ReportCycleChips({
    super.key,
    required this.periods,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final stacked = AppSizes.isLargeText(context);
    final chips = [
      for (final p in periods)
        _CycleChip(
          key: ValueKey('reportCycle_${p.id}'),
          period: p,
          selected: p.id == selected,
          stacked: stacked,
          onTap: () => onSelected(p.id),
        ),
    ];
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: ReportCopy.budgetPeriods,
      explicitChildNodes: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(_side, 12, _side, 0),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          border: Border.all(color: line.track, width: 1.5),
          borderRadius: BorderRadius.circular(22),
        ),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: chips,
              )
            : Row(
                children: [
                  for (final (i, chip) in chips.indexed) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(child: chip),
                  ],
                ],
              ),
      ),
    );
  }
}

class _CycleChip extends StatelessWidget {
  final ReportCyclePeriod period;
  final bool selected;
  final bool stacked;
  final VoidCallback onTap;

  const _CycleChip({
    super.key,
    required this.period,
    required this.selected,
    required this.stacked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final ground = theme.scaffoldBackgroundColor;
    final fg = selected ? ground : ink;
    final meta = selected ? ground : theme.colorScheme.onSurfaceVariant;
    final name = Text(
      period.name,
      style: LineType.rowTitle.copyWith(color: fg, fontWeight: FontWeight.w700),
      textAlign: TextAlign.center,
    );
    final where = Text(
      period.meta,
      style: LineType.meta.copyWith(
        color: meta,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      textAlign: TextAlign.center,
    );
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      label: [period.name, period.meta].join(L10n.current.commonListSeparator),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        // Colours change at once (spec §5): no fill tween.
        color: selected ? ink : Colors.transparent,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          highlightColor: context.line.raised,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: stacked ? 16 : 8,
                vertical: 4,
              ),
              child: stacked
                  // Name and where it stands on one line, wrapping
                  // between them rather than inside a word.
                  ? Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Wrap(
                        spacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [name, where],
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [name, where],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The big line of a budget period: 20 / 700 words around a 30 / 800
/// figure ("November closed **₹1,240** under"). [sentence] holds
/// `ReportCopy.slot(0)` where [figure] goes, so each language places it.
class ReportBigLine extends StatelessWidget {
  final String sentence;
  final String figure;

  const ReportBigLine({
    super.key,
    required this.sentence,
    required this.figure,
  });

  @override
  Widget build(BuildContext context) {
    final type = context.appTypography;
    final ink = Theme.of(context).colorScheme.onSurface;
    final words = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: -0.2,
      color: ink,
    );
    final big = AppTypography.figureAt(
      type.moneyDisplay,
      size: 30,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: -0.75, height: 1.1);
    final span = TextSpan(
      children: [
        for (final part in ReportCopy.figureParts(sentence))
          part.figure == null
              ? TextSpan(text: part.text)
              : TextSpan(text: figure, style: big),
      ],
    );
    return Semantics(
      header: true,
      child: Text.rich(
        span,
        semanticsLabel: CurrencyFormatter.speechLabel(span.toPlainText()),
        style: words,
      ),
    );
  }
}

/// An ended budget's track (spec §3.4): one 14 dp stroke to scale, what was
/// spent in `spent` up to a 2 dp notch, what was left an outlined piece
/// (at least 6 dp), then the 5 × 26 buffer stop. Spent past the budget
/// fills the stroke and the rest runs on past the stop in `over`.
///
/// On its first view the spent piece grows from the left (scaleX, 200 ms
/// ease-out); reduced motion draws it in place.
class ReportOutcomeTrack extends StatefulWidget {
  final double budget;
  final double spent;

  const ReportOutcomeTrack({
    super.key,
    required this.budget,
    required this.spent,
  });

  @override
  State<ReportOutcomeTrack> createState() => _ReportOutcomeTrackState();
}

class _ReportOutcomeTrackState extends State<ReportOutcomeTrack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.isReduced(context)) {
      _grow.value = 1;
    } else {
      _grow.forward();
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final ink = Theme.of(context).colorScheme.onSurface;
    final ground = Theme.of(context).scaffoldBackgroundColor;
    final budget = widget.budget;
    final spent = widget.spent;
    final over = budget <= 0 ? spent > 0 : spent > budget;
    return SizedBox(
      height: 26,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const stop = 5.0;
          const notch = 2.0;
          const minPiece = 6.0;
          final length = constraints.maxWidth - stop - notch;
          final overLength = over ? (length * 0.12).clamp(minPiece, 28.0) : 0;
          final stroke = length - overLength - (over ? notch : 0);
          final share = budget <= 0
              ? 1.0
              : (spent / budget).clamp(0.0, 1.0).toDouble();
          var spentWidth = over ? stroke : stroke * share;
          if (!over && spent > 0 && stroke - spentWidth < minPiece + notch) {
            spentWidth = stroke - minPiece - notch;
          }
          final rest = over ? 0.0 : stroke - spentWidth - notch;
          return Row(
            children: [
              AnimatedBuilder(
                animation: _grow,
                builder: (context, child) => Transform(
                  // scaleX from the start edge: transform only (spec §5).
                  alignment: AlignmentDirectional.centerStart.resolve(
                    Directionality.of(context),
                  ),
                  transform: Matrix4.diagonal3Values(
                    AppMotion.lineOut.transform(_grow.value),
                    1,
                    1,
                  ),
                  child: child,
                ),
                child: Container(
                  width: spentWidth.clamp(0.0, double.infinity).toDouble(),
                  height: 14,
                  decoration: BoxDecoration(
                    color: line.spent,
                    borderRadius: const BorderRadiusDirectional.horizontal(
                      start: Radius.circular(7),
                    ).resolve(Directionality.of(context)),
                  ),
                ),
              ),
              if (rest > 0) ...[
                const SizedBox(width: notch),
                Container(
                  width: rest,
                  height: 14,
                  decoration: BoxDecoration(
                    color: ground,
                    // The end side: the right, or the left in a
                    // right-to-left language.
                    border: BorderDirectional(
                      top: BorderSide(color: ink, width: 2),
                      bottom: BorderSide(color: ink, width: 2),
                      end: BorderSide(color: ink, width: 2),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: notch),
              Container(
                width: stop,
                height: 26,
                decoration: BoxDecoration(
                  color: ink,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              if (over) ...[
                const SizedBox(width: notch),
                Container(
                  width: overLength.toDouble(),
                  height: 10,
                  decoration: BoxDecoration(
                    color: line.over,
                    borderRadius: const BorderRadiusDirectional.horizontal(
                      end: Radius.circular(3),
                    ).resolve(Directionality.of(context)),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// An ended budget's outcome first (spec §3.4): "November closed ₹1,240
/// under", its track to scale with "Spent ₹26,760 · ₹1,240 under", then
/// the facts: spent of the budget against the one before, the days under
/// and over, and the daily average with the bills set aside left out (the
/// chart's basis).
///
/// Every figure is the engine's: the final balance and spending from its
/// result, the days from its replay, the bills set aside the spending its
/// days leave out.
class ReportOutcome extends StatelessWidget {
  final String name;
  final SafeToSpendEntity result;
  final List<DayTarget> days;
  final ReportChangeFigures? change;

  const ReportOutcome({
    super.key,
    required this.name,
    required this.result,
    required this.days,
    this.change,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final currency = result.currency;
    String money(double v) => AppMoney.format(v, currency: currency);
    final reading = result.balanceReading;
    final balance = result.balanceAmount;
    // Short is said with the warning too: money was missing at the close.
    final over =
        reading == BalanceReading.over || reading == BalanceReading.short;
    final figures = [
      for (final d in days)
        DayFigures.of(d, currency: currency, isToday: false),
    ];
    final overDays = figures.where((d) => d.over).length;
    final discretionary = days.fold<double>(0, (s, d) => s + d.spent);
    final bills = result.periodSpent - discretionary;
    final average = days.isEmpty ? 0.0 : discretionary / days.length;
    final c = change;
    final changeText = c == null
        ? null
        : ReportCopy.budgetChange(
            money(c.difference.abs()),
            less: c.difference < 0,
            same: money(c.difference.abs()) == money(0),
            previous: c.previous,
          );
    final small = LineType.meta.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
    );
    final left = ReportCopy.balance(money(balance), reading);
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, 8, _side, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportBigLine(
            sentence: ReportCopy.closed(name, ReportCopy.slot(0), reading),
            figure: money(balance),
          ),
          const SizedBox(height: 16),
          Semantics(
            label: CurrencyFormatter.forSpeech(
              ReportCopy.outcomeSpoken(
                money(result.budgetAmount),
                money(result.periodSpent),
                left,
              ),
            ),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReportOutcomeTrack(
                  budget: result.budgetAmount,
                  spent: result.periodSpent,
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const MoneyShape(kind: MoneyShapeKind.spent, size: 10),
                        const SizedBox(width: 6),
                        Text(
                          ReportCopy.spentLabel(money(result.periodSpent)),
                          style: small,
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          left,
                          style: small.copyWith(
                            color: over ? context.line.over : ink,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          over ? Icons.error_rounded : Icons.check_rounded,
                          size: 16,
                          color: over ? context.line.over : ink,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          FactRows(
            rows: [
              FactRow(
                key: const ValueKey('outcomeSpent'),
                label: ReportCopy.spentOf(money(result.budgetAmount)),
                value: money(result.periodSpent),
                sub: changeText,
              ),
              FactRow(
                key: const ValueKey('outcomeDays'),
                label: ReportCopy.days,
                value: ReportCopy.daysSplit(
                  figures.length - overDays,
                  overDays,
                ),
              ),
              FactRow(
                key: const ValueKey('outcomeAverage'),
                label: ReportCopy.dailyAverage,
                value: money(average),
                sub: bills > 0
                    ? ReportCopy.averageWithoutBills(money(bills))
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "The days it went over" (spec §3.4, an ended budget): the three days
/// that went over by the most, each a day row that opens the day, then
/// "See all 30 days".
class ReportDaysOver extends StatelessWidget {
  final List<DayTarget> days;
  final String currency;
  final ValueChanged<DateTime> onOpenDay;
  final VoidCallback onSeeAll;

  const ReportDaysOver({
    super.key,
    required this.days,
    required this.currency,
    required this.onOpenDay,
    required this.onSeeAll,
  });

  static const int shown = 3;
  static const Key seeAllKey = ValueKey('reportsSeeAllDays');

  @override
  Widget build(BuildContext context) {
    final figures = [
      for (final d in days)
        DayFigures.of(d, currency: currency, isToday: false),
    ];
    final over = figures.where((d) => d.over).toList()
      ..sort((a, b) => a.difference.compareTo(b.difference));
    final top = over.take(shown).toList();
    return ReportSection(
      title: over.isEmpty ? ReportCopy.noDayOver : ReportCopy.daysItWentOver,
      subtitle: ReportCopy.daysOverIntro(
        over.length,
        figures.length,
        top.length,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (top.isNotEmpty)
            DayByDayTable(
              days: top,
              currency: currency,
              newestFirst: false,
              header: false,
              onOpenDay: onOpenDay,
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: seeAllKey,
              onPressed: onSeeAll,
              child: Text(ReportCopy.seeAllDays(figures.length)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The end of an ended budget's page (spec §3.4): it hands over to the
/// running budget, "December is running", with what today is worked out
/// from and "See December".
class ReportHandOver extends StatelessWidget {
  final String endedName;

  /// The ended budget's engine result.
  final SafeToSpendEntity endedResult;
  final SafeToSpendEntity running;
  final String runningName;
  final VoidCallback onSee;

  const ReportHandOver({
    super.key,
    required this.endedName,
    required this.endedResult,
    required this.running,
    required this.runningName,
    required this.onSee,
  });

  static const Key seeKey = ValueKey('reportsSeeRunning');

  @override
  Widget build(BuildContext context) {
    final c = running.currency;
    String money(double v) => AppMoney.format(v, currency: c);
    final text = ReportCopy.handOver(
      amount: money(running.budgetAmount),
      end: running.endDate,
      today: running.isRunning
          ? LineCopy.safeShort(running.dailySafeToSpend, c)
          : null,
      active: runningName,
      ended: endedName,
      result: money(endedResult.balanceAmount),
      reading: endedResult.balanceReading,
    );
    return ReportSection(
      title: ReportCopy.isRunning(runningName),
      subtitle: text,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          key: seeKey,
          onPressed: onSee,
          child: Text(ReportCopy.see(runningName)),
        ),
      ),
    );
  }
}

/// After an ended budget, the active one that hasn't started yet: "December
/// starts Tue 15 Dec", then "₹31,000 to Thu 14 Jan 2027, ₹1,000 a day from
/// then. November’s ₹600 isn’t added."
class ReportStartsHandOver extends StatelessWidget {
  final String endedName;

  /// The ended budget's engine result.
  final SafeToSpendEntity endedResult;

  /// The engine's result for the budget that hasn't started.
  final SafeToSpendEntity next;
  final String nextName;
  final DateTime today;

  const ReportStartsHandOver({
    super.key,
    required this.endedName,
    required this.endedResult,
    required this.next,
    required this.nextName,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final c = next.currency;
    String money(double v) => AppMoney.format(v, currency: c);
    return ReportSection(
      title: ReportCopy.startsOn(nextName, next.startDate),
      subtitle: ReportCopy.handOverToStart(
        amount: money(next.budgetAmount),
        end: next.endDate,
        daily: LineCopy.safeShort(NotStartedFigures.firstDay(next), c),
        today: today,
        ended: endedName,
        result: money(endedResult.balanceAmount),
        reading: endedResult.balanceReading,
      ),
      child: const SizedBox.shrink(),
    );
  }
}

/// A running budget's money so far (spec §3.4): "₹6,000 spent of ₹30,000
/// so far", the budget track in its five pieces (spec §3.5 item 3) with a
/// compact key, the forecast "a guide only", and what changed against the
/// budget before.
class ReportRunningSummary extends StatelessWidget {
  final SafeToSpendEntity e;
  final ReportChangeFigures? change;

  /// The forecast's margin and average; null leaves it out.
  final ({double margin, double average})? forecast;

  const ReportRunningSummary({
    super.key,
    required this.e,
    this.change,
    this.forecast,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final c = e.currency;
    String money(double v) => AppMoney.format(v, currency: c);
    final kept = e.reservedAmount ?? 0;
    final savings = e.remainingSavingsTarget ?? 0;
    final f = forecast;
    final key = <(MoneyShapeKind, String)>[
      (
        MoneyShapeKind.spent,
        ReportCopy.keyEntry(PlanCopy.spent, money(e.periodSpent)),
      ),
      if (e.loanEffect != 0)
        (
          MoneyShapeKind.lent,
          ReportCopy.keyEntry(
            HomeCopy.lentAndBorrowed,
            HomeCopy.signed(e.loanEffect, c),
          ),
        ),
      if (!e.commitmentsAvailable)
        (
          MoneyShapeKind.bill,
          ReportCopy.keyEntry(PlanCopy.billsDue, PlanCopy.unavailable),
        )
      else if (e.billsSetAside > 0)
        (
          MoneyShapeKind.bill,
          ReportCopy.keyEntry(PlanCopy.billsDue, money(e.billsSetAside)),
        ),
      if (e.loansSetAside > 0)
        (
          MoneyShapeKind.payBack,
          ReportCopy.keyEntry(HomeCopy.toPayBack, money(e.loansSetAside)),
        ),
      if (kept > 0)
        (
          MoneyShapeKind.kept,
          ReportCopy.keyEntry(PlanCopy.keptAside, money(kept)),
        ),
      if (savings > 0)
        (
          MoneyShapeKind.save,
          ReportCopy.keyEntry(PlanCopy.savingsGoal, money(savings)),
        ),
      (
        MoneyShapeKind.day,
        e.shortfall > 0
            ? ReportCopy.keyEntry(
                PlanCopy.freeToSpend,
                PlanCopy.short(e.shortfall, c),
              )
            : ReportCopy.keyEntry(
                PlanCopy.freeToSpend,
                LineCopy.safeShort(e.freeToSpend, c),
              ),
      ),
    ];
    final keyStyle = LineType.meta.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
    );
    final stacked = AppSizes.isLargeText(context);
    final note = f == null ? null : ReportCopy.forecastNote(money(f.average));
    final lead = f == null
        ? null
        : ReportCopy.about(
            money(f.margin.abs()),
            e.endDate,
            short: f.margin < 0,
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, 8, _side, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportBigLine(
            sentence: ReportCopy.spentOfSoFar(
              ReportCopy.slot(0),
              money(e.budgetAmount),
            ),
            figure: money(e.periodSpent),
          ),
          const SizedBox(height: 26),
          Semantics(
            label: CurrencyFormatter.forSpeech(
              ReportCopy.trackSpoken(money(e.budgetAmount), [
                for (final k in key) k.$2,
              ]),
            ),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BudgetTrack(
                  budget: e.budgetAmount,
                  spent: e.periodSpent,
                  lent: e.loanEffect < 0 ? -e.loanEffect : 0,
                  bills: e.upcomingCommitments,
                  kept: kept,
                  savings: savings,
                  free: e.freeToSpend,
                  shortfall: e.shortfall,
                  billsAvailable: e.commitmentsAvailable,
                  currency: c,
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = stacked
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        for (final (shape, words) in key)
                          SizedBox(
                            width: width,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: MoneyShape(kind: shape, size: 12),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(words, style: keyStyle)),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          if (lead != null && note != null) ...[
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 34 * 15),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: lead,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(
                      text: '\n$note',
                      style: ReportSection.subtitleStyle(
                        context,
                      ).copyWith(fontSize: 13),
                    ),
                  ],
                ),
                semanticsLabel: CurrencyFormatter.speechLabel('$lead $note'),
                style: LineType.bodyLarge.copyWith(color: ink),
              ),
            ),
          ],
          if (change != null) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 34 * 15),
              child: ReportChangeLine(
                change: change!,
                currency: c,
                fellOnly: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
