import 'dart:math' as math;
import 'dart:ui' show Brightness;

import 'package:flutter/rendering.dart';

import 'splash_timeline.dart';

/// The launch frame's colours. The native launch screens use the same
/// values (android/app/src/main/res/values*/splash_colors.xml, the iOS
/// LaunchBackground colour and LaunchImage), and the launcher icons'
/// art. They follow the system's light or dark mode, as the native
/// launch screen does, not the app's own theme setting.
class SplashColors {
  final Color page;
  final Color disc;
  final Color cream;
  final Color segment;
  final Color share;

  const SplashColors._({
    required this.page,
    required this.disc,
    required this.cream,
    required this.segment,
    required this.share,
  });

  static const SplashColors light = SplashColors._(
    page: Color(0xFFF4F5F9),
    disc: Color(0xFFF5501A),
    cream: Color(0xFFFDF1E4),
    segment: Color(0xFFC1361A),
    share: Color(0xFF0E1530),
  );

  static const SplashColors dark = SplashColors._(
    page: Color(0xFF0A1230),
    disc: Color(0xFF18244F),
    cream: Color(0xFFE9D7C6),
    segment: Color(0xFFE0531B),
    share: Color(0xFF3B5192),
  );

  static SplashColors of(Brightness b) => b == Brightness.dark ? dark : light;
}

/// The icon's wheel, rebuilt from its construction in the icon's own
/// 1024-unit space. The native launch art is generated from the same
/// construction, so Flutter's first frame repeats it exactly.
abstract final class SplashWheel {
  /// The wheel's centre, its rind and segment radii, and its full span.
  static const Offset centre = Offset(488.5, 544.4);
  static const double rind = 298;
  static const double segmentRadius = 264;
  static const double span = 596;

  /// With the share pulled out, the wheel sits off the disc's centre by
  /// this much (optical centring), in icon units.
  static const Offset tileOffset = Offset(-23.5, 32.4);

  /// The share's direction, −54°.
  static final Offset shareDirection = _dir(-54);

  /// The launch frame: a 160 logical-pixel disc with the wheel at 104/168
  /// of it, as the native launch screens draw it.
  static const double disc = 160;
  static const double launchWheel = disc * 104 / 168;

  /// The wheel's size once grown (the disc's launch size).
  static const double grownWheel = disc;

  /// The body (segments 2–9) and the share's cream backs.
  static final Path body = wedge(-18, 270, rind, 8, 8, 8);
  static final Path shareBack = wedge(-90, -18, rind, 8, 8, 8);

  /// Each of the ten pieces: its sliver of rind and its segment. Pieces 0
  /// and 1 are today's share.
  static final List<Path> pieceRinds = [
    for (var k = 0; k < 10; k++)
      wedge(-90.0 + 36 * k, -54.0 + 36 * k, rind, 8, 8, 8),
  ];
  static final List<Path> pieceSegments = [
    for (var k = 0; k < 10; k++)
      wedge(-90.0 + 36 * k, -54.0 + 36 * k, segmentRadius, 8, 18, 18),
  ];

  /// The middle line of piece [k], the way it moves out.
  static Offset pieceDirection(int k) => _dir(-72.0 + 36 * k);

  static Offset _dir(double deg) =>
      Offset(math.cos(deg * math.pi / 180), math.sin(deg * math.pi / 180));

  static Offset _pol(double deg, double r) => centre + _dir(deg) * r;

