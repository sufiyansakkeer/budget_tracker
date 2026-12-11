import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../constants/app_motion.dart';

/// A tab icon's own short moment as the tab becomes current, read from
/// [t] (0 → 1 over [duration]; at 1 it is the plain icon).
///
/// * Today (`route`): a `brand` dot runs the route from start to end.
/// * Activity (`list`): the three rows come in from the start, 25 ms apart.
/// * Reports (`chart`): the line draws from the start.
/// * Plan (`map`): the map's three panels unfold, 25 ms apart.
///
/// Each part waits 20 ms and the whole takes [duration], inside the
/// 200 ms the dock's frequent motion is allowed. Transform, opacity and
/// clip only; the glyph is the app's own icon, cut into bands.
class NavIconMoment extends StatelessWidget {
  final String id;
  final Widget icon;
  final double t;
  final double size;
  final Color dot;

  const NavIconMoment({
    super.key,
    required this.id,
    required this.icon,
    required this.t,
    required this.size,
    required this.dot,
  });

  static const Duration duration = Duration(milliseconds: 190);
  static const double _ms = 190;

  /// The route icon's centre line, in its 24-unit box (traced over
  /// `Icons.route_outlined`).
  static final Path routeLine = Path()
    ..moveTo(6, 6)
    ..lineTo(6, 17)
    ..cubicTo(6, 19.2, 7.6, 20, 9, 20)
    ..cubicTo(10.4, 20, 12, 19.2, 12, 17)
    ..lineTo(12, 7)
    ..cubicTo(12, 4.8, 13.6, 4, 15, 4)
    ..cubicTo(16.4, 4, 18, 4.8, 18, 7)
    ..lineTo(18, 18);

  /// Progress of a part that starts at [start] ms and lasts [length] ms.
  double _part(double start, double length) =>
      ((t * _ms - start) / length).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    if (t >= 1) return icon;
    final scale = size / 24;
    Widget band(Rect r24, Widget Function(Widget) wrap) => ClipRect(
      clipper: _BandClipper(
        Rect.fromLTRB(
          r24.left * scale,
          r24.top * scale,
          r24.right * scale,
          r24.bottom * scale,
        ),
      ),
      child: wrap(icon),
    );
    final Widget body = switch (id) {
      'today' => Stack(
        clipBehavior: Clip.none,
        children: [
          icon,
          Positioned.fill(
            child: CustomPaint(
              painter: _RouteDotPainter(
                u: _part(20, 170),
                scale: scale,
                color: dot,
              ),
            ),
          ),
        ],
      ),
      'activity' => Stack(
        children: [
          for (final (k, r) in const [
            Rect.fromLTRB(0, 0, 24, 9),
            Rect.fromLTRB(0, 9, 24, 15),
            Rect.fromLTRB(0, 15, 24, 24),
          ].indexed)
            band(r, (child) {
              final e = AppMotion.lineOut.transform(_part(20 + 25.0 * k, 110));
              return Opacity(
                opacity: e,
                child: Transform.translate(
                  offset: Offset(-6 * scale * (1 - e), 0),
                  child: child,
                ),
              );
            }),
        ],
      ),
      'reports' => band(
        Rect.fromLTRB(
          0,
          0,
          24 * AppMotion.lineOut.transform(_part(20, 160)),
          24,
        ),
        (child) => child,
      ),
      'plan' => Stack(
        children: [
          for (final (k, r) in const [
            Rect.fromLTRB(0, 0, 9, 24),
            Rect.fromLTRB(9, 0, 15, 24),
            Rect.fromLTRB(15, 0, 24, 24),
          ].indexed)
            band(r, (child) {
              final u = _part(20 + 25.0 * k, 110);
              // 0.2 → 1.06 at 75 % → 1: the panel unfolds and settles.
              final sx = u < 0.75
                  ? 0.2 + 0.86 * AppMotion.lineOut.transform(u / 0.75)
                  : 1.06 - 0.06 * ((u - 0.75) / 0.25);
              return Transform(
                alignment: Alignment(-1 + 2 * r.left / 24, 0),
                transform: Matrix4.diagonal3Values(sx, 1, 1),
                child: child,
              );
            }),
        ],
      ),
      _ => icon,
    };
    return SizedBox.square(dimension: size, child: body);
  }
}

class _BandClipper extends CustomClipper<Rect> {
  final Rect rect;

  const _BandClipper(this.rect);

  @override
  Rect getClip(Size size) => rect;

  @override
  bool shouldReclip(_BandClipper old) => old.rect != rect;
}

class _RouteDotPainter extends CustomPainter {
  final double u;
  final double scale;
  final Color color;

  const _RouteDotPainter({
    required this.u,
    required this.scale,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (u <= 0 || u >= 1) return;
    final metric = NavIconMoment.routeLine.computeMetrics().first;
    final at = metric.getTangentForOffset(
      metric.length * AppMotion.lineInOut.transform(u),
    );
    if (at == null) return;
    final opacity = u < 0.1
        ? u * 10
        : u > 0.85
        ? (1 - u) / 0.15
        : 1.0;
    canvas.drawCircle(
      at.position * scale,
      2.4 * scale,
      Paint()..color = color.withValues(alpha: color.a * math.min(1, opacity)),
    );
  }

  @override
  bool shouldRepaint(_RouteDotPainter old) =>
      old.u != u || old.scale != scale || old.color != color;
}
