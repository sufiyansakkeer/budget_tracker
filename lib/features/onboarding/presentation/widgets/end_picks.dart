import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../bloc/onboarding_state.dart';
import 'end_ruler.dart';
import '../../../../l10n/l10n.dart';

/// The named ends under the Dates figure (the spec, T-04): "Pick an end,
/// or drag the line", then radio rows that each show the end they set and
/// its length: "End of December", "A month" (the default), "Three months",
/// and "Day before payday". Until a payday is set that last row is a
/// button that opens the payday sheet ([onSetPayday]); once set it joins
/// the radios, names its rule ("Paid on the 7th"), and "Change payday"
/// follows the group.
///
/// The picked row is the draft's [OnboardingState.endPick]; a drag or − / +
/// clears it in the bloc, so no row is picked while the line has another
/// length. A row whose end falls outside the limits (a start long past) is
/// left out.
class EndPicks extends StatelessWidget {
  final OnboardingState state;
  final DateTime today;
  final ValueChanged<OnboardingEnd> onPick;
  final VoidCallback onSetPayday;

  /// Large text: each row's date drops under its name.
  final bool stacked;

  const EndPicks({
    super.key,
    required this.state,
    required this.today,
    required this.onPick,
    required this.onSetPayday,
    this.stacked = false,
  });

  static String get label => L10n.current.onboardingEndsLabel;

  /// "December", in the app's language.
  static String monthName(DateTime date) => AppDates.monthName(date);

  /// The row's name for [end] whose date is [date].
  static String titleOf(OnboardingEnd end, DateTime date) => switch (end) {
    OnboardingEnd.monthEnd => L10n.current.onboardingEndOfMonth(
      monthName(date),
    ),
    OnboardingEnd.month => L10n.current.onboardingEndAMonth,
    OnboardingEnd.threeMonths => L10n.current.onboardingEndThreeMonths,
    OnboardingEnd.payday => L10n.current.onboardingEndDayBeforePayday,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final payday = state.payday;
    final rows = <Widget>[];
    for (final end in OnboardingEnd.values) {
      if (end == OnboardingEnd.payday && payday == null) continue;
      final date = OnboardingEnds.endFor(
        end,
        state.startDate,
        today,
        payday: payday,
      );
      if (date == null) continue;
      rows.add(
        _PickRow(
          key: Key('datesEnd_${end.name}'),
          title: titleOf(end, date),
          rule: end == OnboardingEnd.payday ? payday!.rule : null,
          date: AppDates.weekdayMonth(date),
          days: calendarDaysBetween(state.startDate, date) + 1,
          checked: state.endPick == end,
          first: rows.isEmpty,
          stacked: stacked,
          onTap: () => onPick(end),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              label,
              style: LineType.meta.copyWith(
                color: muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Semantics(
          container: true,
          label: label,
          explicitChildNodes: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: rows,
          ),
        ),
        if (payday == null)
          _SetPaydayRow(stacked: stacked, onTap: onSetPayday)
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: _indent),
              child: LineTextLink(
                key: const Key('datesChangePayday'),
                label: context.l10n.onboardingChangePayday,
                onTap: onSetPayday,
              ),
            ),
          ),
      ],
    );
  }
}

/// The radio (20) and the gap after it (12): where a row's words start.
const double _indent = 32;

/// One row's frame: at least 48 dp, a hairline above all but the first,
/// pressed in to 0.98, a focus ring in keyboard mode.
class _RowFrame extends StatefulWidget {
  final bool first;
  final VoidCallback onTap;
  final Widget child;

  const _RowFrame({
    super.key,
    required this.first,
    required this.onTap,
    required this.child,
  });

  @override
  State<_RowFrame> createState() => _RowFrameState();
}

