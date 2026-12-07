import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'home_budget_actions.dart';
import 'home_figure.dart';
import 'home_sheets.dart';
import 'line_copy.dart';
import 'line_stop.dart';
import 'not_running_copy.dart';
import 'period_line.dart';

/// The figures of a budget that hasn't started, worked out from the
/// engine's not-started result: the same free-to-spend money over its days.
abstract final class NotStartedFigures {
  /// Its first day's Safe Spending, if nothing changes before then.
  static double firstDay(SafeToSpendEntity e) =>
      e.totalDays < 1 ? 0 : e.freeToSpend / e.totalDays;

  /// About what each day gets if it starts today instead: the same money
  /// over the days until the start as well.
  static double fromToday(SafeToSpendEntity e) {
    final days = e.totalDays + e.daysUntilStart;
    return days < 1 ? 0 : e.freeToSpend / days;
  }
}

/// A budget that hasn't started (the spec's "Preview the first day"):
/// "Not started, in 3 days", then its first day's figure in muted ink
/// ("₹800.03 a day", from Tue 1 Dec, not for today), which opens how it's
/// worked out; then its line, from today to its end, with what's free to
/// spend under the period.
class NotStartedHero extends StatelessWidget {
  final SafeToSpendEntity entity;
  final List<LineStop> stops;
  final VoidCallback onWorking;

  const NotStartedHero({
    super.key,
    required this.entity,
    required this.stops,
    required this.onWorking,
  });

