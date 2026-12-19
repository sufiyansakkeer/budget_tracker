import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../bloc/onboarding_state.dart';
import 'end_picks.dart';
import 'end_ruler.dart';
import '../../../../l10n/l10n.dart';

/// The figure an end gives, in parts for the summary: "₹1,034.48" and
/// "a day" (or the total and "in total"), or null when there is none.
typedef EndFigure = ({String figure, String word})? Function(DateTime end);

/// "Day before payday" (the spec, T-04): which day pay usually arrives,
/// as a grid of days 1–31 (48 dp cells) and a "Last working day" chip; the
/// summary states the payday, the end it gives, the length and the figure.
/// A payday too soon for a budget (the day after the start, shorter than
/// [OnboardingState.shortestDays]) is skipped for the one after, and the
/// summary says so. "End on …" returns the payday; Close returns null.
/// Only the button is pinned: at large text the grid and the summary
/// scroll.
class PaydaySheet extends StatefulWidget {
  final DateTime start;
  final DateTime today;
  final int minDays;
  final OnboardingPayday initial;
  final EndFigure figureFor;

  const PaydaySheet({
    super.key,
    required this.start,
    required this.today,
    required this.minDays,
    required this.initial,
    required this.figureFor,
  });

  /// The day the sheet starts on before any payday is set.
  static const OnboardingPayday suggested = OnboardingPayday.on(7);

  static Future<OnboardingPayday?> show(
    BuildContext context, {
    required DateTime start,
    required DateTime today,
    required int minDays,
    required OnboardingPayday? current,
    required EndFigure figureFor,
  }) => AppBottomSheet.show<OnboardingPayday>(
    context: context,
    builder: (_) => PaydaySheet(
      start: start,
      today: today,
      minDays: minDays,
      initial: current ?? suggested,
      figureFor: figureFor,
    ),
  );

  @override
  State<PaydaySheet> createState() => _PaydaySheetState();
}

class _PaydaySheetState extends State<PaydaySheet> {
  late OnboardingPayday _choice = widget.initial;

  void _choose(OnboardingPayday p) {
    if (p != _choice) setState(() => _choice = p);
  }

