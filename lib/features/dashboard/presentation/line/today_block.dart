import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../domain/entities/today_expense.dart';
import '../widgets/safe_to_spend_copy.dart';
import 'home_copy.dart';
import 'day_close.dart';
import 'line_copy.dart';
import 'line_geometry.dart';
import 'line_labels.dart';
import 'line_motion.dart';
import 'new_period_handover.dart';
import 'the_sum.dart';
import 'today_rows.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';

/// Today on Home (spec §3.1 items 2–4): the figure with "today" and the
/// status, "fixed until midnight", the map (today's amount drawn as the
/// whole row, the bracket and its words under it), and (over only) the
/// sentence that says how the overspend is shared. Builds the map's [LineGeometry] and [LineCopy] at the width
/// it is given.
///
/// Changes move (spec §5 demos 1 and 7): the platform's pieces by FLIP
/// ([AnimatedLineRow]), the status cross-fades, and when the engine's
/// `today` moves on by a day the figure rolls digit by digit while the
/// platform steps a day along the line. [closing] holds the day close: the
/// ring's centre fills and the bracket says "Closed ₹568.18 under".
class TodayBlock extends StatefulWidget {
  final SafeToSpendEntity entity;

  /// Today's discretionary expenses, oldest first: the platform's pieces.
  final List<TodayExpense> expenses;
  final ValueChanged<String>? onExpense;
  final bool closing;

  /// The figure, its status and "fixed until midnight" are one button that
  /// opens how it's worked out, next to the number it explains.
  final VoidCallback? onWorking;

  /// Right under the figure, above the map: a notice that changes what the
  /// figure means (bills couldn't load).
  final Widget? notice;

  /// The days closed since the last look, under the map; at the first look
  /// of a new day yesterday's close plays ([DayCloseLook]) and the figure
  /// rolls from yesterday's amount at once.
  final DayLookView? look;

  const TodayBlock({
    super.key,
    required this.entity,
    required this.expenses,
    this.onExpense,
    this.closing = false,
    this.onWorking,
    this.notice,
    this.look,
  });

  /// The row's geometry and words at [width].
  static (LineGeometry, LineCopy) lineAt(
    SafeToSpendEntity e,
    List<TodayExpense> expenses,
    double width,
  ) {
    final g = LineGeometry.map(
      rowWidth: width,
      safe: e.dailySafeToSpend,
      spentInOrder: [
        for (final t in expenses) (t.expense.id, t.expense.amount),
      ],
      daysAfterToday: math.max(0, e.remainingDays - 1),
      today: e.today,
    );
    final copy = LineCopy.of(
      e,
      g,
      currencyCode: e.currency,
      expenses: [
        for (final t in expenses)
          (
            id: t.expense.id,
            title: TodayRows.titleOf(t),
            amount: t.expense.amount,
          ),
      ],
    );
    return (g, copy);
  }

  @override
  State<TodayBlock> createState() => _TodayBlockState();
}

class _TodayBlockState extends State<TodayBlock> {
  /// The engine's day moved on by one since the last build: the figure
  /// rolls to the new day's amount.
  bool _newDay = false;

  @override
  void didUpdateWidget(TodayBlock old) {
    super.didUpdateWidget(old);
    _newDay = calendarDaysBetween(old.entity.today, widget.entity.today) == 1;
  }

