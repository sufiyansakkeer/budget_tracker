import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/home_copy.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/line_direction.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'day_share_motion.dart';
import 'rolling_phrase.dart';

/// "22 days left": a block for each day of a running budget from today to
/// its end, today's in `brand`, with today's amount under it. Days too many
/// to draw apart are drawn as weeks after today, and say so.
///
/// A changed budget amount, kept aside or savings goal is shared out over
/// the blocks where it can be seen ([DayShareMove]): the extra arrives as
/// one bar ("+₹3,000"), splits into a slice a day and drops one on each
/// block, today first ("+₹136.36 each"); less money goes back the same way.
/// Today's amount rolls as its own slice lands. The slices and the words
/// stay until something else changes the days. A change while it moves goes
/// on from what is on screen; one made on a page over this one plays when
/// that page has gone. With reduced motion the end is there at once.
///
/// Every figure is the engine's ([SafeToSpendEntity]).
class DaysLeftSection extends StatefulWidget {
  final SafeToSpendEntity e;

  /// What follows the row and is worked out from the same figures: given
  /// the figures the row has reached, so its amount for today never runs
  /// ahead of the slice that brings it.
  final Widget Function(SafeToSpendEntity landed) below;

  /// The row itself, for scrolling it into view.
  final Key? rowKey;

  const DaysLeftSection({
    super.key,
    required this.e,
    required this.below,
    this.rowKey,
  });

  /// How long after a change its result has been seen: what is said about
  /// it (the notice) waits for this.
  static const Duration settled = Duration(milliseconds: 560);

  @override
  State<DaysLeftSection> createState() => _DaysLeftSectionState();
}

