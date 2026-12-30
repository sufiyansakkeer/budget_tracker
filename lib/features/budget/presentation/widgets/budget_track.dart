import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../../../l10n/l10n.dart';

/// The kinds of money on the budget track, in their order on it.
enum BudgetPieceKind { spent, lent, bill, kept, save, free }

/// How the track reads a budget's period.
enum BudgetTrackMode {
  /// Running today: the free piece in `brand`, the ring where spending
  /// reached, "₹24,000 left in this budget".
  running,

  /// Ended: what was left at the close hatched in ink (at least 10 dp),
  /// no ring, "₹1,240 under at the close".
  closed,

  /// Not started: the free piece outlined dashed in `track`, no ring, and
  /// the bracket under the free piece with [BudgetTrack.words].
  future,

  /// Its figures can't be worked out (no engine result): what is known
  /// drawn to scale (spent, kept aside, savings goal), the rest of the
  /// budget outlined solid in `track` because how much of it is bills due
  /// isn't known, and no ring (where today sits needs the engine).
  unknown,
}

/// One piece of the budget track: where it starts and how wide it is.
@immutable
class BudgetTrackPiece {
  final BudgetPieceKind kind;
  final double left;
  final double width;

  const BudgetTrackPiece(this.kind, this.left, this.width);

  double get right => left + width;

  @override
  bool operator ==(Object other) =>
      other is BudgetTrackPiece &&
      other.kind == kind &&
      other.left == left &&
      other.width == width;

  @override
  int get hashCode => Object.hash(kind, left, width);

  @override
  String toString() => 'BudgetTrackPiece(${kind.name}, $left, $width)';
}

/// The whole budget in the platform grammar (spec §3.5 item 3): one
/// 14 dp stroke from the start of the budget to a buffer stop at its end,
/// cut into pieces to scale (spent, bills due, kept aside, savings goal,
/// free to spend), each at least [minPiece] wide, with 2 dp ground-coloured
/// notches between them. The bills, kept and savings pieces carry their
/// shape (10 dp) floating 15 dp above; the "here" ring marks how far
/// spending has reached.
///
/// With [left] (the engine's Left in this budget) a bracket runs under the
/// track from where spending reached to the end, with "₹24,000 left in this
/// budget" below it (item 4).
///
/// Figures are the engine's ([SafeToSpendEntity]); this only scales them.
/// When bills couldn't be read ([billsAvailable] false) the bills piece is
/// absent and the label says "bills due unavailable", never "₹0" (gap G4).
///
/// A change moves (spec §5 demo 4): the pieces (keyed by kind), the ring,
/// the bracket and its words slide and stretch from where they were to the
/// new layout, 200 ms on [AppMotion.lineOut], at paint time. With reduced
/// motion, or when the row's width changes, they jump.
class BudgetTrack extends StatefulWidget {
  final double budget;
  final double spent;

  /// Everything set aside for what falls due, [payBack] included.
  final double bills;

  /// The part of [bills] that pays borrowed money back, named apart when
  /// the track is read out.
  final double payBack;
  final double kept;
  final double savings;

  /// Money lent or paid back, out of the budget without being spent
  /// (`SafeToSpendEntity.loanEffect` below zero). Borrowed money draws no
  /// piece: it is in what is left.
  final double lent;

  /// Free to spend (floored when shown).
  final double free;

  /// Bills and set-asides beyond what is left; free then reads "… short"
  /// and draws nothing.
  final double shortfall;
  final bool billsAvailable;
  final String currency;

  /// Left in this budget (signed); null draws no bracket.
  final double? left;

  /// Running, ended or not started.
  final BudgetTrackMode mode;

  /// The words around the bracket's figure instead of "₹24,000 left in
  /// this budget" (an ended or not-started track: "₹900 under at the
  /// close", "₹13,000 free to spend from 31 Dec"), given the figure.
  final String Function(String amount)? words;

  /// The whole track as one image for screen readers, instead of the
  /// running track's label.
  final String? semanticsLabel;

  /// A draft not saved yet (the budget form): on a [BudgetTrackMode.future]
  /// track the free piece is outlined dashed in `brand` with one mark per
  /// day of the period between its days. Null draws no marks.
  final int? dayMarks;

  /// Draws itself in once, on its first layout: the pieces grow from the
  /// start of the row to their places (200 ms on [AppMotion.lineOut]), as
  /// when a budget's page opens on a period that has ended. Not with
  /// reduced motion.
  final bool drawIn;