  @override
  Widget build(BuildContext context) {
    final entity = widget.entity;
    final expenses = widget.expenses;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return LayoutBuilder(
      builder: (context, constraints) {
        final (g, copy) = TodayBlock.lineAt(
          entity,
          expenses,
          constraints.maxWidth,
        );
        final noMoney =
            CurrencyFormatter.floorForDisplay(
              entity.dailySafeToSpend,
              code: entity.currency,
            ).amount ==
            0;
        final explanation = noMoney
            ? SafeToSpendCopy.heroExplanation(entity)
            : null;
        final small = LineType.meta.copyWith(color: muted);
        final onWorking = widget.onWorking;
        final look = widget.look;
        // The first look of a new day: the figure rolls from yesterday's.
        final rollFrom = look != null && look.playsClose
            ? LineCopy.safeFull(look.days.single.target, entity.currency)
            : null;
        Widget lineRow(bool held) => AnimatedLineRow(
          geometry: g,
          copy: copy,
          closing: widget.closing,
          onExpense: widget.onExpense,
          held: held,
        );
        final fixed = Text(
          copy.fixedLine,
          semanticsLabel: copy.fixedLineSpoken,
          style: small,
        );
        final header = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: inReadingOrder([
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                // A new period's figure arrives with its platform
                // ([NewPeriodHandoverHost]); otherwise it is just here.
                HandoverReveal(
                  part: HandoverPart.figure,
                  child: _FigureLine(
                    copy: copy,
                    maxWidth: constraints.maxWidth,
                    roll: _newDay,
                    rollFrom: rollFrom,
                  ),
                ),
                if (copy.status != null)
                  HandoverReveal(
                    part: HandoverPart.status,
                    // A changed status cross-fades; only the new is said.
                    child: FadeSwap(
                      swapKey: (copy.status, entity.status),
                      child: LineStatusChip(
                        label: copy.status!,
                        status: entity.status,
                      ),
                    ),
                  ),
              ],
            ),
            if (onWorking == null)
              fixed
            else
              // The chevron ends the line, inline, so it takes only its own
              // room and the line wraps no sooner than without it. The
              // header's button says the line ([_HeaderButton]).
              ExcludeSemantics(
                key: const Key('todayWorking'),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: copy.fixedLine),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 2),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  style: small,
                ),
              ),
            if (explanation != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  explanation,
                  semanticsLabel: CurrencyFormatter.speechLabel(explanation),
                  style: small.copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
          ]),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: inReadingOrder([
            if (onWorking == null)
              header
            else
              _HeaderButton(
                onTap: onWorking,
                label:
                    '${copy.fixedLineSpoken ?? copy.fixedLine}. '
                    '${HomeCopy.howWorkedOut}',
                child: header,
              ),
            ?widget.notice,
            const SizedBox(height: 6),
            HandoverLine(
              width: constraints.maxWidth,
              child: look == null
                  ? lineRow(false)
                  : DayCloseLook(
                      key: ValueKey(look.look.day),
                      view: look,
                      width: constraints.maxWidth,
                      today: lineRow,
                    ),
            ),
            if (copy.shareSentence case final share?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 34 * 14),
                  child: Text(
                    share,
                    key: const Key('shareSentence'),
                    semanticsLabel: CurrencyFormatter.speechLabel(share),
                    style: LineType.body.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              )
            else if (copy.overNote != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  copy.overNote!,
                  style: LineType.body.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
          ]),
        );
      },
    );
  }
}

/// The figure's header as one touch target: pressed, a `raised` wash
/// behind it. For a screen reader it is the figure (and status), then one
/// button the size of the header: "[label]" ("… fixed until midnight. How
/// it's worked out"), so its target is as big as the one a finger gets.
class _HeaderButton extends StatelessWidget {
  final VoidCallback onTap;
  final String label;
  final Widget child;

  const _HeaderButton({
    required this.onTap,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const Key('todayHeader'),
            onTap: onTap,
            excludeFromSemantics: true,
            splashFactory: NoSplash.splashFactory,
            highlightColor: context.line.raised,
            borderRadius: BorderRadius.circular(12),
            child: child,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Semantics(
              button: true,
              label: label,
              onTap: onTap,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ],
    );
  }
}

/// "₹868.18 today": the figure (₹ raised at half size, paise at 0.42 in
/// muted) and the word. The figure grows with text scaling up to 76 dp and
/// never splits; "today" moves under it when both don't fit.
///
/// With [roll], a new figure rolls in digit by digit (spec §5 demo 7): each
/// changed digit column moves up one line over 220 ms on
/// [AppMotion.lineOut], 20 ms after the one to its right. Skipped (an
/// instant swap) when the digit count changes or motion is reduced.
class _FigureLine extends StatefulWidget {
  final LineCopy copy;
  final double maxWidth;
  final bool roll;

  /// Rolls in from this figure when first shown (the first look of a new
  /// day: yesterday's amount).
  final String? rollFrom;

  const _FigureLine({
    required this.copy,
    required this.maxWidth,
    this.roll = false,
    this.rollFrom,
  });

  @override
  State<_FigureLine> createState() => _FigureLineState();
}

