import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/day_result.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../l10n/l10n.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/services/period_ending.dart';
import 'coming_up.dart';
import 'day_close.dart';
import 'home_ending.dart';
import 'home_figure.dart';
import 'line_copy.dart';
import 'line_geometry.dart';
import 'line_motion.dart';
import 'line_row_layout.dart';
import 'line_styles.dart';
import 'not_running_copy.dart';
import 'platform_painter.dart';
import 'the_sum.dart';
import 'line_direction.dart';

/// The ending of a period with a savings goal that wasn't overspent past
/// its end (the spec's "the last day closes into the month"): what the
/// period left, enlarged in Home's row, the goal by the stop and what more
/// wasn't spent beside it, under a 6 dp strip of the month to scale.
///
/// With [play] and the period's [lastDay], it plays from the last day as
/// Home left it: the day closes as every day does (the ring fills, "Closed
/// ₹1,240 under"), holds, then the month closes in the same row. The date
/// (held until [onMonth]), the caption and the day's figure change together; the
/// day's pieces leave; the strip comes in; what was left that day moves to
/// the row's start when it is the same money, the goal grows out from the
/// stop and the bracket stretches over both while its figure rolls. The
/// verdict's ring closes and `confirm()` fires (a selection tick when the
/// goal was short). Bills set aside but never marked paid ([unpaid]) count
/// as left: no piece claims to be the same, and one line says why.
/// Any tap finishes it. Reduced motion: the closed day for 400 ms, then
/// the month at once.
class MonthCloseBlock extends StatefulWidget {
  final SafeToSpendEntity entity;
  final bool play;
  final DayTarget? lastDay;
  final List<CommitmentOccurrence> unpaid;

  /// The period that sets [unpaid] aside now, if one does.
  final String? nextName;

  /// The month closes: the title lets go of the last day. Also called
  /// (after the frame) if the block leaves before it gets there.
  final VoidCallback? onMonth;
  final VoidCallback? onOpenDays;
  final Widget child;

  const MonthCloseBlock({
    super.key,
    required this.entity,
    required this.child,
    this.play = false,
    this.lastDay,
    this.unpaid = const [],
    this.nextName,
    this.onMonth,
    this.onOpenDays,
  });

  /// Whether the block tells [e]'s ending: a savings goal, not overspent.
  static bool covers(SafeToSpendEntity e) {
    final r = PeriodEnding(e);
    return r.savings > 0 && !r.over && r.left >= 0;
  }

  /// Whether the last day plays before the month (the first look, with the
  /// day's figures).
  static bool playsDay(SafeToSpendEntity e, DayTarget? lastDay) =>
      covers(e) && lastDay != null;

  @override
  State<MonthCloseBlock> createState() => _MonthCloseBlockState();
}

/// The times of the sequence, in ms.
class _Times {
  final double close;
  final double month;
  final double from;
  final double verdict;
  final double total;

  const _Times({
    required this.close,
    required this.month,
    required this.from,
    required this.verdict,
    required this.total,
  });

  /// The day closes at 200, holds 700 ms, then the month (about 1.9 s).
  static const withDay = _Times(
    close: 200,
    month: 1100,
    from: 1180,
    verdict: 1420,
    total: 1840,
  );

  /// The month alone (the last day's figures aren't there).
  static const monthOnly = _Times(
    close: 0,
    month: 0,
    from: 0,
    verdict: 240,
    total: 660,
  );

  /// Reduced motion: the closed day holds 400 ms, then the month at once.
  static const reduced = _Times(
    close: 0,
    month: 400,
    from: 400,
    verdict: 400,
    total: 401,
  );
}

