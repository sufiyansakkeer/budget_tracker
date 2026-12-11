import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../constants/app_motion.dart';

/// The dock's one pill (spec §3: 56 × 30, radius 15, `raised`, a 3 dp
/// `brand` bar at its foot) as a span that can stretch between tabs.
///
/// [left] and [right] are its edges in the dock's slot row, in logical
/// pixels from the row's left. At rest the span is [width] wide.
@immutable
class GlideSpan {
  final double left;
  final double right;

  const GlideSpan(this.left, this.right);

  /// The pill's rest width and height.
  static const double width = 56;
  static const double height = 30;

  /// The furthest a tapped glide stretches (the pill plus 72 dp), so a long
  /// jump never becomes a slab across the dock.
  static const double maxStretch = 128;

  /// How far the leading edge runs past its mark before it settles.
  static const double overshoot = 3;

  /// The pill at rest on [center].
  factory GlideSpan.at(double center) =>
      GlideSpan(center - width / 2, center + width / 2);

  double get center => (left + right) / 2;

  /// The glide from [from] to [to] at [t] (0 → 1): the leading edge goes
  /// first (ease-out, there by 80 %) and runs [overshoot] past before it
  /// comes back; the trailing edge follows (ease-in-out). The span never
  /// grows past [maxStretch]: the trailing edge is pulled along instead.
  /// A glide that starts wider (from the back preview's reach) only
  /// narrows from there.
  static GlideSpan lerp(GlideSpan from, GlideSpan to, double t) {
    final toRight = to.center >= from.center;
    final limit = math.max(maxStretch, from.right - from.left);
    final lead = AppMotion.lineOut.transform(math.min(1, t / 0.8));
    final trail = AppMotion.lineInOut.transform(t.clamp(0.0, 1.0));
    final bump = t > 0.5 ? overshoot * math.sin(math.pi * (t - 0.5) / 0.5) : 0;
    double l, r;
    if (toRight) {
      r = from.right + (to.right - from.right) * lead + bump;
      l = from.left + (to.left - from.left) * trail;
      if (r - l > limit) l = r - limit;
    } else {
      l = from.left + (to.left - from.left) * lead - bump;
      r = from.right + (to.right - from.right) * trail;
      if (r - l > limit) r = l + limit;
    }
    return GlideSpan(l, r);
  }

  /// The pill's height over a glide: thinner while stretched, a squash as
  /// it lands, then rest (1 → 0.86 → 1.06 → 1). The bar keeps its place;
  /// only the fill changes height, from the foot.
  static double squashAt(double t) {
    const keys = [(0.0, 1.0), (0.45, 0.86), (0.82, 1.06), (1.0, 1.0)];
    for (var i = 1; i < keys.length; i++) {
      final (t1, v1) = keys[i];
      if (t <= t1) {
        final (t0, v0) = keys[i - 1];
        final local = AppMotion.lineOut.transform((t - t0) / (t1 - t0));
        return v0 + (v1 - v0) * local;
      }
    }
    return 1;
  }

  @override
  bool operator ==(Object other) =>
      other is GlideSpan && other.left == left && other.right == right;

  @override
  int get hashCode => Object.hash(left, right);

  @override
  String toString() =>
      'GlideSpan(${left.toStringAsFixed(1)}, ${right.toStringAsFixed(1)})';
}

/// Paints the pill: the `raised` fill as a rounded rect from the span's
/// left to its right, [squash] tall from the foot, with a 1 dp [border]
/// (dark has no shadows) and the 3 dp [bar] at the foot, clipped to the
/// pill's full-height shape so its ends follow the curve as before.
class GlidePainter extends CustomPainter {
  final GlideSpan span;
  final double squash;
  final double top;
  final Color fill;
  final Color bar;
  final Color? border;

  const GlidePainter({
    required this.span,
    required this.squash,
    required this.top,
    required this.fill,
    required this.bar,
    this.border,
  });

  static const double barHeight = 3;
  static const Radius radius = Radius.circular(GlideSpan.height / 2);

  @override
  void paint(Canvas canvas, Size size) {
    final full = Rect.fromLTRB(
      span.left,
      top,
      span.right,
      top + GlideSpan.height,
    );
    final h = GlideSpan.height * squash;
    final body = Rect.fromLTRB(
      full.left,
      full.bottom - h,
      full.right,
      full.bottom,
    );
    final bodyShape = RRect.fromRectAndRadius(
      body,
      Radius.circular(math.min(radius.x, h / 2)),
    );
    canvas.drawRRect(bodyShape, Paint()..color = fill);
    // The border goes under the bar, as the old DecoratedBox's did.
    if (border case final color?) {
      canvas.drawRRect(
        bodyShape.deflate(0.5),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(full, radius));
    canvas.drawRect(
      Rect.fromLTRB(
        full.left,
        full.bottom - barHeight,
        full.right,
        full.bottom,
      ),
      Paint()..color = bar,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(GlidePainter old) =>
      old.span != span ||
      old.squash != squash ||
      old.top != top ||
      old.fill != fill ||
      old.bar != bar ||
      old.border != border;
}