  const BudgetTrack({
    super.key,
    required this.budget,
    required this.spent,
    required this.bills,
    this.payBack = 0,
    required this.kept,
    required this.savings,
    this.lent = 0,
    required this.free,
    required this.billsAvailable,
    required this.currency,
    this.shortfall = 0,
    this.left,
    this.mode = BudgetTrackMode.running,
    this.words,
    this.semanticsLabel,
    this.dayMarks,
    this.drawIn = false,
  });

  /// Narrowest a piece is drawn.
  static const double minPiece = 6;

  /// Narrowest an ended track's hatched piece is drawn, so its hatch reads.
  static const double minClosed = 10;

  /// The stroke's height.
  static const double stroke = 14;

  /// How far before the row's end the pieces stop: the buffer stop (5 dp
  /// wide) is centred there and ends at the row's edge.
  static const double stopInset = 2.5;

  /// The track's own height: shapes above, the stroke, the ring below it.
  static const double height = 34;

  /// Top of the stroke inside [height].
  static const double strokeTop = 16;

  /// The pieces for a row [width] wide: to scale against the larger of the
  /// budget and the pieces' sum, every drawn piece at least [minPiece] (the
  /// others give up the room in proportion), empty pieces left out.
  static List<BudgetTrackPiece> layout({
    required double width,
    required double budget,
    required double spent,
    required double bills,
    required double kept,
    required double savings,
    required double free,
    required bool billsAvailable,
    double lent = 0,
    double shortfall = 0,
    double minPiece = minPiece,
  }) {
    final values = <(BudgetPieceKind, double)>[
      (BudgetPieceKind.spent, spent),
      (BudgetPieceKind.lent, lent),
      (BudgetPieceKind.bill, billsAvailable ? bills : 0),
      (BudgetPieceKind.kept, kept),
      (BudgetPieceKind.save, savings),
      (BudgetPieceKind.free, shortfall > 0 ? 0 : free),
    ].where((p) => p.$2 > 0).toList();
    final length = math.max(0.0, width - stopInset);
    if (values.isEmpty || length <= 0) return const [];
    final sum = values.fold<double>(0, (s, p) => s + p.$2);
    final total = math.max(budget, sum);
    final widths = [for (final p in values) p.$2 / total * length];
    // Pieces drawn at the scale fill the budget's share of the row; the
    // free piece takes up any rounding left over (CSS flex: 1).
    if (budget >= sum && values.last.$1 == BudgetPieceKind.free) {
      final others = widths.sublist(0, widths.length - 1).fold(0.0, _add);
      widths[widths.length - 1] = length * (sum / total) - others;
    }
    if (minPiece * values.length >= length) {
      final each = length / values.length;
      for (var i = 0; i < widths.length; i++) {
        widths[i] = each;
      }
    } else {
      // Lift the narrow pieces to the minimum and take the room back from
      // the others in proportion, until none falls below it.
      final fixed = <int>{};
      final drawn = widths.fold(0.0, _add);
      while (true) {
        final small = [
          for (var i = 0; i < widths.length; i++)
            if (!fixed.contains(i) && widths[i] < minPiece) i,
        ];
        if (small.isEmpty) break;
        fixed.addAll(small);
        final room = drawn - minPiece * fixed.length;
        final rest = [
          for (var i = 0; i < values.length; i++)
            if (!fixed.contains(i)) values[i].$2,
        ].fold(0.0, _add);
        for (var i = 0; i < widths.length; i++) {
          widths[i] = fixed.contains(i)
              ? minPiece
              : (rest <= 0 ? 0 : values[i].$2 / rest * room);
        }
      }
    }
    final pieces = <BudgetTrackPiece>[];
    var x = 0.0;
    for (var i = 0; i < values.length; i++) {
      pieces.add(BudgetTrackPiece(values[i].$1, x, widths[i]));
      x += widths[i];
    }
    return pieces;
  }

  static double _add(double a, double b) => a + b;

  /// How long the track's change takes.
  static const Duration motion = Duration(milliseconds: 200);

  /// Where spending reached on [pieces]: the end of the spent piece.
  static double reachedOn(List<BudgetTrackPiece> pieces, double spent) =>
      spent <= 0
      ? 0.0
      : pieces
                .where((p) => p.kind == BudgetPieceKind.spent)
                .firstOrNull
                ?.right ??
            0.0;

  List<BudgetTrackPiece> _layout(double width) => layout(
    width: width,
    budget: budget,
    spent: spent,
    bills: bills,
    kept: kept,
    savings: savings,
    free: free,
    billsAvailable: billsAvailable,
    lent: lent,
    shortfall: shortfall,
    minPiece: mode == BudgetTrackMode.closed ? minClosed : minPiece,
  );