  /// A wedge from [a0]° to [a1]° of radius [r], its sides set [gap] in
  /// from the centre lines, with rounded outer corners ([outer]) and a
  /// rounded tip ([tip]).
  static Path wedge(
    double a0,
    double a1,
    double r,
    double gap,
    double outer,
    double tip,
  ) {
    final half = (a1 - a0) / 2;
    final t = _pol(a0 + half, gap / math.sin(half * math.pi / 180));
    final dA = math.asin(gap / r) * 180 / math.pi;
    final pa = a0 + dA, pb = a1 - dA;
    final a = _pol(pa, r), b = _pol(pb, r);
    Offset unit(Offset from, Offset to) {
      final d = to - from;
      return d / d.distance;
    }

    final uA = unit(t, a), uB = unit(t, b);
    final da = outer / r * 180 / math.pi;
    final start = t + uA * tip;
    final a1p = a - uA * outer, a2p = _pol(pa + da, r);
    final b1p = _pol(pb - da, r), b2p = b - uB * outer;
    final end = t + uB * tip;
    return Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(a1p.dx, a1p.dy)
      ..quadraticBezierTo(a.dx, a.dy, a2p.dx, a2p.dy)
      ..arcToPoint(
        b1p,
        radius: Radius.circular(r),
        largeArc: (pb - pa - 2 * da) > 180,
      )
      ..quadraticBezierTo(b.dx, b.dy, b2p.dx, b2p.dy)
      ..lineTo(end.dx, end.dy)
      ..quadraticBezierTo(t.dx, t.dy, start.dx, start.dy)
      ..close();
  }
}

/// Paints one [SplashFrame]: the page, the disc and the wheel, centred.
/// Without [page] it paints the disc and the wheel alone (the lock
/// screen's mark, on the screen's own page).
class SplashPainter extends CustomPainter {
  final SplashFrame frame;
  final SplashColors colors;
  final bool page;

  const SplashPainter({
    required this.frame,
    required this.colors,
    this.page = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final whole = Offset.zero & size;
    final fading = frame.opacity < 1;
    if (fading) {
      canvas.saveLayer(
        whole,
        Paint()..color = Color.fromRGBO(0, 0, 0, frame.opacity),
      );
    }
    if (page) canvas.drawRect(whole, Paint()..color = colors.page);

    final c = size.center(Offset.zero);
    final d =
        SplashWheel.launchWheel +
        (SplashWheel.grownWheel - SplashWheel.launchWheel) * frame.growth;
    final k = d / SplashWheel.span;

    canvas.save();
    // The step-back: the whole icon about the disc's centre.
    canvas
      ..translate(c.dx, c.dy)
      ..scale(frame.scale)
      ..translate(-c.dx, -c.dy);
    canvas.drawCircle(
      c,
      SplashWheel.disc / 2 * d / SplashWheel.launchWheel,
      Paint()..color = colors.disc,
    );

    final shift =
        SplashWheel.tileOffset * k * (frame.out / SplashTimeline.pull);
    canvas
      ..translate(c.dx + shift.dx, c.dy + shift.dy)
      ..scale(k)
      ..rotate(frame.turn * math.pi / 180)
      ..translate(-SplashWheel.centre.dx, -SplashWheel.centre.dy);

    final cream = Paint()..color = colors.cream;
    final segment = Paint()..color = colors.segment;
    final share = frame.navy ? (Paint()..color = colors.share) : segment;
    final pulled = SplashWheel.shareDirection * frame.out;

    // The cream backs stay on, so the gaps show pith, never the disc.
    canvas.drawPath(SplashWheel.body, cream);
    canvas
      ..save()
      ..translate(pulled.dx, pulled.dy)
      ..drawPath(SplashWheel.shareBack, cream)
      ..restore();

    for (var i = 0; i < 10; i++) {
      final move =
          SplashWheel.pieceDirection(i) * frame.bloom +
          (i < 2 ? pulled : Offset.zero);
      canvas
        ..save()
        ..translate(move.dx, move.dy)
        ..drawPath(SplashWheel.pieceRinds[i], cream)
        ..drawPath(SplashWheel.pieceSegments[i], i < 2 ? share : segment)
        ..restore();
    }
    canvas.restore();
    if (fading) canvas.restore();
  }

  @override
  bool shouldRepaint(SplashPainter old) =>
      old.frame != frame || old.colors != colors || old.page != page;
}
