import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/splash/splash_timeline.dart';
import '../../../../core/splash/splash_wheel.dart';

/// Where Welcome's picture sits, in the painter's own coordinates.
@immutable
class WelcomeShareLayout {
  /// The wheel slot's top-left corner.
  final Offset slot;

  /// Today's bar's platform, as `DayBarPreview` draws it at rest.
  final Rect platform;

  const WelcomeShareLayout({required this.slot, required this.platform});
}

/// Welcome's picture (the spec, `design-artifacts/onboarding/HANDOVER.md`
/// §2.1 "Building it", with nits N3 and N4 of §5): the icon's wheel at rest
/// in its slot, and the day's piece of it moving into today's bar.
///
/// [q] runs 0 → 2. At 0 the share is out of the wheel as the icon draws it
/// (its rind and two segments). From 0 to 1 it travels clear of the wheel,
/// still turned to it, and from 1 to 2 it levels while it unrolls along a
/// curve into the bar's platform; at 2 it isn't drawn (the platform is).
/// Early in the travel the segmented share hands over to a solid one.
///
/// The moving share is one closed path with a fixed point count
/// ([_band]), so any two of its shapes interpolate.
class WelcomeSharePainter extends CustomPainter {
  /// Where the share is: 0 in the wheel, 2 in the bar.
  final Animation<double> q;

  /// Reads where the slot and the platform are now; null before layout.
  final WelcomeShareLayout? Function() layout;

  /// The rind (`raised`; `hair` in dark) and the segments and share
  /// (`brand`).
  final Color rind;
  final Color brand;

  WelcomeSharePainter({
    required this.q,
    required this.layout,
    required this.rind,
    required this.brand,
  }) : super(repaint: q);

  /// The wheel's span on screen, and so its pixels per icon unit.
  static const double span = 160;
  static const double unit = span / SplashWheel.span;

  /// The wheel and its pulled share, in icon units: its box's corner.
  static const Offset _box = Offset(186, 176);

  /// The slot: the 640 × 672 icon-unit box at [unit] px per unit.
  static const Size slotSize = Size(640 * unit, 672 * unit);

  /// Where the hand-over from the segmented share to the solid one starts
  /// and ends, in q: 15 % and 35 % of the arrival's move.
  static final double _handOverFrom = 2 * AppMotion.lineInOut.transform(0.15);
  static final double _handOverTo = 2 * AppMotion.lineInOut.transform(0.35);

  static double _rad(double deg) => deg * math.pi / 180;
  static Offset _dir(double deg) =>
      Offset(math.cos(_rad(deg)), math.sin(_rad(deg)));
  static double _lerp(double a, double b, double t) => a + (b - a) * t;
  static double _smooth(double t) => t * t * (3 - 2 * t);

  /// The share's angular span inside its gaps, in degrees.
  static final double _shareSpan =
      72 - 2 * math.asin(8 / SplashWheel.rind) * 180 / math.pi;

  /// The share's tip, set back from the centre by its gaps.
  static final double _tip = 8 / math.sin(_rad(36));

  /// The share as it sits in a wheel centred at [c]: its top edge's middle,
  /// turned 36°, bent to the rind, with a near-point tip.
  static _Shape _inWheel(Offset c) => _Shape(
    m: c + _dir(-54) * ((SplashWheel.rind + SplashTimeline.pull) * unit),
    a: _rad(36),
    l: SplashWheel.rind * unit * _rad(_shareSpan),
    d: (SplashWheel.rind - _tip) * unit,
    rr: 0,
    kap: 1 / (SplashWheel.rind * unit),
  );

  /// The geometry for one layout: the start, the end, the clear point and
  /// the curve's control.
  static _Route _route(WelcomeShareLayout l) {
    final c = l.slot + (SplashWheel.centre - _box) * unit;
    final a = _inWheel(c);
    final p = l.platform;
    final b = _Shape(
      m: Offset(p.left + p.width / 2, p.top),
      a: 0,
      l: p.width,
      d: p.height,
      rr: p.height / 2,
      kap: 0,
    );
    final clear = a.m + _dir(-54) * 26 + const Offset(34, 30);
    // N3: the control sits 140 px past the platform's middle (the spec's
    // 120, moved 20 further right).
    final control = Offset(b.m.dx + 140, clear.dy + 10);
    return _Route(a: a, b: b, clear: clear, control: control);
  }

  static Offset _quad(Offset p0, Offset p1, Offset p2, double t) =>
      p0 * ((1 - t) * (1 - t)) + p1 * (2 * (1 - t) * t) + p2 * (t * t);

  /// The share's shape at [q].
  static _Shape _shapeAt(_Route r, double q) {
    final a = r.a;
    if (q <= 1) {
      return _Shape(
        m: Offset.lerp(a.m, r.clear, q)!,
        a: a.a,
        l: a.l,
        d: a.d,
        rr: a.rr,
        kap: a.kap,
      );
    }
    final t = q - 1;
    final b = r.b;
    final l = _lerp(a.l, b.l, t);
    final m = _quad(r.clear, r.control, b.m, t);
    return _Shape(
      // The curve swings right of the bar's middle; cap the middle so the
      // band's far end never passes the bar's end (and the screen's edge).
      m: Offset(math.min(m.dx, b.m.dx + (b.l - l) / 2), m.dy),
      a: _lerp(a.a, 0, _smooth(t)),
      l: l,
      // N3: the depth reaches the bar's over the first half of the unroll,
      // so the share never shows as a thick arch over the wheel.
      d: _lerp(a.d, b.d, _smooth(math.min(1, 2 * t))),
      rr: _lerp(a.rr, b.rr, t),
      kap: _lerp(a.kap, b.kap, t),
    );
  }

