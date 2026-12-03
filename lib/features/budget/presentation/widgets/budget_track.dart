import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../plan/presentation/plan_copy.dart';

/// The kinds of money on the budget track, in their order on it.
enum BudgetPieceKind { spent, bill, kept, save, free }

/// One piece of the budget track: where it starts and how wide it is.
@immutable
class BudgetTrackPiece {
  final BudgetPieceKind kind;
  final double left;
  final double width;

  const BudgetTrackPiece(this.kind, this.left, this.width);

  double get right => left + width;
}

/// The whole budget in the platform grammar (C4 spec §3.5 item 3): one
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
class BudgetTrack extends StatelessWidget {
  final double budget;
  final double spent;
  final double bills;
  final double kept;
  final double savings;

  /// Free to spend (floored when shown).
  final double free;

  /// Bills and set-asides beyond what is left; free then reads "… short"
  /// and draws nothing.
  final double shortfall;
  final bool billsAvailable;
  final String currency;

  /// Left in this budget (signed); null draws no bracket.
  final double? left;

  const BudgetTrack({
    super.key,
    required this.budget,
    required this.spent,
    required this.bills,
    required this.kept,
    required this.savings,
    required this.free,
    required this.billsAvailable,
    required this.currency,
    this.shortfall = 0,
    this.left,
  });

  /// Narrowest a piece is drawn.
  static const double minPiece = 6;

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
    double shortfall = 0,
  }) {
    final values = <(BudgetPieceKind, double)>[
      (BudgetPieceKind.spent, spent),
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

  List<BudgetTrackPiece> _layout(double width) => layout(
    width: width,
    budget: budget,
    spent: spent,
    bills: bills,
    kept: kept,
    savings: savings,
    free: free,
    billsAvailable: billsAvailable,
    shortfall: shortfall,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final label = PlanCopy.trackLabel(
      budget: budget,
      spent: spent,
      bills: bills,
      billsAvailable: billsAvailable,
      kept: kept,
      savings: savings,
      free: free,
      shortfall: shortfall,
      currency: currency,
    );
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final pieces = _layout(width);
        final reached = spent <= 0
            ? 0.0
            : pieces
                      .where((p) => p.kind == BudgetPieceKind.spent)
                      .firstOrNull
                      ?.right ??
                  0.0;
        final track = Semantics(
          image: true,
          label: CurrencyFormatter.forSpeech(label),
          excludeSemantics: true,
          child: CustomPaint(
            size: Size(width, height),
            painter: _BudgetTrackPainter(
              pieces: pieces,
              reached: reached,
              line: context.line,
              ground: theme.scaffoldBackgroundColor,
              ink: ink,
              muted: theme.colorScheme.onSurfaceVariant,
              solidKept: theme.brightness == Brightness.light,
            ),
          ),
        );
        final remaining = left;
        if (remaining == null) return track;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            track,
            _Bracket(
              start: remaining < 0 ? null : reached,
              left: remaining,
              currency: currency,
              width: width,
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
  final String currency;
  final double width;

  const _Bracket({
    required this.start,
    required this.left,
    required this.currency,
    required this.width,
  });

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
    final span = TextSpan(
      children: [
        TextSpan(text: LineCopy.amount(left.abs(), currency), style: figure),
        TextSpan(text: over ? PlanCopy.overBudget : PlanCopy.leftInBudget),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (start != null)
          ExcludeSemantics(
            child: Padding(
              padding: EdgeInsetsDirectional.only(top: 2, start: from),
              child: Container(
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
          child: Text.rich(
            span,
            semanticsLabel: CurrencyFormatter.forSpeech(span.toPlainText()),
          ),
        ),
      ],
    );
  }
}

class _BudgetTrackPainter extends CustomPainter {
  final List<BudgetTrackPiece> pieces;
  final double reached;
  final LineTokens line;
  final Color ground;
  final Color ink;
  final Color muted;
  final bool solidKept;

  const _BudgetTrackPainter({
    required this.pieces,
    required this.reached,
    required this.line,
    required this.ground,
    required this.ink,
    required this.muted,
    required this.solidKept,
  });

  Color _fill(BudgetPieceKind kind) => switch (kind) {
    BudgetPieceKind.spent => line.spent,
    BudgetPieceKind.bill => line.bills,
    BudgetPieceKind.kept => line.kept,
    BudgetPieceKind.save => line.savings,
    BudgetPieceKind.free => line.brand,
  };

  MoneyShapeKind? _shape(BudgetPieceKind kind) => switch (kind) {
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
    for (final (i, p) in pieces.indexed) {
      final rect = Rect.fromLTRB(p.left, top, p.right, bottom);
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
      if (p.kind == BudgetPieceKind.kept) {
        canvas.drawRect(
          rect.deflate(0.75),
          Paint()
            ..color = line.keptInk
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
    // The "here" ring where spending has reached.
    if (pieces.isNotEmpty) {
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

  @override
  bool shouldRepaint(_BudgetTrackPainter old) =>
      old.pieces != pieces ||
      old.reached != reached ||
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

  const BudgetKeyEntry({
    required this.shape,
    required this.label,
    required this.value,
    this.id,
    this.warn = false,
    this.onTap,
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
                label: CurrencyFormatter.forSpeech('${e.label}, ${e.value}'),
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
                            child: Text(
                              e.label,
                              style: TextStyle(fontSize: 15, color: ink),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            e.value,
                            style: AppTypography.figureAt(
                              type.moneyBody,
                              size: 15,
                              weight: FontWeight.w700,
                            ).copyWith(color: e.warn ? context.line.over : ink),
                          ),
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
class BudgetDayCells extends StatelessWidget {
  final int totalDays;

  /// Today's place in the period, 1-based.
  final int day;

  const BudgetDayCells({super.key, required this.totalDays, required this.day});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final n = math.max(1, totalDays);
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
          return SizedBox(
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