  /// Where the bracket starts on [pieces]: where spending reached, or the
  /// free piece's start on a budget that hasn't started.
  double _bracketStart(List<BudgetTrackPiece> pieces, double reached) =>
      mode == BudgetTrackMode.future
      ? pieces.where((p) => p.kind == BudgetPieceKind.free).firstOrNull?.left ??
            reached
      : reached;

  @override
  State<BudgetTrack> createState() => _BudgetTrackState();
}

/// Where the track's marks were when a change began.
class _TrackFrom {
  final List<BudgetTrackPiece> pieces;
  final double reached;

  /// The bracket's start (null: none) and the words' indent.
  final double? bracket;
  final double indent;

  const _TrackFrom(this.pieces, this.reached, this.bracket, this.indent);
}

class _BudgetTrackState extends State<BudgetTrack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: BudgetTrack.motion,
    value: 1,
  );

  /// The width last laid out at; null before the first layout.
  double? _width;
  _TrackFrom? _from;

  /// The words' indent at the last layout (measured there).
  double _indent = 0;

  double get _e => AppMotion.lineOut.transform(_c.value);

  @override
  void didUpdateWidget(BudgetTrack old) {
    super.didUpdateWidget(old);
    final width = _width;
    if (width == null) return;
    final before = old._layout(width);
    final after = widget._layout(width);
    final reachedBefore = BudgetTrack.reachedOn(before, old.spent);
    if (listEquals(before, after) &&
        reachedBefore == BudgetTrack.reachedOn(after, widget.spent) &&
        old.left == widget.left) {
      return;
    }
    if (AppMotion.isReduced(context)) {
      _from = null;
      _c.value = 1;
      return;
    }
    // Start from the marks as drawn now, so a change mid-move never jumps.
    final from = _from;
    final running = from != null && _c.isAnimating;
    final oldLeft = old.left;
    final bracketBefore = oldLeft == null || oldLeft < 0 ? null : reachedBefore;
    _from = _TrackFrom(
      running ? _lerpPieces(from.pieces, before, _e) : before,
      running ? _lerp(from.reached, reachedBefore, _e) : reachedBefore,
      running && from.bracket != null && bracketBefore != null
          ? _lerp(from.bracket!, bracketBefore, _e)
          : bracketBefore,
      running ? _lerp(from.indent, _indent, _e) : _indent,
    );
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// [to]'s pieces at [t] from [from], keyed by kind: a piece that stays
  /// slides and stretches, a new one grows from its left edge, one that
  /// has gone is left out.
  static List<BudgetTrackPiece> _lerpPieces(
    List<BudgetTrackPiece> from,
    List<BudgetTrackPiece> to,
    double t,
  ) {
    final before = {for (final p in from) p.kind: p};
    return [
      for (final p in to)
        if (before[p.kind] case final b?)
          BudgetTrackPiece(
            p.kind,
            _lerp(b.left, p.left, t),
            _lerp(b.width, p.width, t),
          )
        else
          BudgetTrackPiece(p.kind, p.left, p.width * t),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final widget = this.widget;
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final label =
        widget.semanticsLabel ??
        PlanCopy.trackLabel(
          budget: widget.budget,
          spent: widget.spent,
          bills: widget.bills - widget.payBack,
          payBack: widget.payBack,
          billsAvailable: widget.billsAvailable,
          kept: widget.kept,
          savings: widget.savings,
          lent: widget.lent,
          free: widget.free,
          shortfall: widget.shortfall,
          currency: widget.currency,
        );
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final first = _width == null;
        if (_width != width) {
          // A new width (rotation, first layout): no motion.
          _width = width;
          _from = null;
        }
        final pieces = widget._layout(width);
        if (first && widget.drawIn && !AppMotion.isReduced(context)) {
          // Every piece starts at the row's start, 0 wide, and grows out.
          _from = _TrackFrom(
            [for (final p in pieces) BudgetTrackPiece(p.kind, 0, 0)],
            0,
            null,
            _indent,
          );
          _c.value = 0;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _c.forward();
          });
        }
        final reached = BudgetTrack.reachedOn(pieces, widget.spent);
        final from = _from;
        final track = Semantics(
          image: true,
          label: CurrencyFormatter.forSpeech(label),
          excludeSemantics: true,
          // Its own layer: the track's motion repaints nothing else.
          child: RepaintBoundary(
            // Right to left in Arabic, spent first from the right, like the
            // line on Home (lib/l10n/README.md); it draws no glyphs, so it
            // flips whole.
            child: Transform.flip(
              flipX: Directionality.of(context) == TextDirection.rtl,
              child: CustomPaint(
                size: Size(width, BudgetTrack.height),
                painter: BudgetTrackPainter(
                  pieces: pieces,
                  reached: reached,
                  fromPieces: from?.pieces,
                  fromReached: from?.reached,
                  motion: _c,
                  line: context.line,
                  ground: theme.scaffoldBackgroundColor,
                  ink: ink,
                  muted: theme.colorScheme.onSurfaceVariant,
                  solidKept: theme.brightness == Brightness.light,
                  mode: widget.mode,
                  dayMarks: widget.dayMarks,
                ),
              ),
            ),
          ),
        );
        final remaining = widget.left;
        if (remaining == null) return track;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            track,
            RepaintBoundary(
              child: _Bracket(
                start: remaining < 0
                    ? null
                    : widget._bracketStart(pieces, reached),
                left: remaining,
                words: widget.words,
                currency: widget.currency,
                width: width,
                motion: _c,
                fromStart: from?.bracket,
                fromIndent: from?.indent,
                onIndent: (v) => _indent = v,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The bracket under the track from where spending reached to the end, and
/// the words under it ("₹24,000 left in this budget"), starting at the same
/// place unless they would run off the row.
class _Bracket extends StatelessWidget {
  /// Where the bracket starts; null when over the budget (no bracket).
  final double? start;
  final double left;

  /// The words around the figure instead of "… left in this budget".
  final String Function(String amount)? words;
  final String currency;
  final double width;

  /// The track's change: the bracket and the words slide (and the bracket
  /// stretches) from [fromStart] / [fromIndent] to where they are.
  final Animation<double> motion;
  final double? fromStart;
  final double? fromIndent;

  /// Tells the track where the words start, for the next change.
  final ValueChanged<double> onIndent;

  const _Bracket({
    required this.start,
    required this.left,
    this.words,
    required this.currency,
    required this.width,
    required this.motion,
    required this.fromStart,
    required this.fromIndent,
    required this.onIndent,
  });

  /// [child] moved from [dx] px away back into place as [motion] runs.
  Widget _flip(Widget child, {required double dx}) {
    if (dx.abs() < 0.01) return child;
    double e() => AppMotion.lineOut.transform(motion.value);
    return PaintShift(
      animation: motion,
      offset: (_) => Offset(dx * (1 - e()), 0),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final type = context.appTypography;
    final over = left < 0;
    final words = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 15,
      height: 1.3,
      color: ink,
    );
    final figure = AppTypography.figureAt(
      type.moneyBody,
      size: 17,
      weight: FontWeight.w800,
    ).copyWith(color: over ? context.line.over : ink);
    final around = PlanCopy.around(
      this.words ?? (over ? PlanCopy.overBudget : PlanCopy.leftInBudget),
    );
    final span = TextSpan(
      children: [
        if (around.before.isNotEmpty) TextSpan(text: around.before),
        TextSpan(text: LineCopy.amount(left.abs(), currency), style: figure),
        TextSpan(text: around.after),
      ],
      style: words,
    );
    final painter = TextPainter(
      text: span,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final textWidth = painter.width;
    painter.dispose();
    final from = start ?? 0;
    final indent = math.max(0.0, math.min(from, width - textWidth));
    onIndent(indent);
    final oldStart = fromStart;
    final oldIndent = fromIndent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (start != null)
          ExcludeSemantics(
            child: Padding(
              padding: EdgeInsetsDirectional.only(top: 2, start: from),
              child: oldStart != null && (oldStart - from).abs() >= 0.01
                  // Moving: drawn where it is each frame, so its sides
                  // keep their 2 dp instead of stretching.
                  ? CustomPaint(
                      size: Size(width - from, 10),
                      painter: _BracketPainter(
                        motion: motion,
                        dx: oldStart - from,
                        color: ink,
                        rtl: Directionality.of(context) == TextDirection.rtl,
                      ),
                    )
                  : Container(
                      height: 10,
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: ink, width: 2),
                          right: BorderSide(color: ink, width: 2),
                          bottom: BorderSide(color: ink, width: 2),
                        ),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(6),
                        ),
                      ),
                    ),
            ),
          ),
        Padding(
          padding: EdgeInsetsDirectional.only(top: 4, start: indent),
          child: _flip(
            dx: oldIndent == null ? 0 : oldIndent - indent,
            Text.rich(
              span,
              semanticsLabel: CurrencyFormatter.forSpeech(span.toPlainText()),
            ),
          ),
        ),
      ],
    );
  }
}

