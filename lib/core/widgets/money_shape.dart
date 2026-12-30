import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/line_tokens.dart';

/// The kinds of money the app draws, each with a shape as well as a colour
/// (docs/design/design-spec.md §1.5), so no state is told by colour alone.
enum MoneyShapeKind {
  /// Free / today: a ring in `brand` on the ground.
  day,

  /// A bill, set aside: a `bills` square.
  bill,

  /// Borrowed money to pay back, set aside: a hollow `bills` square.
  payBack,

  /// Money lent, borrowed or paid back: out of the budget or into it, never
  /// spent. A hollow `fg` square.
  lent,

  /// A pay-later tab, already counted: a thinner `muted` ring.
  tab,

  /// A branch not linked to the budget: a dashed `muted` square.
  branch,

  /// Kept aside: an amber diamond.
  kept,

  /// A savings goal: a thick `savings` ring.
  save,

  /// Spent: a filled `spent` circle.
  spent,

  /// Over: an `over` ring crossed by an X.
  over,

  /// The end of the period: an upright `fg` bar.
  end,

  /// A figure that can't be worked out: a short stretch of track outlined
  /// 2 dp in `track`, like the outlined part of the line. Not a money
  /// shape, so it never reads as an amount.
  unknown,
}

/// One money shape, [size] dp square (the spec's 16 px list key by
/// default). Every stroke scales with [size].
///
/// Decorative: the word beside it carries the meaning, so the shape is
/// excluded from semantics.
class MoneyShape extends StatelessWidget {
  final MoneyShapeKind kind;
  final double size;

  const MoneyShape({super.key, required this.kind, this.size = 16});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = LineTokens.of(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: MoneyShapePainter(
            kind: kind,
            line: line,
            ground: theme.scaffoldBackgroundColor,
            ink: theme.colorScheme.onSurface,
            muted: theme.colorScheme.onSurfaceVariant,
            solidKept: theme.brightness == Brightness.light,
          ),
        ),
      ),
    );
  }
}

/// Paints a [MoneyShapeKind] into its box. Geometry is the spec's, written
/// for the shape's nominal box (20 px for [MoneyShapeKind.day], 16 px for
/// the rest) and scaled to the size it is given.
class MoneyShapePainter extends CustomPainter {
  final MoneyShapeKind kind;
  final LineTokens line;

  /// The screen ground (`bg`): the fill inside rings.
  final Color ground;

  /// Primary text (`fg`): the end bar.
  final Color ink;

  /// Secondary text (`muted`): the tab ring and the dashed branch.
  final Color muted;

  /// Light fills the kept diamond with kept-ink; dark draws kept with a
  /// kept-ink inset.
  final bool solidKept;

  const MoneyShapePainter({
    required this.kind,
    required this.line,
    required this.ground,
    required this.ink,
    required this.muted,
    required this.solidKept,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final center = size.center(Offset.zero);
    // Scale from the spec's nominal box to this one.
    final nominal = kind == MoneyShapeKind.day ? 20.0 : 16.0;
    final k = side / nominal;

    Paint fill(Color c) => Paint()
      ..color = c
      ..isAntiAlias = true;
    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * k
      ..isAntiAlias = true;

    // A ring whose border sits inside the box, like a CSS border.
    void ring(Color color, double border) {
      final radius = side / 2;
      canvas.drawCircle(center, radius, fill(ground));
      canvas.drawCircle(center, radius - border * k / 2, stroke(color, border));
    }

    final box = Rect.fromCenter(center: center, width: side, height: side);

    switch (kind) {
      case MoneyShapeKind.day:
        ring(line.brand, 4);
      case MoneyShapeKind.bill:
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, Radius.circular(3 * k)),
          fill(line.bills),
        );
      case MoneyShapeKind.payBack || MoneyShapeKind.lent:
        final edge = RRect.fromRectAndRadius(
          box.deflate(2 * k),
          Radius.circular(1.5 * k),
        );
        canvas.drawRRect(edge, fill(ground));
        canvas.drawRRect(
          edge,
          stroke(kind == MoneyShapeKind.lent ? ink : line.bills, 4),
        );
      case MoneyShapeKind.tab:
        ring(muted, 3);
      case MoneyShapeKind.branch:
        final inset = box.deflate(1 * k);
        final rrect = RRect.fromRectAndRadius(inset, Radius.circular(3 * k));
        canvas.drawRRect(rrect, fill(ground));
        _dashed(canvas, Path()..addRRect(rrect), stroke(muted, 2), 3 * k);
      case MoneyShapeKind.kept:
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(math.pi / 4);
        canvas.scale(0.82);
        final diamond = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          Radius.circular(2 * k),
        );
        if (solidKept) {
          canvas.drawRRect(diamond, fill(line.keptInk));
        } else {
          canvas.drawRRect(diamond, fill(line.kept));
          canvas.drawRRect(diamond.deflate(1 * k), stroke(line.keptInk, 2));
        }
        canvas.restore();
      case MoneyShapeKind.save:
        ring(line.savings, 5);
      case MoneyShapeKind.spent:
        canvas.drawCircle(center, side / 2, fill(line.spent));
      case MoneyShapeKind.over:
        ring(line.over, 2.5);
        final bar = fill(line.over);
        for (final angle in [math.pi / 4, -math.pi / 4]) {
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(angle);
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: 8 * k, height: 2 * k),
            bar,
          );
          canvas.restore();
        }
      case MoneyShapeKind.end:
        // The list key: a 4 × 14 bar.
        canvas.drawRect(
          Rect.fromCenter(center: center, width: 4 * k, height: 14 * k),
          fill(ink),
        );
      case MoneyShapeKind.unknown:
        // 16 × 8, the border inside the box.
        final stretch = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center,
            width: side - 2 * k,
            height: 8 * k - 2 * k,
          ),
          Radius.circular(3 * k),
        );
        canvas.drawRRect(stretch, fill(ground));
        canvas.drawRRect(stretch, stroke(line.track, 2));
    }
  }

  /// Strokes [path] in dashes of [dash] with equal gaps.
  static void _dashed(Canvas canvas, Path path, Paint paint, double dash) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + dash;
      }
    }
  }

  @override
  bool shouldRepaint(MoneyShapePainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.line != line ||
      oldDelegate.ground != ground ||
      oldDelegate.ink != ink ||
      oldDelegate.muted != muted ||
      oldDelegate.solidKept != solidKept;
}