class _MonthCloseBlockState extends State<MonthCloseBlock>
    with SingleTickerProviderStateMixin {
  // Reduced motion is the spec's own dwell, so its length is kept.
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  final Map<(double, double, Curve), Animation<double>> _parts = {};
  final ValueNotifier<bool> _rolled = ValueNotifier(true);
  _Times _t = _Times.monthOnly;
  bool _reduced = false;
  bool _started = false;
  bool _listening = false;

  /// The last day is on screen (until the sequence ends).
  late bool _day = widget.play && widget.lastDay != null;
  bool _turned = false;
  bool _tapped = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Covered (a page over Home): it waits, so it never plays, taps or
    // confirms under another screen. TickerMode is a dependency, so this
    // runs again once Home is uncovered.
    final onScreen = TickerMode.of(context);
    if (_started) return;
    if (!widget.play) {
      _started = true;
      return;
    }
    _reduced = AppMotion.isReduced(context);
    if (_reduced && !_day) {
      if (!onScreen) return;
      _started = true;
      // At rest, the peak said at once.
      _haptic();
      return;
    }
    final t = _reduced
        ? _Times.reduced
        : _day
        ? _Times.withDay
        : _Times.monthOnly;
    if (!identical(t, _t)) {
      // The parts were timed against another sequence.
      _parts.clear();
      _t = t;
    }
    _rolled.value = !_day;
    if (!onScreen) {
      // Held at its first frame (the last day) until Home is uncovered.
      _c.value = 0;
      return;
    }
    _started = true;
    _c.duration = Duration(milliseconds: _t.total.round());
    _c.addListener(_onTick);
    _c.addStatusListener(_onStatus);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _listening = true;
    _c.forward(from: 0);
  }

  double get _ms => _c.value * _t.total;

  void _onTick() {
    final ms = _ms;
    if (!_turned && ms >= _t.month) {
      _turned = true;
      widget.onMonth?.call();
      if (_reduced) _haptic();
    }
    if (_day && !_rolled.value && ms >= _t.from + 140) _rolled.value = true;
    if (!_reduced && !_tapped && ms >= _t.verdict + 300) {
      _tapped = true;
      _haptic();
    }
  }

  void _haptic() {
    _tapped = true;
    PeriodEnding(widget.entity).savingsMet
        ? AppHaptics.confirm()
        : AppHaptics.selection();
  }

  void _onStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed) return;
    _stopListening();
    _rolled.value = true;
    if (!_tapped) _haptic();
    // The day's figure leaves the layout; what sits below glides up.
    if (_day && mounted) setState(() => _day = false);
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent && _c.isAnimating) _c.value = 1;
  }

  void _stopListening() {
    if (!_listening) return;
    _listening = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    _stopListening();
    // Left before the month closed: the title still lets go of the day.
    final month = widget.onMonth;
    if (!_turned && _day && month != null) Timer.run(month);
    for (final p in _parts.values) {
      if (p is CurvedAnimation) p.dispose();
    }
    _rolled.dispose();
    _c.dispose();
    super.dispose();
  }

  /// 0–1 through a part from [from] ms lasting [length] ms; a step at
  /// [from] with reduced motion.
  Animation<double> _part(double from, double length, Curve curve) {
    if (_t.total <= 0) return kAlwaysCompleteAnimation;
    return _parts.putIfAbsent((from, length, curve), () {
      final start = (from / _t.total).clamp(0.0, 1.0);
      final end = math.min(1.0, (from + length) / _t.total);
      return CurvedAnimation(
        parent: _c,
        curve: _reduced
            ? Interval(start, math.min(1.0, start + 0.0001))
            : Interval(start, math.max(end, start + 0.0001), curve: curve),
      );
    });
  }

  Animation<double> _out(Animation<double> a) => ReverseAnimation(a);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final e = widget.entity;
    final r = PeriodEnding(e);
    final code = e.currency;
    String amt(double v) => LineCopy.amount(v, code);
    final scaler = MediaQuery.textScalerOf(context);
    final size = math.min(scaler.scale(28), 36.0);
    final verdict = EndingCopy.verdict(
      r.verdict,
      e.budgetName,
      amt(r.verdictAmount),
    );
    final t = _t;

    final lastDay = widget.lastDay;
    final day = !_day || lastDay == null ? null : _closedDay(lastDay, code);
    final dayOut = _out(_part(t.month, 160, AppMotion.lineIn));

    // The verdict takes the day figure's place.
    final verdictIn = _part(t.month + 120, 200, AppMotion.lineOut);
    final ringClose = _part(t.verdict, 300, AppMotion.lineInOut);
    final verdictRow = Semantics(
      header: true,
      label: CurrencyFormatter.forSpeech(verdict),
      excludeSemantics: true,
      child: Row(
        children: [
          RepaintBoundary(
            child: FadeTransition(
              opacity: verdictIn,
              child: ClosingRing(
                size: 32,
                stroke: 9,
                share: r.savingsMet
                    ? 1
                    : (r.savings - r.savingsShortBy) / r.savings,
                close: ringClose,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Rise(
              animation: verdictIn,
              by: 6,
              child: Text(
                verdict,
                key: const Key('endingVerdict'),
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: size,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.02 * size,
                  color: ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final captionStyle = LineType.body.copyWith(
      fontWeight: FontWeight.w700,
      color: muted,
    );
    final ended = Text(
      NotRunningCopy.endedOn(e.budgetName, e.endDate),
      style: captionStyle,
    );

    final hero = day == null
        ? verdictRow
        : Stack(
            children: [
              verdictRow,
              ExcludeSemantics(
                child: FadeTransition(
                  opacity: _out(_part(t.month, 100, AppMotion.lineIn)),
                  child: HomeFigure(
                    figure: LineCopy.safeShort(day.target, code),
                    word: 'today',
                  ),
                ),
              ),
            ],
          );
    final caption = day == null
        ? ended
        : Stack(
            children: [
              FadeTransition(
                opacity: _part(t.month + 80, 160, AppMotion.lineOut),
                child: ended,
              ),
              ExcludeSemantics(
                child: FadeTransition(
                  opacity: _out(_part(t.month, 100, AppMotion.lineIn)),
                  child: Text(
                    L10n.current.lineFixedLine(
                      CurrencyFormatter.symbolFor(code),
                    ),
                    style: captionStyle,
                  ),
                ),
              ),
            ],
          );

    final labels = _labels(r, amt, theme);
    final unpaid = widget.unpaid;
    final note = unpaid.isEmpty
        ? null
        : EndingCopy.unpaidNote(
            // A bill due more than once is named once; the sum is every
            // occurrence.
            [
              for (final o in {for (final o in unpaid) o.billId: o}.values)
                o.title,
            ],
            amt(_sum(code, [for (final o in unpaid) o.amount])),
            next: widget.nextName,
          );

    final lower = _Rise(
      animation: _part(t.verdict + 220, 200, AppMotion.lineOut),
      by: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 14),
          EndingFactRow(
            kind: MoneyShapeKind.spent,
            title: NotRunningCopy.spent,
            sub: e.committedSpentInPeriod > 0
                ? EndingCopy.billsInSpent(amt(e.committedSpentInPeriod))
                : null,
            value: amt(e.periodSpent),
            state: EndingCopy.ofAmount(amt(e.budgetAmount)),
            first: true,
          ),
          if (widget.onOpenDays != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: LineTextLink(
                key: const Key('endingSeeDays'),
                label: EndingCopy.seeDays,
                onTap: widget.onOpenDays,
              ),
            ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          key: const Key('periodEnding'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            hero,
            const SizedBox(height: 6),
            Glide(
              token: _day,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  caption,
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, c) => _map(
                      context,
                      width: c.maxWidth,
                      r: r,
                      day: day,
                      dayOut: dayOut,
                      amt: amt,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final (i, label) in labels.indexed)
                    FadeTransition(
                      opacity: _part(
                        t.verdict + 100 + i * 30,
                        160,
                        AppMotion.lineOut,
                      ),
                      child: label,
                    ),
                  if (note != null)
                    FadeTransition(
                      opacity: _part(t.verdict + 200, 160, AppMotion.lineOut),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 34 * 14),
                          child: Text(
                            note,
                            key: const Key('monthCloseUnpaid'),
                            style: LineType.body.copyWith(color: muted),
                          ),
                        ),
                      ),
                    ),
                  lower,
                ],
              ),
            ),
          ],
        ),
        Glide(
          token: _day,
          child: _Rise(
            animation: _part(t.verdict + 220, 200, AppMotion.lineOut),
            by: 8,
            child: widget.child,
          ),
        ),
      ],
    );
  }

  ClosedDay _closedDay(DayTarget d, String code) {
    final res = DayResult.of(target: d.target, spent: d.spent, currency: code);
    return ClosedDay(
      day: d.date,
      target: res.shownTarget,
      spent: d.spent,
      difference: res.difference,
    );
  }

  /// One label per piece, in the row's order.
  List<Widget> _labels(
    PeriodEnding r,
    String Function(double) amt,
    ThemeData theme,
  ) {
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = theme.colorScheme.onSurface;
    Widget label(MoneyShapeKind kind, String value, String word) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          MoneyShape(kind: kind),
          const SizedBox(width: 8),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: LineType.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  TextSpan(
                    text: ' $word',
                    style: LineType.body.copyWith(color: muted),
                  ),
                ],
              ),
              semanticsLabel: CurrencyFormatter.speechLabel('$value $word'),
            ),
          ),
        ],
      ),
    );
    return [
      if (r.savingsMet && r.notSpent > 0)
        label(MoneyShapeKind.day, amt(r.notSpent), EndingCopy.moreNotSpent),
      if (MonthRow.keptLeft(r) > 0)
        label(
          MoneyShapeKind.kept,
          amt(MonthRow.keptLeft(r)),
          EndingCopy.keptAside,
        ),
      if (!r.savingsMet)
        label(
          MoneyShapeKind.spent,
          amt(r.savingsShortBy),
          EndingCopy.spentFromGoal,
        ),
      label(MoneyShapeKind.save, amt(r.savings), EndingCopy.savingsGoal),
    ];
  }

  Widget _map(
    BuildContext context, {
    required double width,
    required PeriodEnding r,
    required ClosedDay? day,
    required Animation<double> dayOut,
    required String Function(double) amt,
  }) {
    final theme = Theme.of(context);
    final t = _t;
    final styles = LineStyles.of(context).forMap;
    final row = MonthRow.of(r, width);

    // Where the day's marks were: the brand piece and the bracket move
    // from them when it is the same money.
    Rect? dayRest;
    Rect? dayBracket;
    double? dayStop;
    var identity = false;
    if (day != null) {
      final g = LineGeometry.map(
        rowWidth: width,
        safe: day.target,
        spentInOrder: [if (day.spent > 0) ('closed', day.spent)],
        daysAfterToday: 0,
        today: day.day,
      );
      final f = LineFrame.of(g);
      final rest = f.rest;
      if (rest != null) dayRest = Rect.fromLTWH(rest.x, 6, rest.w, 14);
      final b = f.bracket;
      if (b != null) dayBracket = Rect.fromLTWH(b.x, 0, b.w, 1);
      dayStop = f.stop?.x ?? g.stopX;
      final money = MoneyMath.forCurrency(r.e.currency);
      identity =
          widget.unpaid.isEmpty &&
          !day.over &&
          money.toUnits(day.difference) == money.toUnits(r.notSpent);
    }

    final strip = _part(t.from, 160, AppMotion.lineOut);
    final painter = MonthRowPainter(
      row: row,
      line: context.line,
      ink: theme.colorScheme.onSurface,
      ground: theme.scaffoldBackgroundColor,
      dark: theme.brightness == Brightness.dark,
      firstMove: identity
          ? _part(t.from, 300, AppMotion.lineInOut)
          : _part(t.from + 60, 200, AppMotion.lineOut),
      firstFrom: identity ? dayRest : null,
      grow: _part(t.from + 60, 300, AppMotion.lineOut),
      bracket: _part(t.from + 60, 300, AppMotion.lineInOut),
      bracketFrom: dayBracket,
      stop: _part(t.from, 300, AppMotion.lineInOut),
      stopFrom: dayStop,
      direction: Directionality.of(context),
    );

    final wordsStart = row.bracket.left
        .clamp(0.0, math.max(0.0, width - 160))
        .toDouble();
    final figureStyle = styles.bracketFigure;
    final dayLeft = day == null || day.over ? null : amt(day.difference);
    final words = Padding(
      padding: EdgeInsetsDirectional.only(start: wordsStart),
      child: Semantics(
        label: CurrencyFormatter.forSpeech(
          '${amt(r.left)} ${EndingCopy.leftAtClose}',
        ),
        excludeSemantics: true,
        // Large text: the words go under the figure, from the row's start.
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _rolled,
              builder: (context, rolled, _) => RollingText(
                rolled || dayLeft == null ? amt(r.left) : dayLeft,
                style: figureStyle,
              ),
            ),
            Text(' ${EndingCopy.leftAtClose}', style: styles.bracketWords),
          ],
        ),
      ),
    );

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // The month to scale, its slice joined to the row under it.
          FadeTransition(
            opacity: strip,
            child: Semantics(
              image: true,
              label: CurrencyFormatter.forSpeech(EndingCopy.bar(r, amt)),
              child: SizedBox(
                height: 30,
                child: CustomPaint(
                  key: const Key('monthCloseStrip'),
                  painter: MonthStripPainter(
                    row: row,
                    ending: r,
                    line: context.line,
                    ink: theme.colorScheme.onSurface,
                    track: theme.colorScheme.outlineVariant,
                    direction: Directionality.of(context),
                  ),
                ),
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: RowLayout.mapAbove),
                  Semantics(
                    image: true,
                    label: CurrencyFormatter.forSpeech(MonthRow.spoken(r, amt)),
                    child: SizedBox(
                      height: PlatformPainter.height,
                      child: CustomPaint(
                        key: const Key('monthCloseRow'),
                        painter: painter,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  FadeTransition(
                    opacity: _part(t.from + 60, 160, AppMotion.lineOut),
                    child: words,
                  ),
                ],
              ),
              if (day != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: FadeTransition(
                        opacity: dayOut,
                        child: OverflowBox(
                          alignment: AlignmentDirectional.topStart,
                          minHeight: 0,
                          maxHeight: double.infinity,
                          // Remade when the close starts, so the day closes
                          // on screen, not under a covering page.
                          child: KeyedSubtree(
                            key: ValueKey(_started),
                            child: ClosedDayMap(
                              key: const Key('monthCloseDay'),
                              day: day,
                              currency: r.e.currency,
                              width: width,
                              closeAfter: _reduced || !_started
                                  ? null
                                  : Duration(milliseconds: t.close.round()),
                              wordsReveal: _part(
                                t.close + 40,
                                160,
                                AppMotion.lineOut,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

double _sum(String code, List<double> amounts) {
  final money = MoneyMath.forCurrency(code);
  return money.toAmount(money.sumUnits(amounts));
}

/// Fades in while rising [by] dp, at paint time.
class _Rise extends StatelessWidget {
  final Animation<double> animation;
  final double by;
  final Widget child;

  const _Rise({required this.animation, required this.by, required this.child});

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation,
    child: PaintShift(
      animation: animation,
      offset: (_) => Offset(0, by * (1 - animation.value)),
      child: child,
    ),
  );
}

/// The month's end in Home's row: its pieces from the row's start to the
/// stop (the goal by the stop), the bracket over what was left.
class MonthRow {
  /// Each piece: its kind and rect in the row (y 6, 14 tall).
  final List<(MoneyShapeKind, Rect)> pieces;
  final double stopX;
  final Rect bracket;

  /// Where the row's slice starts on the strip above (0–1 of its width).
  final double slice;

  const MonthRow({
    required this.pieces,
    required this.stopX,
    required this.bracket,
    required this.slice,
  });

  static const double gap = 2;

  /// What is left of the amount kept aside: spending past the goal eats
  /// into it, so never more than what was left.
  static double keptLeft(PeriodEnding r) =>
      math.min(r.kept, math.max(0.0, r.left));

  factory MonthRow.of(PeriodEnding r, double width) {
    final stopX = width - 3;
    final end = stopX - 2.5 - 3;
    final kept = keptLeft(r);
    // What was spent of the goal comes first, so what was left is one
    // stretch under the bracket.
    final amounts = <(MoneyShapeKind, double)>[
      if (!r.savingsMet) (MoneyShapeKind.spent, r.savingsShortBy),
      if (r.savingsMet && r.notSpent > 0) (MoneyShapeKind.day, r.notSpent),
      if (kept > 0) (MoneyShapeKind.kept, kept),
      (
        MoneyShapeKind.save,
        r.savingsMet ? r.savings : r.savings - r.savingsShortBy,
      ),
    ].where((p) => p.$2 > 0).toList();
    final total = amounts.fold<double>(0, (s, p) => s + p.$2);
    final room = math.max(0.0, end - gap * (amounts.length - 1));
    final pieces = <(MoneyShapeKind, Rect)>[];
    var x = 0.0;
    for (final (kind, v) in amounts) {
      final w = total <= 0 ? 0.0 : room * v / total;
      pieces.add((kind, Rect.fromLTWH(x, 6, w, 14)));
      x += w + gap;
    }
    // The bracket: over what was left (short, past what the goal lost).
    var from = 0.0;
    if (!r.savingsMet) {
      final rest = pieces.where((p) => p.$1 != MoneyShapeKind.spent);
      from = rest.isNotEmpty ? rest.first.$2.left : width;
    }
    final budget = r.e.budgetAmount;
    final covered = r.savingsMet ? r.left : r.left + r.savingsShortBy;
    return MonthRow(
      pieces: pieces,
      stopX: stopX,
      bracket: Rect.fromLTRB(from, 0, width, 1),
      slice: budget <= 0 ? 0 : ((budget - covered) / budget).clamp(0.0, 1.0),
    );
  }

  /// The row, said once.
  static String spoken(PeriodEnding r, String Function(double) amt) {
    final t = L10n.current;
    final name = r.e.budgetName;
    if (!r.savingsMet) {
      final kept = keptLeft(r);
      final rest = r.savings - r.savingsShortBy;
      return [
        t.closeMonthGoalShort(name, amt(r.savings), amt(r.savingsShortBy)),
        if (kept > 0) t.homePartKept(amt(kept)),
        if (rest > 0) t.closeMonthLeftByStop(amt(rest)),
      ].join(t.commonListSeparator);
    }
    final enlarged = [
      t.closeMonthWhatLeft(name),
      if (r.notSpent > 0) t.closeMoreNotSpentAmount(amt(r.notSpent)),
      if (keptLeft(r) > 0) t.homePartKept(amt(keptLeft(r))),
    ].join(': ');
    return '$enlarged${t.commonListSeparator}'
        '${t.closeMonthThenGoal(amt(r.savings))}';
  }
}

/// The month to scale as a 6 dp strip (spent, then what the row enlarges)
/// over a lens that joins its slice to the row below.
class MonthStripPainter extends CustomPainter {
  final MonthRow row;
  final PeriodEnding ending;
  final LineTokens line;
  final Color ink;
  final Color track;

  /// Right to left, the drawing is mirrored (paintInDirection).
  final TextDirection direction;
  const MonthStripPainter({
    required this.row,
    required this.ending,
    required this.line,
    required this.ink,
    required this.track,
    this.direction = TextDirection.ltr,
  });

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paintLtr(canvas, size));

  void _paintLtr(Canvas canvas, Size size) {
    final w = size.width;
    final room = w - 6;
    final sliceX = room * row.slice;
    final fill = Paint()..isAntiAlias = true;
    // The spent part, then the enlarged slice in its colours.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(0, 5, math.max(0, sliceX - 1), 6),
        topLeft: const Radius.circular(3),
        bottomLeft: const Radius.circular(3),
      ),
      fill..color = line.spent,
    );
    final rowRoom = row.pieces.isEmpty ? 0.0 : row.pieces.last.$2.right;
    final k = rowRoom <= 0 ? 0.0 : (room - sliceX) / rowRoom;
    for (final (kind, rect) in row.pieces) {
      canvas.drawRect(
        Rect.fromLTWH(sliceX + rect.left * k, 5, rect.width * k, 6),
        fill..color = _colour(kind, line),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 4, 1, 4, 14),
        const Radius.circular(2),
      ),
      fill..color = ink,
    );
    // The lens: the slice's edges drawn down to the row's.
    final lens = Paint()
      ..color = track
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    canvas.drawLine(Offset(sliceX, 16), Offset(0, size.height), lens);
    canvas.drawLine(Offset(w - 0.75, 16), Offset(w - 0.75, size.height), lens);
  }

  @override
  bool shouldRepaint(MonthStripPainter old) =>
      old.row != row ||
      old.line != line ||
      old.ink != ink ||
      old.direction != direction;
}

Color _colour(MoneyShapeKind kind, LineTokens line) => switch (kind) {
  MoneyShapeKind.day => line.brand,
  MoneyShapeKind.kept => line.kept,
  MoneyShapeKind.save => line.savings,
  _ => line.spent,
};

/// [MonthRow] in Home's row grammar (pieces, the buffer stop, the bracket),
/// moving at paint time: the first piece from the day's rest ([firstFrom])
/// or growing from its start; the others growing out from the stop; the
/// bracket from the day's ([bracketFrom]); the stop from the day's.
class MonthRowPainter extends CustomPainter {
  final MonthRow row;
  final LineTokens line;
  final Color ink;
  final Color ground;
  final bool dark;
  final Animation<double> firstMove;
  final Rect? firstFrom;
  final Animation<double> grow;
  final Animation<double> bracket;
  final Rect? bracketFrom;
  final Animation<double> stop;
  final double? stopFrom;

  /// Right to left, the drawing is mirrored (paintInDirection).
  final TextDirection direction;
  MonthRowPainter({
    required this.row,
    required this.line,
    required this.ink,
    required this.ground,
    required this.dark,
    required this.firstMove,
    required this.grow,
    required this.bracket,
    required this.stop,
    this.firstFrom,
    this.bracketFrom,
    this.stopFrom,
    this.direction = TextDirection.ltr,
  }) : super(repaint: Listenable.merge([firstMove, grow, bracket, stop]));

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paintLtr(canvas, size));

  void _paintLtr(Canvas canvas, Size size) {
    RRect shape(Rect r) => r.left < 0.5
        ? RRect.fromRectAndCorners(
            r,
            topLeft: const Radius.circular(7),
            bottomLeft: const Radius.circular(7),
          )
        : RRect.fromRectAndRadius(r, Radius.zero);
    final fill = Paint()..isAntiAlias = true;
    for (final (i, (kind, rect)) in row.pieces.indexed) {
      Rect r;
      if (i == 0 && kind != MoneyShapeKind.save) {
        final from = firstFrom;
        final v = firstMove.value;
        r = from != null
            ? Rect.lerp(from, rect, v)!
            : Rect.fromLTWH(rect.left, rect.top, rect.width * v, rect.height);
      } else {
        // Out from behind the stop: from the piece's right edge.
        final w = rect.width * grow.value;
        r = Rect.fromLTWH(rect.right - w, rect.top, w, rect.height);
      }
      if (r.width <= 0) continue;
      canvas.drawRRect(shape(r), fill..color = _colour(kind, line));
    }

    // The buffer stop.
    final from = stopFrom;
    final x = from == null ? row.stopX : from + (row.stopX - from) * stop.value;
    final s = Rect.fromLTWH(x - 2.5, 0, 5, PlatformPainter.rowHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        s.inflate(dark ? 3 : 2),
        const Radius.circular(4),
      ),
      fill..color = ground,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(s, const Radius.circular(2)),
      fill..color = ink,
    );

    // The bracket over what was left.
    final to = row.bracket;
    final bFrom = bracketFrom ?? Rect.fromLTWH(to.left, 0, 0, 1);
    final b = Rect.lerp(bFrom, to, bracket.value)!;
    if (b.width < 6) return;
    const top = PlatformPainter.rowHeight + PlatformPainter.bracketGap;
    const tall = PlatformPainter.bracketHeight;
    final paint = fill..color = ink;
    canvas.drawRect(
      Rect.fromLTRB(b.left, top + tall - 2, b.right, top + tall),
      paint,
    );
    for (final bx in [b.left, b.right - 3]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, top, 3, tall),
          const Radius.circular(1),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(MonthRowPainter old) =>
      old.row != row ||
      old.line != line ||
      old.ink != ink ||
      old.firstFrom != firstFrom ||
      old.bracketFrom != bracketFrom ||
      old.stopFrom != stopFrom ||
      old.direction != direction;
}

/// The savings ring, closing clockwise from 12 o'clock to [share] of a
/// turn, by rotation alone: two half rings turning behind two fixed
/// halves (the spec bans animating clips, so the clips never move).
class ClosingRing extends StatelessWidget {
  final double size;
  final double stroke;

  /// How much of the goal was kept (0–1): the ring stops there.
  final double share;
  final Animation<double> close;

  const ClosingRing({
    super.key,
    required this.size,
    required this.stroke,
    required this.share,
    required this.close,
  });

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final track = Theme.of(context).colorScheme.outlineVariant;
    final deg = 360 * share.clamp(0.0, 1.0);
    // Clockwise: the right half first (up to 180°), then the left.
    final k = deg <= 0 ? 1.0 : math.min(1.0, 180 / deg);
    // Animatables only: rebuilding adds no listeners to [close].
    final first = close.drive(
      Tween(
        begin: 0.0,
        end: math.min(deg, 180) / 360,
      ).chain(CurveTween(curve: Interval(0, k))),
    );
    final second = deg <= 180
        ? null
        : close.drive(
            Tween(
              begin: 0.0,
              end: (deg - 180) / 360,
            ).chain(CurveTween(curve: Interval(k, 1))),
          );
    Widget half(bool left, Animation<double> turns, bool drawLeft) => ClipRect(
      clipper: _Half(left: left),
      child: RotationTransition(
        turns: turns,
        child: CustomPaint(
          size: Size.square(size),
          painter: _HalfRing(
            colour: line.savings,
            stroke: stroke,
            left: drawLeft,
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _HalfRing(
                colour: track,
                stroke: 2,
                full: true,
                inset: (stroke - 2) / 2,
              ),
            ),
            // Seen through the right half: the left half ring turning in.
            half(false, first, true),
            if (second != null) half(true, second, false),
          ],
        ),
      ),
    );
  }
}

class _Half extends CustomClipper<Rect> {
  final bool left;

  const _Half({required this.left});

  @override
  Rect getClip(Size size) => left
      ? Rect.fromLTWH(0, 0, size.width / 2, size.height)
      : Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height);

  @override
  bool shouldReclip(_Half old) => old.left != left;
}

class _HalfRing extends CustomPainter {
  final Color colour;
  final double stroke;
  final bool left;
  final bool full;
  final double inset;

  const _HalfRing({
    required this.colour,
    required this.stroke,
    this.left = false,
    this.full = false,
    this.inset = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(
      0,
      0,
      size.width,
      size.height,
    ).deflate(stroke / 2 + inset);
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..isAntiAlias = true;
    if (full) {
      canvas.drawOval(r, paint);
      return;
    }
    // From 6 to 12 o'clock through 9 (left), or 12 to 6 through 3 (right).
    canvas.drawArc(r, left ? math.pi / 2 : -math.pi / 2, math.pi, false, paint);
  }

  @override
  bool shouldRepaint(_HalfRing old) =>
      old.colour != colour || old.stroke != stroke || old.left != left;
}