/// Paints the track; public so tests can read what is drawn mid-change.
@visibleForTesting
class BudgetTrackPainter extends CustomPainter {
  final List<BudgetTrackPiece> pieces;
  final double reached;

  /// Where the pieces and ring were when the change began; null at rest.
  final List<BudgetTrackPiece>? fromPieces;
  final double? fromReached;
  final Animation<double>? motion;
  final LineTokens line;
  final Color ground;
  final Color ink;
  final Color muted;
  final bool solidKept;
  final BudgetTrackMode mode;

  /// See [BudgetTrack.dayMarks].
  final int? dayMarks;

  BudgetTrackPainter({
    required this.pieces,
    required this.reached,
    this.fromPieces,
    this.fromReached,
    this.motion,
    required this.line,
    required this.ground,
    required this.ink,
    required this.muted,
    required this.solidKept,
    this.mode = BudgetTrackMode.running,
    this.dayMarks,
  }) : super(repaint: motion);

  double get _e {
    final m = motion;
    if (m == null || fromPieces == null) return 1;
    return AppMotion.lineOut.transform(m.value);
  }

  /// The pieces as drawn now.
  List<BudgetTrackPiece> get drawnPieces {
    final from = fromPieces;
    final e = _e;
    if (from == null || e >= 1) return pieces;
    return _BudgetTrackState._lerpPieces(from, pieces, e);
  }