class _RowFrameState extends State<_RowFrame> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final ring =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: widget.first ? null : Border(top: BorderSide(color: line.hair)),
      ),
      child: Pressable(
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (f) => setState(() => _focused = f),
          excludeFromSemantics: true,
          borderRadius: AppSpacing.borderRadiusSm,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            decoration: ring
                ? BoxDecoration(
                    borderRadius: AppSpacing.borderRadiusSm,
                    border: Border.all(color: line.focus, width: 3),
                  )
                : null,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// A named end: the radio, the name (and the payday's rule), and the date
/// and length it sets.
class _PickRow extends StatelessWidget {
  final String title;
  final String? rule;
  final String date;
  final int days;
  final bool checked;
  final bool first;
  final bool stacked;
  final VoidCallback onTap;

  const _PickRow({
    super.key,
    required this.title,
    required this.rule,
    required this.date,
    required this.days,
    required this.checked,
    required this.first,
    required this.stacked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: LineType.rowTitle.copyWith(
            color: fg,
            fontWeight: checked ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        if (rule != null)
          Text(rule!, style: LineType.meta.copyWith(color: muted)),
      ],
    );
    final meta = Text(
      DateWords.nb(
        L10n.current.onboardingEndMeta(date, DateWords.days(days, nb: false)),
      ),
      textAlign: stacked ? TextAlign.start : TextAlign.end,
      style: LineType.meta.copyWith(
        color: checked ? fg : muted,
        fontWeight: checked ? FontWeight.w700 : FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final separator = L10n.current.commonListSeparator;
    final spoken = [
      title,
      ?rule,
      [date, DateWords.days(days, nb: false)].join(separator),
    ];
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: checked,
      label: spoken.join(separator),
      excludeSemantics: true,
      onTap: onTap,
      child: _RowFrame(
        first: first,
        onTap: onTap,
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: _RadioDot(checked: checked),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: name),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: _indent),
                    child: meta,
                  ),
                ],
              )
            : Row(
                children: [
                  _RadioDot(checked: checked),
                  const SizedBox(width: 12),
                  Expanded(child: name),
                  const SizedBox(width: AppSpacing.sm),
                  meta,
                ],
              ),
      ),
    );
  }
}

/// "Day before payday" before a payday is known: a button (a plus where
/// the radio sits, "Set payday ›") that opens the payday sheet.
class _SetPaydayRow extends StatelessWidget {
  final bool stacked;
  final VoidCallback onTap;

  const _SetPaydayRow({required this.stacked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final name = Text(
      EndPicks.titleOf(OnboardingEnd.payday, DateTime(2000)),
      style: LineType.rowTitle.copyWith(color: fg),
    );
    final action = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.onboardingSetPayday,
          style: LineType.meta.copyWith(
            color: muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 2),
        Icon(Icons.chevron_right_rounded, size: 16, color: muted),
      ],
    );
    final plus = SizedBox(
      width: 20,
      height: 20,
      child: Icon(Icons.add_rounded, size: 16, color: fg),
    );
    return Semantics(
      container: true,
      button: true,
      label: context.l10n.onboardingSetPaydayLabel,
      hint: context.l10n.onboardingOpensSheet,
      excludeSemantics: true,
      onTap: onTap,
      child: _RowFrame(
        key: const Key('datesSetPayday'),
        first: false,
        onTap: onTap,
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: plus,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: name),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: _indent),
                    child: action,
                  ),
                ],
              )
            : Row(
                children: [
                  plus,
                  const SizedBox(width: 12),
                  Expanded(child: name),
                  const SizedBox(width: AppSpacing.sm),
                  action,
                ],
              ),
      ),
    );
  }
}

/// The radio: a 20 dp ring (`track`, `fg` when checked) whose dot pops in
/// over 160 ms (scale 0.4 → 1 and a fade; at once under reduced motion).
class _RadioDot extends StatefulWidget {
  final bool checked;

  const _RadioDot({required this.checked});

  @override
  State<_RadioDot> createState() => _RadioDotState();
}

class _RadioDotState extends State<_RadioDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(
      vsync: this,
      duration: AppMotion.crossFade,
      value: widget.checked ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(_RadioDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checked == widget.checked) return;
    if (!widget.checked || AppMotion.isReduced(context)) {
      _pop.value = widget.checked ? 1 : 0;
    } else {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final fg = theme.colorScheme.onSurface;
    return Container(
      width: 20,
      height: 20,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: widget.checked ? fg : line.track, width: 2),
      ),
      child: widget.checked
          ? AnimatedBuilder(
              animation: _pop,
              builder: (context, child) {
                final t = AppMotion.lineOut.transform(_pop.value);
                return Opacity(
                  opacity: t,
                  child: Transform.scale(scale: 0.4 + 0.6 * t, child: child),
                );
              },
              child: DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: fg),
              ),
            )
          : null,
    );
  }
}