class _FigureLineState extends State<_FigureLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && _plan != null && mounted) {
          setState(() => _setPlan(null));
        }
      });
  }

  /// The roll in flight: index → its column.
  Map<int, (DigitRoll, CurvedAnimation)>? _plan;

  /// Replaces the roll in flight, disposing the old columns' curves (each
  /// listens to [_c] until disposed).
  void _setPlan(Map<int, (DigitRoll, CurvedAnimation)>? next) {
    for (final (_, curve) in _plan?.values ?? const <Never>[]) {
      curve.dispose();
    }
    _plan = next;
  }

  bool _rolledIn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rolledIn) return;
    _rolledIn = true;
    final from = widget.rollFrom;
    if (from != null) _rollTo(from, widget.copy.figure, roll: true);
  }

  @override
  void didUpdateWidget(_FigureLine old) {
    super.didUpdateWidget(old);
    _rollTo(old.copy.figure, widget.copy.figure, roll: widget.roll);
  }

  void _rollTo(String from, String to, {required bool roll}) {
    if (from == to) return;
    final plan = roll && !AppMotion.isReduced(context)
        ? LineMotion.rollPlan(from, to)
        : null;
    if (plan == null) {
      _setPlan(null);
      _c.value = 0;
      return;
    }
    final length = LineMotion.rollLength(plan);
    final total = length.inMilliseconds.toDouble();
    final digit = LineMotion.rollDigit.inMilliseconds;
    _setPlan({
      for (final r in plan)
        r.index: (
          r,
          CurvedAnimation(
            parent: _c,
            curve: Interval(
              r.delayMs / total,
              (r.delayMs + digit) / total,
              curve: AppMotion.lineOut,
            ),
          ),
        ),
    });
    _c.duration = length;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _setPlan(null);
    _c.dispose();
    super.dispose();
  }

  /// Splits "₹1,868.18" into ("₹", "1,868", ".18", "").
  static (String, String, String, String) _parts(String figure) {
    final first = figure.indexOf(RegExp(r'\d'));
    final last = figure.lastIndexOf(RegExp(r'\d'));
    if (first < 0) return ('', figure, '', '');
    final prefix = figure.substring(0, first).trim();
    final number = figure.substring(first, last + 1);
    final suffix = figure.substring(last + 1).trim();
    final dot = number.lastIndexOf('.');
    return dot < 0
        ? (prefix, number, '', suffix)
        : (prefix, number.substring(0, dot), number.substring(dot), suffix);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final scaler = MediaQuery.textScalerOf(context);
    final size = math.min(scaler.scale(48), 76.0);
    final base = AppTypography.figureAt(type.figure, size: size).copyWith(
      color: ink,
      letterSpacing:
          size * (theme.brightness == Brightness.dark ? -0.02 : -0.03),
    );
    final cur = AppTypography.figureAt(
      type.figure,
      size: size * 0.5,
      weight: FontWeight.w700,
    ).copyWith(color: ink, letterSpacing: 0);
    final paise = AppTypography.figureAt(
      type.figure,
      size: size * 0.42,
      weight: FontWeight.w700,
    ).copyWith(color: muted, letterSpacing: -0.01 * size * 0.42);
    final copy = widget.copy;
    final (prefix, whole, fraction, suffix) = _parts(copy.figure);
    final start = copy.figure.indexOf(RegExp(r'\d'));
    final plan = _plan;

    // The digits of [part] (starting at [offset] in the figure), rolling
    // columns as their own boxes, the rest as text.
    List<InlineSpan> digits(String part, int offset, TextStyle style) {
      if (plan == null) return [TextSpan(text: part, style: style)];
      return [
        for (var i = 0; i < part.length; i++)
          if (plan[offset + i] case (final r, final a))
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: _DigitRoll(
                key: const Key('figureRollDigit'),
                from: r.from,
                to: r.to,
                style: style,
                progress: a,
              ),
            )
          else
            TextSpan(text: part[i], style: style),
      ];
    }

    final figure = Semantics(
      key: const Key('todayFigure'),
      header: true,
      // One heading, "₹868.18 today": the word beside it isn't a node.
      label: '${copy.figureSpoken} ${copy.today}',
      excludeSemantics: true,
      // The digit roll repaints this layer alone.
      child: RepaintBoundary(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text.rich(
            TextSpan(
              children: [
                // ₹ at half size, raised so its top sits near the digits'
                // top (spec §1.3: top-aligned, +0.16 em).
                if (prefix.isNotEmpty)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: Transform.translate(
                      offset: Offset(0, -size * 0.27),
                      child: Padding(
                        padding: EdgeInsets.only(right: size * 0.03),
                        child: Text(
                          prefix,
                          style: cur,
                          textScaler: TextScaler.noScaling,
                        ),
                      ),
                    ),
                  ),
                ...digits(whole, start, base),
                if (fraction.isNotEmpty)
                  ...digits(fraction, start + whole.length, paise),
                if (suffix.isNotEmpty) TextSpan(text: ' $suffix', style: paise),
              ],
            ),
            // An amount reads left to right in every language: the sign
            // stays before the digits.
            textDirection: TextDirection.ltr,
            softWrap: false,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
          ),
        ),
      ),
    );
    final word = ExcludeSemantics(
      child: Text(copy.today, style: LineType.word.copyWith(color: muted)),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(child: figure),
        const SizedBox(width: 8),
        word,
      ],
    );
  }
}