  /// The ring's x as drawn now.
  double get drawnReached {
    final from = fromReached;
    final e = _e;
    if (from == null || e >= 1) return reached;
    return from + (reached - from) * e;
  }

  Color _fill(BudgetPieceKind kind) => switch (kind) {
    BudgetPieceKind.spent => line.spent,
    BudgetPieceKind.lent => line.raised,
    BudgetPieceKind.bill => line.bills,
    BudgetPieceKind.kept => line.kept,
    BudgetPieceKind.save => line.savings,
    BudgetPieceKind.free => line.brand,
  };

  MoneyShapeKind? _shape(BudgetPieceKind kind) => switch (kind) {
    BudgetPieceKind.lent => MoneyShapeKind.lent,
    BudgetPieceKind.bill => MoneyShapeKind.bill,
    BudgetPieceKind.kept => MoneyShapeKind.kept,
    BudgetPieceKind.save => MoneyShapeKind.save,
    _ => null,
  };

  @override
  void paint(Canvas canvas, Size size) {
    const top = BudgetTrack.strokeTop;
    const bottom = top + BudgetTrack.stroke;
    final end = size.width - BudgetTrack.stopInset;
    final pieces = drawnPieces;
    final reached = drawnReached;
    // A piece that has gone fades where it was while the rest close up.
    final from = fromPieces;
    final m = motion;
    if (from != null && m != null && m.value < 1) {
      final staying = {for (final p in this.pieces) p.kind};
      final fade = 1 - AppMotion.lineIn.transform(m.value);
      for (final p in from) {
        if (staying.contains(p.kind)) continue;
        final c = _fill(p.kind);
        canvas.drawRect(
          Rect.fromLTRB(p.left, top, p.right, bottom),
          Paint()..color = c.withValues(alpha: c.a * fade),
        );
      }
    }
    for (final (i, p) in pieces.indexed) {
      final rect = Rect.fromLTRB(p.left, top, p.right, bottom);
      if (p.kind == BudgetPieceKind.free && mode == BudgetTrackMode.unknown) {
        _paintUnknown(canvas, rect, first: i == 0);
        continue;
      }
      if (p.kind == BudgetPieceKind.free && mode != BudgetTrackMode.running) {
        _paintOpenFree(canvas, rect, first: i == 0);
        continue;
      }
      final paint = Paint()..color = _fill(p.kind);
      if (i == 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(7),
            bottomLeft: const Radius.circular(7),
          ),
          paint,
        );
      } else {
        canvas.drawRect(rect, paint);
      }
      if (p.kind == BudgetPieceKind.kept || p.kind == BudgetPieceKind.lent) {
        canvas.drawRect(
          rect.deflate(0.75),
          Paint()
            ..color = p.kind == BudgetPieceKind.lent ? ink : line.keptInk
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      final shape = _shape(p.kind);
      if (shape != null) {
        const s = 10.0;
        canvas.save();
        canvas.translate(p.left + p.width / 2 - s / 2, top - 15);
        MoneyShapePainter(
          kind: shape,
          line: line,
          ground: ground,
          ink: ink,
          muted: muted,
          solidKept: solidKept,
        ).paint(canvas, const Size.square(s));
        canvas.restore();
      }
    }
    // Notches: 2 dp cuts at every join, 2 dp past the stroke each side.
    final notch = Paint()..color = ground;
    for (final p in pieces.skip(1)) {
      canvas.drawRect(
        Rect.fromLTRB(p.left - 1, top - 2, p.left + 1, bottom + 2),
        notch,
      );
    }
    // The "here" ring where spending has reached; a closed or future
    // period has no "here".
    if (pieces.isNotEmpty && mode == BudgetTrackMode.running) {
      final c = Offset(reached, top + BudgetTrack.stroke / 2 + 1);
      canvas.drawCircle(c, 12, Paint()..color = ground);
      canvas.drawCircle(c, 10, Paint()..color = line.brand);
      canvas.drawCircle(c, 5, Paint()..color = ink);
    }
    // The buffer stop at the end of the budget: 5 × 22, a 2 dp halo.
    final stop = Rect.fromCenter(
      center: Offset(end, top + BudgetTrack.stroke / 2 + 2),
      width: 5,
      height: 22,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stop.inflate(2), const Radius.circular(3)),
      Paint()..color = ground,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stop, const Radius.circular(2)),
      Paint()..color = ink,
    );
  }

  /// The part of the budget whose split can't be worked out: the ground
  /// inside a solid 2 dp `track` outline, open at its start where it meets
  /// the piece before it (closed when it is the first).
  void _paintUnknown(Canvas canvas, Rect rect, {required bool first}) {
    final shape = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(first ? 7 : 0),
      bottomLeft: Radius.circular(first ? 7 : 0),
      topRight: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    canvas.drawRRect(shape, Paint()..color = ground);
    final edge = Paint()
      ..color = line.track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final inner = shape.deflate(1);
    if (first) {
      canvas.drawRRect(inner, edge);
      return;
    }
    // Top, end and bottom: the start stays open.
    final r = inner.trRadiusX;
    canvas.drawPath(
      Path()
        ..moveTo(inner.left, inner.top)
        ..lineTo(inner.right - r, inner.top)
        ..arcToPoint(
          Offset(inner.right, inner.top + r),
          radius: Radius.circular(r),
        )
        ..lineTo(inner.right, inner.bottom - r)
        ..arcToPoint(
          Offset(inner.right - r, inner.bottom),
          radius: Radius.circular(r),
        )
        ..lineTo(inner.left, inner.bottom),
      edge,
    );
  }

  /// What was left at the close (hatched in ink inside a 2 dp ink edge)
  /// or the free money of a period still to come (outlined dashed in
  /// `track`).
  void _paintOpenFree(Canvas canvas, Rect rect, {required bool first}) {
    final shape = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(first ? 7 : 0),
      bottomLeft: Radius.circular(first ? 7 : 0),
      topRight: const Radius.circular(3),
      bottomRight: const Radius.circular(3),
    );
    if (mode == BudgetTrackMode.closed) {
      canvas.drawRRect(shape, Paint()..color = line.raised);
      canvas.save();
      canvas.clipRRect(shape);
      final hatch = Paint()
        ..color = ink
        ..strokeWidth = 2;
      // 135° lines, 5 dp apart.
      for (var x = rect.left - rect.height; x < rect.right; x += 5) {
        canvas.drawLine(
          Offset(x, rect.bottom),
          Offset(x + rect.height, rect.top),
          hatch,
        );
      }
      canvas.restore();
      canvas.drawRRect(
        shape.deflate(1),
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      return;
    }
    canvas.drawRRect(shape, Paint()..color = ground);
    final days = dayMarks;
    final dash = Paint()
      ..color = days == null ? line.track : line.brand
      ..strokeWidth = 2;
    final inner = rect.deflate(1);
    void dashed(Offset a, Offset b) {
      final length = (b - a).distance;
      if (length <= 0) return;
      final dir = (b - a) / length;
      for (var d = 0.0; d < length; d += 7) {
        final e = math.min(d + 4, length);
        canvas.drawLine(a + dir * d, a + dir * e, dash);
      }
    }

    dashed(inner.topLeft, inner.topRight);
    dashed(inner.bottomLeft, inner.bottomRight);
    dashed(inner.topRight, inner.bottomRight);
    if (first) dashed(inner.topLeft, inner.bottomLeft);
    // One mark between each day, 2 × 6 dp, while they stay 3 dp apart;
    // they move with the piece.
    if (days != null && days > 1 && rect.width / days >= 3) {
      final mark = Paint()..color = line.brand;
      for (var i = 1; i < days; i++) {
        final x = rect.left + rect.width * i / days;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(x, rect.center.dy),
              width: 2,
              height: 6,
            ),
            const Radius.circular(1),
          ),
          mark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(BudgetTrackPainter old) =>
      old.mode != mode ||
      old.dayMarks != dayMarks ||
      !listEquals(old.pieces, pieces) ||
      old.reached != reached ||
      !identical(old.fromPieces, fromPieces) ||
      old.fromReached != fromReached ||
      old.motion != motion ||
      old.line != line ||
      old.ground != ground ||
      old.ink != ink;
}

