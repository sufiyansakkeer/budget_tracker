import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/theme/line_tokens.dart';

/// What a day's marker on Activity's day line says (spec §3.3 item 4).
enum DayMarkerKind {
  /// Today: a 28 dp `fg` disc in a 7 dp `brand` ring.
  today,

  /// A past day that stayed within its amount: a 22 dp `spent` disc.
  under,

  /// A past day over its amount: a 22 dp `bg` disc in a 3 dp `over` ring,
  /// crossed.
  over,

  /// A day with no amount to compare (a combined view): a `spent` disc.
  plain,

  /// Nothing to show (filters match nothing): a dashed `track` ring.
  none,
}

/// One day's marker on the day line, centred on the line. A 4 dp ring of
/// the ground around it cuts the line, like the mockup's box-shadow.
///
/// Decorative: the header's words say the same ("over", "under", "left").
class DayMarker extends StatelessWidget {
  final DayMarkerKind kind;

  const DayMarker({super.key, required this.kind});

  /// The marker's diameter.
  double get size => kind == DayMarkerKind.today ? 28 : 22;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _DayMarkerPainter(
            kind: kind,
            line: context.line,
            ground: theme.scaffoldBackgroundColor,
            ink: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _DayMarkerPainter extends CustomPainter {
  final DayMarkerKind kind;
  final LineTokens line;
  final Color ground;
  final Color ink;

  const _DayMarkerPainter({
    required this.kind,
    required this.line,
    required this.ground,
    required this.ink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    Paint fill(Color color) => Paint()..color = color;
    Paint stroke(Color color, double w) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;

    // The ground's 4 dp halo, so the line stops short of the marker.
    if (kind != DayMarkerKind.none) {
      canvas.drawCircle(c, r + 4, fill(ground));
    }
    switch (kind) {
      case DayMarkerKind.today:
        canvas.drawCircle(c, r, fill(line.brand));
        canvas.drawCircle(c, r - 7, fill(ink));
      case DayMarkerKind.under:
      case DayMarkerKind.plain:
        canvas.drawCircle(c, r, fill(line.spent));
      case DayMarkerKind.over:
        canvas.drawCircle(c, r, fill(ground));
        canvas.drawCircle(c, r - 1.5, stroke(line.over, 3));
        // The X: two 9 × 2 dp bars at ±45°.
        final bar = fill(line.over);
        for (final a in [math.pi / 4, -math.pi / 4]) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(a);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: 9, height: 2),
              const Radius.circular(1),
            ),
            bar,
          );
          canvas.restore();
        }
      case DayMarkerKind.none:
        canvas.drawCircle(c, r, fill(ground));
        final ring = Path()
          ..addOval(Rect.fromCircle(center: c, radius: r - 1.5));
        final paint = stroke(line.track, 3);
        for (final metric in ring.computeMetrics()) {
          // Eight dashes with equal gaps.
          final step = metric.length / 16;
          for (var d = 0.0; d < metric.length; d += step * 2) {
            canvas.drawPath(metric.extractPath(d, d + step), paint);
          }
        }
    }
  }

  @override
  bool shouldRepaint(_DayMarkerPainter old) =>
      old.kind != kind ||
      old.line != line ||
      old.ground != ground ||
      old.ink != ink;
}