  @override
  Widget build(BuildContext context) {
    final e = entity;
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final first = LineCopy.safeFull(NotStartedFigures.firstDay(e), e.currency);
    final free = LineCopy.safeShort(e.freeToSpend, e.currency);
    final small = LineType.meta.copyWith(color: muted);
    final line = context.line;
    final reduced = AppMotion.isReduced(context);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeFigure(figure: first, word: NotRunningCopy.aDay, later: true),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: NotRunningCopy.startsFrom(e.startDate)),
              // A no-break space keeps the chevron with the last word.
              TextSpan(
                text: '\u00A0›',
                style: TextStyle(color: ink, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          style: small,
        ),
      ],
    );

    return Column(
      key: const Key('notStartedHero'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              Icon(Icons.schedule_rounded, size: 16, color: ink),
              const SizedBox(width: 6),
              Text(
                NotRunningCopy.notStarted,
                style: LineType.status.copyWith(color: ink),
              ),
              const SizedBox(width: 6),
              Text(NotRunningCopy.whenIn(e.daysUntilStart), style: small),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // The figure and its line are one button: it opens the working.
        Stack(
          children: [
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const Key('notStartedHeader'),
                onTap: onWorking,
                excludeFromSemantics: true,
                splashFactory: NoSplash.splashFactory,
                highlightColor: line.raised,
                borderRadius: BorderRadius.circular(12),
                child: header,
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Semantics(
                  button: true,
                  label: NotRunningCopy.firstDaySpoken(
                    name: e.budgetName,
                    start: e.startDate,
                    inDays: e.daysUntilStart,
                    figure: first,
                  ),
                  onTap: onWorking,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        PeriodLine(
          today: e.today,
          start: e.startDate,
          end: e.endDate,
          stops: stops,
          semanticsLabel:
              '${e.budgetName} runs '
              '${AppDates.longWeekday(e.startDate)} to '
              '${AppDates.longWeekday(e.endDate)}, starting '
              '${NotRunningCopy.whenIn(e.daysUntilStart)}.',
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, c) => Padding(
            padding: EdgeInsetsDirectional.only(
              start: PeriodLine.startX(e.today, e.startDate, c.maxWidth),
            ),
            child: AnimatedSwitcher(
              duration: reduced ? Duration.zero : AppMotion.micro,
              // Under the period's start, not centred across the page.
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [...previous, if (current != null) current],
              ),
              child: Text.rich(
                key: ValueKey(free),
                TextSpan(
                  children: [
                    TextSpan(
                      text: free,
                      style: AppTypography.figureAt(
                        context.appTypography.figureMini,
                        weight: FontWeight.w700,
                      ).copyWith(color: ink),
                    ),
                    const TextSpan(text: ' ${NotRunningCopy.freeToSpend}'),
                  ],
                ),
                semanticsLabel: CurrencyFormatter.speechLabel(
                  '$free ${NotRunningCopy.freeToSpend}',
                ),
                style: LineType.body.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// No other budget runs today: spending now is in no budget.
class NoBudgetTodayNotice extends StatelessWidget {
  final SafeToSpendEntity entity;

  const NoBudgetTodayNotice({super.key, required this.entity});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final body = LineType.body.copyWith(color: ink);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: DecoratedBox(
        key: const Key('noBudgetToday'),
        decoration: BoxDecoration(
          border: Border.all(color: context.line.hair),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.info_outline_rounded, size: 18, color: ink),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: NotRunningCopy.noneRunsToday,
                        style: body.copyWith(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(
                        text: NotRunningCopy.notCounted(
                          entity.startDate,
                          entity.budgetName,
                        ),
                      ),
                    ],
                  ),
                  style: body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The page's ending before a budget starts: "Start it today instead?",
/// what that would change, and the sheet that does it.
class StartTodayEnding extends StatelessWidget {
  final SafeToSpendEntity entity;

  const StartTodayEnding({super.key, required this.entity});

  @override
  Widget build(BuildContext context) {
    final e = entity;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final daily = LineCopy.safeFull(NotStartedFigures.fromToday(e), e.currency);
    final why = NotRunningCopy.startTodayWhy(
      e.totalDays + e.daysUntilStart,
      daily,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        key: const Key('startTodayEnding'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              NotRunningCopy.startTodayTitle,
              style: LineType.rowTitle.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            why,
            semanticsLabel: CurrencyFormatter.speechLabel(why),
            style: LineType.body.copyWith(color: muted),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('seeWhatChanges'),
              onPressed: () => StartTodaySheet.show(context, e),
              child: const Text(NotRunningCopy.seeWhatChanges),
            ),
          ),
        ],
      ),
    );
  }
}

/// Start a planned budget today: both ways side by side (as planned, and
/// from today), then the choice.
abstract final class StartTodaySheet {
  static Future<void> show(BuildContext context, SafeToSpendEntity e) {
    return TitledSheet.show(
      context,
      title: NotRunningCopy.startTodaySheet(e.budgetName),
      builder: (sheet) {
        final theme = Theme.of(sheet);
        final muted = theme.colorScheme.onSurfaceVariant;
        final ink = theme.colorScheme.onSurface;
        final hair = sheet.line.hair;
        Widget row(String title, String sub, String value) => DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: hair)),
          ),
          child: MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: LineType.rowTitle.copyWith(color: ink),
                        ),
                        Text(sub, style: LineType.meta.copyWith(color: muted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    value,
                    semanticsLabel: CurrencyFormatter.speechLabel(value),
                    style: LineType.rowTitle.copyWith(color: ink),
                  ),
                ],
              ),
            ),
          ),
        );
        final today = e.today;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            row(
              NotRunningCopy.asPlanned,
              '${NotRunningCopy.range(e.startDate, e.endDate)}, '
                  '${NotRunningCopy.days(e.totalDays)}',
              '${LineCopy.safeFull(NotStartedFigures.firstDay(e), e.currency)}'
                  ' ${NotRunningCopy.aDay}',
            ),
            row(
              NotRunningCopy.fromToday,
              '${NotRunningCopy.range(today, e.endDate)}, '
                  '${NotRunningCopy.days(e.totalDays + e.daysUntilStart)}',
              '${NotRunningCopy.about(LineCopy.safeFull(NotStartedFigures.fromToday(e), e.currency))}'
                  ' ${NotRunningCopy.aDay}',
            ),
            const SizedBox(height: 12),
            Text(
              NotRunningCopy.countsFromToday(e.budgetName),
              style: LineType.body.copyWith(color: muted),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('startTodayConfirm'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () {
                Navigator.of(sheet).pop();
                HomeBudgetActions.startToday(context, e.budgetId);
              },
              child: Text(NotRunningCopy.startNamedToday(e.budgetName)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(sheet).pop(),
              child: Text(NotRunningCopy.keepStart(e.startDate)),
            ),
          ],
        );
      },
    );
  }
}
