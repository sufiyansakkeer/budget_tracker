import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/line_tokens.dart';

/// The mini platform's geometry (spec §3.4): 80 × 14; that day's amount is
/// 64 dp to a 3 × 14 `fg` end mark at x 63; spent in `spent` (8 dp tall),
/// the rest in `brand`, an overrun in `over` from x 68, at the same scale
/// but never wider than 28 dp.
class MiniPlatformGeometry {
  static const double width = 80;
  static const double height = 14;
  static const double amount = 64;
  static const double endX = 63;
  static const double overStart = 68;
  static const double maxOver = 28;

  final double spent;
  final double rest;
  final double over;

  const MiniPlatformGeometry._(this.spent, this.rest, this.over);

  factory MiniPlatformGeometry.of({
    required double spent,
    required double target,
  }) {
    if (target <= 0) {
      return MiniPlatformGeometry._(0, 0, spent > 0 ? maxOver : 0);
    }
    final k = amount / target;
    final w = spent >= target ? amount : spent * k;
    final o = math.max(0.0, spent - target) * k;
    return MiniPlatformGeometry._(w, amount - w, math.min(o, maxOver));
  }
}

/// A day as a small platform: that day's amount to its buffer stop, what
/// was spent in `spent`, what was left in `brand`, an overrun past the
/// stop in `over`. Decorative: the row's words say the same.
class MiniPlatform extends StatelessWidget {
  final double spent;
  final double target;

  const MiniPlatform({super.key, required this.spent, required this.target});

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final platform = CustomPaint(
      painter: _MiniPlatformPainter(
        geometry: MiniPlatformGeometry.of(spent: spent, target: target),
        spent: line.spent,
        rest: line.brand,
        over: line.over,
        end: Theme.of(context).colorScheme.onSurface,
      ),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: MiniPlatformGeometry.width,
        height: MiniPlatformGeometry.height,
        // It fills from the start side: mirrored right to left (a shape,
        // no glyphs).
        child: Directionality.of(context) == TextDirection.rtl
            ? Transform.flip(flipX: true, child: platform)
            : platform,
      ),
    );
  }
}

class _MiniPlatformPainter extends CustomPainter {
  final MiniPlatformGeometry geometry;
  final Color spent;
  final Color rest;
  final Color over;
  final Color end;

  const _MiniPlatformPainter({
    required this.geometry,
    required this.spent,
    required this.rest,
    required this.over,
    required this.end,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const top = 3.0;
    const bar = 8.0;
    const r = Radius.circular(4);
    if (geometry.rest > 0) {
      canvas.drawRect(
        Rect.fromLTWH(geometry.spent, top, geometry.rest, bar),
        Paint()..color = rest,
      );
    }
    if (geometry.spent > 0) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(0, top, geometry.spent, bar),
          topLeft: r,
          bottomLeft: r,
        ),
        Paint()..color = spent,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(
          MiniPlatformGeometry.endX,
          0,
          3,
          MiniPlatformGeometry.height,
        ),
        const Radius.circular(1),
      ),
      Paint()..color = end,
    );
    if (geometry.over > 0) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            MiniPlatformGeometry.overStart,
            top,
            geometry.over,
            bar,
          ),
          topRight: r,
          bottomRight: r,
        ),
        Paint()..color = over,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniPlatformPainter old) =>
      old.geometry.spent != geometry.spent ||
      old.geometry.rest != geometry.rest ||
      old.geometry.over != geometry.over ||
      old.spent != spent ||
      old.rest != rest ||
      old.over != over ||
      old.end != end;
}