  /// A band [l] long and [d] deep, its start end rounded by [rr], bent
  /// round a circle of curvature [kap] so its top edge is the outer arc.
  /// Origin: the top edge's middle; +y points into the band. 96 points
  /// whatever the shape (44 + 6 + 30 + 6 + 4 + 6).
  static List<Offset> _band(double l, double d, double rr, double kap) {
    final pts = <Offset>[];
    final x0 = -l / 2, x1 = l / 2;
    void seg(Offset a, Offset b, int n) {
      for (var i = 0; i < n; i++) {
        pts.add(Offset.lerp(a, b, i / n)!);
      }
    }

    void arc(double cx, double cy, double a0, double a1, int n) {
      for (var i = 0; i < n; i++) {
        final a = _rad(a0 + (a1 - a0) * i / n);
        pts.add(Offset(cx + rr * math.cos(a), cy + rr * math.sin(a)));
      }
    }

    seg(Offset(x0 + rr, 0), Offset(x1, 0), 44);
    seg(Offset(x1, 0), Offset(x1, d), 6);
    seg(Offset(x1, d), Offset(x0 + rr, d), 30);
    arc(x0 + rr, d - rr, 90, 180, 6);
    seg(Offset(x0, d - rr), Offset(x0, rr), 4);
    arc(x0 + rr, rr, 180, 270, 6);
    if (kap < 1e-6) return pts;
    final radius = 1 / kap;
    return [
      for (final p in pts)
        Offset(
          (radius - p.dy) * math.sin(p.dx * kap),
          radius - (radius - p.dy) * math.cos(p.dx * kap),
        ),
    ];
  }

  static Path _pathOf(_Shape s) {
    final c = math.cos(s.a), si = math.sin(s.a);
    final pts = _band(s.l, s.d, s.rr, s.kap);
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i];
      final x = s.m.dx + p.dx * c - p.dy * si;
      final y = s.m.dy + p.dx * si + p.dy * c;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  /// The solid share's path at [q] for [layout], for tests.
  @visibleForTesting
  static Path shareAt(WelcomeShareLayout layout, double q) =>
      _pathOf(_shapeAt(_route(layout), q));

  @override
  void paint(Canvas canvas, Size size) {
    final l = layout();
    if (l == null) return;
    final value = q.value.clamp(0.0, 2.0);
    final route = _route(l);
    final rindPaint = Paint()..color = rind;
    final brandPaint = Paint()..color = brand;

    // The wheel at rest, without its share.
    canvas
      ..save()
      ..translate(l.slot.dx - _box.dx * unit, l.slot.dy - _box.dy * unit)
      ..scale(unit)
      ..drawPath(SplashWheel.body, rindPaint);
    for (var i = 2; i < 10; i++) {
      canvas.drawPath(SplashWheel.pieceSegments[i], brandPaint);
    }

    final handOver = ((value - _handOverFrom) / (_handOverTo - _handOverFrom))
        .clamp(0.0, 1.0);

    // N4: the share as the icon draws it, out of the wheel, until the
    // solid share takes over; it travels with it.
    if (handOver < 1) {
      final travel = (route.clear - route.a.m) * math.min(value, 1) / unit;
      final pulled = SplashWheel.shareDirection * SplashTimeline.pull + travel;
      canvas
        ..translate(pulled.dx, pulled.dy)
        ..saveLayer(
          null,
          Paint()..color = Color.fromRGBO(0, 0, 0, 1 - handOver),
        )
        ..drawPath(SplashWheel.shareBack, rindPaint)
        ..drawPath(SplashWheel.pieceSegments[0], brandPaint)
        ..drawPath(SplashWheel.pieceSegments[1], brandPaint)
        ..restore();
    }
    canvas.restore();

    // The solid share, until the platform takes its place at q = 2.
    if (value < 2 && handOver > 0) {
      canvas.drawPath(
        _pathOf(_shapeAt(route, value)),
        Paint()..color = brand.withValues(alpha: brand.a * handOver),
      );
    }
  }

  @override
  bool shouldRepaint(WelcomeSharePainter old) =>
      old.q != q ||
      old.layout != layout ||
      old.rind != rind ||
      old.brand != brand;
}

@immutable
class _Shape {
  /// The top edge's middle, the turn, length, depth, start-end radius and
  /// curvature.
  final Offset m;
  final double a;
  final double l;
  final double d;
  final double rr;
  final double kap;

  const _Shape({
    required this.m,
    required this.a,
    required this.l,
    required this.d,
    required this.rr,
    required this.kap,
  });
}

@immutable
class _Route {
  final _Shape a;
  final _Shape b;
  final Offset clear;
  final Offset control;

  const _Route({
    required this.a,
    required this.b,
    required this.clear,
    required this.control,
  });
}