class _DaysLeftSectionState extends State<DaysLeftSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this)
    ..addListener(_onTick);

  /// How many blocks the row has at the width last laid out.
  int _count = 0;
  DayShareFrame _rest = DayShareFrame(1);
  DayShareMove? _move;

  /// Time before the move begins: a page over this one is still leaving.
  double _lead = 0;

  /// The move waits for the page to be on screen.
  bool _waiting = false;

  /// The change the words beside the heading tell; null when there is none.
  DayShare? _share;

  /// The words still tell the total: the bar hasn't been shared out yet.
  bool _inOne = false;

  /// The figures from before the change until today's slice lands.
  SafeToSpendEntity? _held;

  double get _ms {
    final d = _c.duration;
    return d == null ? 0 : _c.value * d.inMicroseconds / 1000 - _lead;
  }

  /// The row as it is on screen now.
  DayShareFrame _frame() => _move?.at(math.max(0, _ms)) ?? _rest;

  void _onTick() {
    // No move left to wait for once the row is drawn with other blocks (the
    // screen turned while it moved).
    final move = _move;
    final lands = _held != null && _ms >= (move?.todayAt ?? 0);
    final splits = _inOne && _ms >= (move?.eachAt ?? 0);
    if (!lands && !splits) return;
    setState(() {
      if (lands) _held = null;
      if (splits) _inOne = false;
    });
  }

  @override
  void didUpdateWidget(DaysLeftSection old) {
    super.didUpdateWidget(old);
    final was = old.e;
    final now = widget.e;
    if (was == now) return;
    final share = DayShare.between(was, now);
    if (share != null) {
      _share = share;
      _begin(share.isMore ? DayShareKind.more : DayShareKind.less, was);
      return;
    }
    if (was.budgetId != now.budgetId ||
        was.today != now.today ||
        was.remainingDays != now.remainingDays) {
      // Other days: the row starts afresh.
      _stop();
      _count = 0;
      _share = null;
      _inOne = false;
      _held = null;
      return;
    }
    // Today's amount moved for another reason: the last change no longer
    // says why it is what it is.
    if (was.dailySafeToSpend != now.dailySafeToSpend) {
      _share = null;
      // A move that hasn't shown yet has nothing to settle: it never plays.
      if (_waiting || _frame().isPlain) {
        _stop();
      } else {
        _begin(DayShareKind.settle, null);
      }
      _held = null;
      _inOne = false;
    }
  }

  /// Drops the move, played or not: the row rests as when no change was made.
  void _stop() {
    _c.stop();
    _move = null;
    _waiting = false;
    _rest = DayShareFrame(math.max(1, _count));
  }

  void _begin(DayShareKind kind, SafeToSpendEntity? before) {
    final move = DayShareMove(kind, _frame());
    _move = move;
    if (AppMotion.isReduced(context)) {
      _held = null;
      _inOne = false;
      _waiting = false;
      _lead = 0;
      _c.duration = _length(move.length);
      _c.value = 1;
      return;
    }
    if (move.todayAt > 0) _held ??= before;
    _inOne = move.eachAt > 0;
    _waiting = !TickerMode.of(context);
    _lead = _waiting ? AppMotion.standard.inMilliseconds.toDouble() : 0;
    _c.duration = _length(_lead + move.length);
    if (_waiting) {
      _c.value = 0;
    } else {
      _c.forward(from: 0);
    }
  }

  static Duration _length(double ms) =>
      Duration(microseconds: (ms * 1000).ceil());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_waiting && TickerMode.of(context)) {
      _waiting = false;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Keeps a figure left to right after Arabic words (lib/l10n/README.md).
  String get _ltr =>
      Directionality.of(context) == TextDirection.rtl ? '\u200E' : '';

  /// "+₹3,000" while it is one bar, then "+₹136.36 each". On the last day,
  /// or when a day's share is too small to show, the total says it all.
  ({String shown, String spoken})? _words(BuildContext context) {
    final share = _share;
    if (share == null) return null;
    final e = widget.e;
    final l10n = context.l10n;
    // The sign stays in front of its figure in Arabic too.
    final total = '$_ltr${HomeCopy.signed(share.total, e.currency)}';
    if (e.remainingDays <= 1 || share.each == 0) {
      return (shown: total, spoken: total);
    }
    final each = LineCopy.amount(share.each.abs(), e.currency);
    return (
      shown: _inOne
          ? total
          : share.isMore
          ? l10n.budgetDaysMoreEach(each)
          : l10n.budgetDaysLessEach(each),
      spoken: share.isMore
          ? l10n.budgetDaysMoreEachSpoken(each)
          : l10n.budgetDaysLessEachSpoken(each),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final landed = _held ?? e;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          key: widget.rowKey,
          padding: const EdgeInsets.only(top: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(context),
              const SizedBox(height: 8),
              Semantics(
                key: const Key('daysLeftRow'),
                container: true,
                image: true,
                label: CurrencyFormatter.forSpeech(
                  [
                    context.l10n.budgetDaysLeft(e.remainingDays),
                    PlanCopy.amountADay(
                      LineCopy.safeFull(e.dailySafeToSpend, e.currency),
                    ),
                  ].join(context.l10n.commonListSeparator),
                ),
                excludeSemantics: true,
                child: LayoutBuilder(
                  builder: (context, c) => _row(context, c.maxWidth, landed),
                ),
              ),
            ],
          ),
        ),
        widget.below(landed),
      ],
    );
  }

  Widget _heading(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final heading = Semantics(
      header: true,
      child: Text(
        context.l10n.budgetDaysLeft(widget.e.remainingDays),
        style: TextStyle(
          fontSize: 20,
          height: 1.25,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: ink,
        ),
      ),
    );
    final words = _words(context);
    final large = AppSizes.isLargeText(context);
    final tag = FadeSwap(
      swapKey: words?.shown,
      alignment: large
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: words == null
          ? const SizedBox.shrink()
          : Text(
              words.shown,
              key: const Key('daysLeftShare'),
              semanticsLabel: CurrencyFormatter.forSpeech(words.spoken),
              style: AppTypography.figureAt(
                context.appTypography.moneyBody,
                size: 14,
                weight: FontWeight.w700,
              ).copyWith(color: ink),
            ),
    );
    // At large text the words take a line of their own, opened once as the
    // change begins, so the row never moves while the slices do.
    if (large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          AppAnimatedSize(
            duration: AppMotion.micro,
            alignment: AlignmentDirectional.topStart,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: tag,
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: heading),
        const SizedBox(width: 12),
        tag,
      ],
    );
  }

  /// Apart by [_gap], days are drawn while each keeps [_minPitch].
  static const double _gap = 2;
  static const double _minPitch = 5;

  Widget _row(BuildContext context, double width, SafeToSpendEntity landed) {
    final e = widget.e;
    final days = math.max(1, e.remainingDays);
    final weekly = (width + _gap) / days < _minPitch;
    // Today is a block of its own either way.
    final count = weekly ? 1 + ((days - 1) / 7).ceil() : days;
    if (count != _count) {
      _count = count;
      if (_frame().count != count) {
        _move = null;
        _rest = DayShareFrame(count);
      }
    }
    final theme = Theme.of(context);
    final line = context.line;
    final muted = theme.colorScheme.onSurfaceVariant;
    final figure = LineCopy.safeFull(landed.dailySafeToSpend, e.currency);
    final today = context.l10n.commonToday;
    final endStyle = LineType.meta.copyWith(
      fontWeight: FontWeight.w600,
      color: muted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Its own layer: the slices repaint nothing else.
        RepaintBoundary(
          child: CustomPaint(
            size: Size(width, DayShareFrame.height),
            painter: DaysLeftPainter(
              frame: _frame,
              move: _move ?? _rest,
              motion: _c,
              gap: math.min(_gap, width / count * 0.3),
              today: landed.dailySafeToSpend > 0 ? line.brand : line.track,
              later: line.track,
              // `brand`, a shade nearer the ground than today's block.
              slice: Color.lerp(
                theme.scaffoldBackgroundColor,
                line.brand,
                0.88,
              )!,
              direction: Directionality.of(context),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            RollingPhrase(
              key: const Key('daysLeftToday'),
              before: '$today  $_ltr',
              figure: figure,
              style: endStyle,
              figureStyle: AppTypography.figureAt(
                context.appTypography.moneyBody,
                size: 13,
                weight: FontWeight.w700,
              ).copyWith(color: theme.colorScheme.onSurface),
              semanticsLabel: figure,
            ),
            if (days > 1) Text(AppDates.dayMonth(e.endDate), style: endStyle),
          ],
        ),
        if (weekly)
          Text(
            context.l10n.lineMarkWeek,
            style: LineType.meta.copyWith(color: muted),
          ),
      ],
    );
  }
}