/// One digit column of the roll: the old digit above the new, clipped to
/// one line, moved up by [progress] as a paint-time translation.
class _DigitRoll extends StatelessWidget {
  final String from;
  final String to;
  final TextStyle style;
  final Animation<double> progress;

  const _DigitRoll({
    super.key,
    required this.from,
    required this.to,
    required this.style,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    Text digit(String d) =>
        Text(d, style: style, textScaler: TextScaler.noScaling);
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 0.5,
        child: PaintShift(
          animation: progress,
          offset: (size) => Offset(0, -0.5 * progress.value * size.height),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [digit(from), digit(to)],
          ),
        ),
      ),
    );
  }
}

/// The status: an icon and a word, in ink (only the icon takes `over` for
/// Over and At risk). Shared with Plan → Budget's heading (spec §3.5).
class LineStatusChip extends StatelessWidget {
  final String label;
  final SafeToSpendStatus status;

  /// Let the word wrap within the width it is given (it must then have a
  /// bounded width); off, it keeps one line.
  final bool wrap;

  const LineStatusChip({
    super.key,
    required this.label,
    required this.status,
    this.wrap = false,
  });

  /// The word's style, for callers that measure the chip.
  static const TextStyle textStyle = LineType.status;

  /// The icon and the gap before the word.
  static const double iconWidth = 16 + 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final (icon, warn) = switch (status) {
      SafeToSpendStatus.onTrack => (Icons.check_circle_rounded, false),
      SafeToSpendStatus.spendingCarefully => (Icons.warning_rounded, false),
      SafeToSpendStatus.overDailyAllowance => (Icons.error_rounded, true),
      SafeToSpendStatus.budgetAtRisk => (Icons.report_rounded, true),
      SafeToSpendStatus.overcommitted => (Icons.dangerous_rounded, false),
      SafeToSpendStatus.overBudget => (Icons.cancel_rounded, true),
      SafeToSpendStatus.notStarted ||
      SafeToSpendStatus.periodEnded => (Icons.schedule_rounded, false),
    };
    final word = Text(label, style: textStyle.copyWith(color: ink));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: warn ? context.line.over : ink),
        const SizedBox(width: 4),
        if (wrap) Flexible(child: word) else word,
      ],
    );
  }
}

/// The words of Today's slot without figures (the spec).
abstract final class TodayUnavailableCopy {
  static AppLocalizations get _t => L10n.current;

  static String get label => _t.homeTodaysSafe;
  static String get title => _t.todayUnavailableTitle;
  static String get tryAgain => _t.commonTryAgain;
  static String get tryingAgain => _t.todayUnavailableTryingAgain;

  /// "December’s figures couldn’t be read, so there’s no amount for today.
  /// Expenses you add are still saved."
  static String why(String? name) => name == null
      ? _t.todayUnavailableWhy
      : _t.todayUnavailableWhyNamed(LineCopy.possessive(name), name);

  /// "Tried again at 2:05 PM. Still can’t be worked out."
  static String triedAt(String time) => _t.todayUnavailableTriedAt(time);
}

/// Today's slot when the active budget's figures can't be worked out (the
/// spec): the place the figure sits says so at heading size, with why and
/// Try again. Never ₹0, never a guess, and no other number at figure size.
/// Try again says "Trying again…" at once; when the figures still can't be
/// worked out, one line says when it tried. When they come back, the
/// figure lands here ([TodaySlot]).
class TodayBlockUnavailable extends StatefulWidget {
  /// The budget, for why ("December’s figures couldn’t be read"); null
  /// when it can't be read either.
  final String? budgetName;