  /// The summary as spans (dates and the figure bold) and as plain words.
  ///
  /// The sentence comes whole from the app's language with each bold part
  /// stood in for by a mark, so the parts can sit anywhere in it.
  (List<InlineSpan>, String) _summary(PaydayPlan plan, TextStyle bold) {
    final t = L10n.current;
    final today = widget.today.dateOnly;
    final start = widget.start.dateOnly;
    final strong = <String>[];
    // A bold part's mark: \u0001, its index, \u0002.
    String mark(String text) {
      strong.add(text);
      return '\u0001${strong.length - 1}\u0002';
    }

    final end = mark(DateWords.day(plan.end, today));
    final days = DateWords.days(plan.days);
    final figure = widget.figureFor(plan.end);
    final length = figure == null
        ? days
        : t.onboardingPaydayLengthFigure(
            days,
            mark(figure.figure),
            figure.word,
          );

    final skipped = plan.skipped;
    final String text;
    if (skipped != null) {
      final away = calendarDaysBetween(today, skipped);
      final payday = mark(DateWords.nb(AppDates.weekdayMonth(skipped)));
      text = start.isAfter(today)
          ? t.onboardingPaydaySkippedAfterStart(payday, end, length)
          : away == 1
          ? t.onboardingPaydaySkippedTomorrow(payday, end, length)
          : t.onboardingPaydaySkippedIn(
              payday,
              DateWords.days(away),
              end,
              length,
            );
    } else {
      final payday = mark(DateWords.nb(AppDates.weekdayMonth(plan.payday)));
      text = _choice.isLastWorkingDay
          ? t.onboardingPaydayNextLastWorking(
              payday,
              EndPicks.monthName(plan.payday),
              end,
              length,
            )
          : t.onboardingPaydayNext(payday, end, length);
    }

    final spans = <InlineSpan>[];
    final words = StringBuffer();
    final marks = RegExp('\u0001(\\d+)\u0002');
    var from = 0;
    for (final m in marks.allMatches(text)) {
      if (m.start > from) {
        final plain = text.substring(from, m.start);
        spans.add(TextSpan(text: plain));
        words.write(plain);
      }
      final part = strong[int.parse(m.group(1)!)];
      spans.add(TextSpan(text: part, style: bold));
      words.write(part);
      from = m.end;
    }
    if (from < text.length) {
      final plain = text.substring(from);
      spans.add(TextSpan(text: plain));
      words.write(plain);
    }
    return (spans, words.toString());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = theme.colorScheme.onSurface;
    final plan = OnboardingEnds.paydayPlan(
      _choice,
      widget.start,
      widget.minDays,
    );
    final body = LineType.body.copyWith(color: fg);
    final (spans, words) = _summary(
      plan,
      const TextStyle(fontWeight: FontWeight.w700),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(
          title: context.l10n.onboardingEndDayBeforePayday,
          subtitle: context.l10n.onboardingPaydaySubtitle,
          // In line with the summary and the button.
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.mlg,
            0,
            AppSpacing.sm,
            AppSpacing.smd,
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.smd,
              0,
              AppSpacing.smd,
              AppSpacing.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  label: context.l10n.onboardingPayDay,
                  explicitChildNodes: true,
                  child: Column(
                    children: [
                      for (var r = 0; r < 5; r++)
                        Row(
                          children: [
                            for (var c = 0; c < 7; c++)
                              Expanded(
                                child: r * 7 + c < 31
                                    ? Center(
                                        child: _DayCell(
                                          day: r * 7 + c + 1,
                                          selected:
                                              _choice.dayOfMonth ==
                                              r * 7 + c + 1,
                                          onTap: () => _choose(
                                            OnboardingPayday.on(r * 7 + c + 1),
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.xs,
                    AppSpacing.sm,
                    0,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ChoiceChip(
                      key: const Key('paydayLastWorkingDay'),
                      label: Text(context.l10n.onboardingLastWorkingDay),
                      selected: _choice.isLastWorkingDay,
                      showCheckmark: false,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) =>
                          _choose(const OnboardingPayday.lastWorkingDay()),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.smd,
                    AppSpacing.sm,
                    0,
                  ),
                  child: Semantics(
                    key: const Key('paydaySummary'),
                    liveRegion: true,
                    child: ConstrainedBox(
                      // About 65 characters a line.
                      constraints: const BoxConstraints(maxWidth: 34 * 14),
                      child: Text.rich(
                        TextSpan(children: spans),
                        semanticsLabel: CurrencyFormatter.speechLabel(words),
                        style: body,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.mlg,
            AppSpacing.smd,
            AppSpacing.mlg,
            AppSpacing.md,
          ),
          child: PrimaryButton(
            buttonKey: const Key('paydaySheetConfirm'),
            label: context.l10n.onboardingEndOn(
              AppDates.weekdayMonth(plan.end),
            ),
            onPressed: () => Navigator.of(context).pop(_choice),
          ),
        ),
      ],
    );
  }
}

/// A day of the month: a 48 dp circle, `fg` filled with `bg` digits when
/// chosen; a focus ring in keyboard mode.
class _DayCell extends StatefulWidget {
  final int day;
  final bool selected;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_DayCell> createState() => _DayCellState();
}

class _DayCellState extends State<_DayCell> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final fg = theme.colorScheme.onSurface;
    final bg =
        theme.bottomSheetTheme.backgroundColor ?? theme.colorScheme.surface;
    final ring =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final on = widget.selected;
    final size = MediaQuery.textScalerOf(context).scale(16);
    final narrow = size > 22;
    final weight = on ? FontWeight.w800 : FontWeight.w600;
    return Semantics(
      container: true,
      button: true,
      selected: on,
      label: L10n.current.onboardingPaidOn(OnboardingPayday.dayOf(widget.day)),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: InkWell(
        key: Key('paydayDay_${widget.day}'),
        onTap: widget.onTap,
        onFocusChange: (f) => setState(() => _focused = f),
        excludeFromSemantics: true,
        customBorder: const CircleBorder(),
        splashFactory: NoSplash.splashFactory,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? fg : null,
            border: ring ? Border.all(color: line.focus, width: 3) : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${widget.day}',
                textScaler: TextScaler.noScaling,
                style: LineType.rowTitle.copyWith(
                  fontSize: size,
                  height: 1.2,
                  color: on ? bg : fg,
                  fontWeight: weight,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  // Large text narrows the digits (the font's width axis)
                  // so two of them still fit the 48 dp cell.
                  fontFamily: narrow ? AppTypography.variableFamily : null,
                  fontVariations: narrow
                      ? AppTypography.axes(
                          weight: weight.value.toDouble(),
                          size: size,
                          width: 78,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