/// Paints the day blocks, their slices and the bar from [frame], read at
/// each tick of [motion]; public so tests can read what is drawn mid-move.
@visibleForTesting
class DaysLeftPainter extends CustomPainter {
  final DayShareFrame Function() frame;

  /// What [frame] is read from: another one is another picture.
  final Object move;
  final Animation<double> motion;
  final double gap;
  final Color today;
  final Color later;
  final Color slice;
  final TextDirection direction;

  DaysLeftPainter({
    required this.frame,
    required this.move,
    required this.motion,
    required this.gap,
    required this.today,
    required this.later,
    required this.slice,
    required this.direction,
  }) : super(repaint: motion);

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paint(canvas, size));

  void _paint(Canvas canvas, Size size) {
    final f = frame();
    final n = f.count;
    final each = (size.width - gap * (n - 1)) / n;
    const radius = Radius.circular(2);
    final paint = Paint();
    for (var i = 0; i < n; i++) {
      final x = i * (each + gap);
      final color = i == 0 ? today : later;
      // The slice first: one that sinks goes behind its block.
      if (f.shows[i]) {
        final w = each * f.width[i] + gap * f.join[i];
        final mid = x + each / 2;
        final foot = f.top[i] + DayShareFrame.slice;
        paint.color = f.tint >= 1 ? slice : Color.lerp(color, slice, f.tint)!;
        canvas.drawRRect(
          RRect.fromLTRBR(
            math.max(0, mid - w / 2),
            foot - DayShareFrame.slice * f.squash[i],
            math.min(size.width, mid + w / 2),
            foot,
            radius,
          ),
          paint,
        );
      }
      paint.color = color;
      canvas.drawRRect(
        RRect.fromLTRBR(
          x,
          size.height - f.blocks[i] * (i == 0 ? f.swell : 1),
          x + each,
          size.height,
          radius,
        ),
        paint,
      );
    }
    if (f.barOpacity > 0) {
      paint.color = slice.withValues(alpha: slice.a * f.barOpacity);
      canvas.drawRRect(
        RRect.fromLTRBR(
          0,
          f.barY,
          size.width,
          f.barY + DayShareFrame.slice,
          radius,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(DaysLeftPainter old) =>
      old.motion != motion ||
      old.gap != gap ||
      old.today != today ||
      old.later != later ||
      old.slice != slice ||
      old.direction != direction ||
      old.frame != frame ||
      !identical(old.move, move);
}