  /// Reloads; completes when the reload has finished, true when the
  /// figures came back (this view is then leaving).
  final Future<bool> Function() onRetry;

  const TodayBlockUnavailable({
    super.key,
    required this.budgetName,
    required this.onRetry,
  });

  /// "Now" for when it tried; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<TodayBlockUnavailable> createState() => _TodayBlockUnavailableState();
}

class _TodayBlockUnavailableState extends State<TodayBlockUnavailable> {
  bool _retrying = false;
  DateTime? _triedAt;

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    final back = await widget.onRetry();
    if (!mounted) return;
    setState(() {
      _retrying = false;
      // Only when they still can't be worked out: figures that came back
      // land in the slot while this fades, saying nothing more.
      if (!back) _triedAt = TodayBlockUnavailable.clock();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    // The heading grows with text size up to 38 dp, as the figure does.
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 38 / 26);
    final tried = _triedAt;
    final when = tried == null
        ? null
        : TodayUnavailableCopy.triedAt(AppDates.time(context, tried));
    return Column(
      key: const Key('todayUnavailable'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          TodayUnavailableCopy.label,
          style: LineType.body.copyWith(
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
        const SizedBox(height: 2),
        Semantics(
          header: true,
          child: Text(
            TodayUnavailableCopy.title,
            textScaler: scaler,
            style: TextStyle(
              fontSize: 26,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.52,
              color: ink,
            ),
          ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 34 * 15),
          child: Text(
            TodayUnavailableCopy.why(widget.budgetName),
            style: LineType.bodyLarge.copyWith(color: ink),
          ),
        ),
        Wrap(
          spacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LineTextLink(
              key: const Key('todayTryAgain'),
              label: _retrying
                  ? TodayUnavailableCopy.tryingAgain
                  : TodayUnavailableCopy.tryAgain,
              onTap: _retrying ? null : _retry,
            ),
            Semantics(
              liveRegion: true,
              child: when == null
                  ? const SizedBox.shrink()
                  : Text(
                      when,
                      key: const Key('todayTriedAt'),
                      style: LineType.meta.copyWith(color: muted),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Today's slot on Home: [child] is the figure ([TodayBlock]) or, without
/// figures, [TodayBlockUnavailable]. When one replaces the other it does so
/// in place (the spec), 240 ms in all (nothing over 300 ms): the old leaves
/// first (80 ms on [AppMotion.lineIn], 4 dp up), then the new lands where it
/// was (160 ms on [AppMotion.lineOut], from 6 dp below), while what is below
/// glides by the height gained ([Glide]). Reduced motion: a 120 ms
/// cross-fade. A change
/// within the same kind of child (a new figure) goes to the child's own
/// motion.
class TodaySlot extends StatelessWidget {
  final Widget child;

  const TodaySlot({super.key, required this.child});

  static const Duration _total = AppMotion.medium;
  static const Duration _out = AppMotion.navOut;
  static const Duration _fade = AppMotion.micro;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isReduced(context)) {
      return AnimatedSwitcher(
        duration: _fade,
        layoutBuilder: _layout,
        child: child,
      );
    }
    final split = _out.inMicroseconds / _total.inMicroseconds;
    return AnimatedSwitcher(
      duration: _total,
      reverseDuration: _out,
      layoutBuilder: _layout,
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final double opacity;
          final double dy;
          if (animation.status == AnimationStatus.reverse ||
              animation.status == AnimationStatus.dismissed) {
            // Leaving: runs 1 → 0 over [_out].
            final out = AppMotion.lineIn.transform(1 - animation.value);
            opacity = 1 - out;
            dy = -4 * out;
          } else {
            final t = ((animation.value - split) / (1 - split)).clamp(0.0, 1.0);
            final e = AppMotion.lineOut.transform(t);
            opacity = e;
            dy = 6 * (1 - e);
          }
          return Opacity(
            opacity: opacity,
            child: Transform.translate(offset: Offset(0, dy), child: child),
          );
        },
      ),
      child: child,
    );
  }

  static Widget _layout(Widget? current, List<Widget> previous) => Stack(
    alignment: AlignmentDirectional.topStart,
    children: [...previous, ?current],
  );
}