/// One row of the track's key (spec §3.5 item 5): its shape, its name and
/// its figure (or a word: "Unavailable", "None", "Not set", "… short").
@immutable
class BudgetKeyEntry {
  final MoneyShapeKind shape;
  final String label;
  final String value;

  /// Names the row's key (`budgetKey_<id>`); the label by default.
  final String? id;

  /// The figure in `over` (free money that is short).
  final bool warn;
  final VoidCallback? onTap;

  /// A muted line under the label ("22 days left, today included").
  final String? sub;

  /// The value is a word, not a figure ("Not set", "Can’t be worked out"):
  /// muted at 600, and it may wrap.
  final bool quiet;

  const BudgetKeyEntry({
    required this.shape,
    required this.label,
    required this.value,
    this.id,
    this.warn = false,
    this.onTap,
    this.sub,
    this.quiet = false,
  });
}

/// The track's key: 48 dp rows between hairlines.
class BudgetKey extends StatelessWidget {
  final List<BudgetKeyEntry> entries;

  const BudgetKey({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final hair = context.line.hair;
    final type = context.appTypography;
    // At large text a word value drops under its label, so neither breaks
    // word by word.
    final stacked = MediaQuery.textScalerOf(context).scale(15) >= 15 * 1.5;
    Widget word(BudgetKeyEntry e, TextAlign align) => Text(
      e.value,
      textAlign: align,
      style: TextStyle(
        fontSize: 15,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: hair)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, e) in entries.indexed)
            DecoratedBox(
              key: Key('budgetKey_${e.id ?? e.label}'),
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: hair)),
              ),
              child: Semantics(
                button: e.onTap != null,
                label: CurrencyFormatter.forSpeech(
                  [
                    e.label,
                    e.value,
                    ?e.sub,
                  ].join(L10n.current.commonListSeparator),
                ),
                excludeSemantics: true,
                child: InkWell(
                  onTap: e.onTap,
                  highlightColor: context.line.raised,
                  splashFactory: NoSplash.splashFactory,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.touchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          MoneyShape(kind: e.shape, size: 16),
                          const SizedBox(width: 12),
                          Expanded(
                            // A word value gets the larger share, so
                            // "Can’t be worked out" stays on one line.
                            flex: e.quiet ? 2 : 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.label,
                                  style: TextStyle(fontSize: 15, color: ink),
                                ),
                                if (e.sub != null)
                                  Text(
                                    e.sub!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.35,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                if (e.quiet && stacked)
                                  word(e, TextAlign.start),
                              ],
                            ),
                          ),
                          if (e.quiet) ...[
                            if (!stacked) ...[
                              const SizedBox(width: 12),
                              // A word wraps instead of pushing the label
                              // off the row.
                              Flexible(
                                flex: 3,
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: word(e, TextAlign.end),
                                ),
                              ),
                            ],
                          ] else ...[
                            const SizedBox(width: 12),
                            // A changed figure cross-fades (160 ms,
                            // spec §5 demo 4).
                            FadeSwap(
                              swapKey: e.value,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                e.value,
                                style:
                                    AppTypography.figureAt(
                                      type.moneyBody,
                                      size: 15,
                                      weight: FontWeight.w700,
                                    ).copyWith(
                                      color: e.warn ? context.line.over : ink,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One cell per day of the period (spec §3.5 item 7): days gone in
/// `spent`, today in `brand` outlined 2 dp in `fg`, days to come in
/// `track`. Read as one image, "Day 9 of 30".
///
/// With labels (the spec) the strip says what it shows on itself, so it
/// needs no caption: [todayLabel] ("Today, day 9") above today's cell, a
/// 2 dp rule running down to it, and the period's two ends ([startLabel],
/// [endLabel]: "1 Dec", "30 Dec") under its ends. Today's label starts at
/// its cell, or ends there when it would run past the strip's end.
class BudgetDayCells extends StatelessWidget {
  final int totalDays;

  /// Today's place in the period, 1-based.
  final int day;

  final String? todayLabel;
  final String? startLabel;
  final String? endLabel;

  const BudgetDayCells({
    super.key,
    required this.totalDays,
    required this.day,
    this.todayLabel,
    this.startLabel,
    this.endLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final n = math.max(1, totalDays);
    final direction = Directionality.of(context);
    final todayStyle = LineType.meta.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.2,
      color: ink,
    );
    final endStyle = LineType.meta.copyWith(
      fontWeight: FontWeight.w600,
      color: muted,
    );
    return Semantics(
      image: true,
      label: PlanCopy.dayOf(day, totalDays),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, c) {
          // 3 dp apart while the cells stay wide enough to read; closer for
          // long periods, so a 90-day budget still fits the row.
          final gap = (c.maxWidth - 3 * (n - 1)) / n >= 4
              ? 3.0
              : (c.maxWidth - (n - 1)) / n >= 2
              ? 1.0
              : 0.0;
          final cells = SizedBox(
            height: 22,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < n; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: _DayCell(
                      key: Key('budgetDay_$i'),
                      color: i + 1 < day
                          ? line.spent
                          : i + 1 == day
                          ? line.brand
                          : line.track,
                      outline: i + 1 == day ? ink : null,
                      ground: theme.scaffoldBackgroundColor,
                    ),
                  ),
                ],
              ],
            ),
          );
          final today = todayLabel;
          final start = startLabel;
          final end = endLabel;
          if (today == null && start == null && end == null) return cells;

          Widget? todayRow;
          if (today != null && day >= 1 && day <= n) {
            final cell = (c.maxWidth - gap * (n - 1)) / n;
            final cellStart = (day - 1) * (cell + gap);
            final painter = TextPainter(
              text: TextSpan(
                text: today,
                style: DefaultTextStyle.of(context).style.merge(todayStyle),
              ),
              textDirection: direction,
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final width = painter.width + 8;
            final height = painter.height;
            painter.dispose();
            // Past the strip's end, it ends at today's cell instead, its
            // rule on the end side.
            final flip = cellStart + width > c.maxWidth;
            final ruleAt = flip ? cellStart + cell : cellStart;
            final words = Text(
              today,
              key: const Key('budgetDayTodayLabel'),
              style: todayStyle,
              maxLines: 1,
              softWrap: false,
            );
            todayRow = SizedBox(
              height: height + 6,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PositionedDirectional(
                    start: flip
                        ? math.max(0, ruleAt - width).toDouble()
                        : ruleAt,
                    top: 0,
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: flip ? 0 : 6,
                        end: flip ? 6 : 0,
                      ),
                      child: words,
                    ),
                  ),
                  PositionedDirectional(
                    start: flip ? ruleAt - 2 : ruleAt,
                    top: 3,
                    bottom: -6,
                    width: 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ink,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ?todayRow,
              if (todayRow != null) const SizedBox(height: 4),
              cells,
              if (start != null || end != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      if (start != null) Text(start, style: endStyle),
                      const Spacer(),
                      if (end != null) Text(end, style: endStyle),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final Color color;
  final Color? outline;
  final Color ground;

  const _DayCell({
    super.key,
    required this.color,
    required this.outline,
    required this.ground,
  });

  @override
  Widget build(BuildContext context) {
    final cell = DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    final ring = outline;
    if (ring == null) return cell;
    // Today: outlined 2 dp, 1 dp clear of the cell.
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        Positioned(
          left: -3,
          right: -3,
          top: -3,
          bottom: -3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ground,
              border: Border.all(color: ring, width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        cell,
      ],
    );
  }
}

/// The bracket mid-move: its start end travels [dx] dp back to the start
/// as [motion] runs; its far end stays. A 2 dp stroke with 6 dp bottom
/// corners, matching the bordered box it stands in for at rest.
class _BracketPainter extends CustomPainter {
  final Animation<double> motion;
  final double dx;
  final Color color;
  final bool rtl;

  _BracketPainter({
    required this.motion,
    required this.dx,
    required this.color,
    required this.rtl,
  }) : super(repaint: motion);

  @override
  void paint(Canvas canvas, Size size) {
    final e = AppMotion.lineOut.transform(motion.value);
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    // Stroke centre lines: 1 dp inside the box.
    final l = dx * (1 - e) + 1;
    final r = size.width - 1;
    final b = size.height - 1;
    const k = 5.0;
    if (r - l < 2 * k) return;
    final path = Path()
      ..moveTo(l, 0)
      ..lineTo(l, b - k)
      ..arcToPoint(
        Offset(l + k, b),
        radius: const Radius.circular(k),
        clockwise: false,
      )
      ..lineTo(r - k, b)
      ..arcToPoint(
        Offset(r, b - k),
        radius: const Radius.circular(k),
        clockwise: false,
      )
      ..lineTo(r, 0);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_BracketPainter old) =>
      old.dx != dx ||
      old.color != color ||
      old.rtl != rtl ||
      old.motion != motion;
}
