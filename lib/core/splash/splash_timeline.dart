import 'package:flutter/animation.dart';

import '../constants/app_motion.dart';
import 'splash_plan.dart';

/// The launch animation as a pure function of time (milliseconds since the
/// launch frame). Built from the picked design (Bloom); the timings are the
/// design's, so they are not the app's 300 ms tokens: this runs once per
/// cold start, never in answer to a tap.
///
/// Full (1.126 s):
///
/// | ms        | what                                                    |
/// |-----------|---------------------------------------------------------|
/// | 0–150     | the launch frame, held                                  |
/// | 150–350   | the wheel opens (10 segments move out, it turns −14°)   |
/// |           | and grows from the launch size to the disc's size       |
/// | 150–300   | today's share goes back among the others                |
/// | 210       | the share turns segment red (a hard swap)               |
/// | 350–530   | it closes; the segments seat at 530 (haptic)            |
/// | 570–770   | today's share comes out again, navy                     |
/// | 750–910   | the icon steps back to 92% and fades                    |
/// | 870–1126  | Today settles, five groups 24 ms apart                  |
abstract final class SplashTimeline {
  /// Follow-through: about 10% overshoot, then settles.
  static const Curve followThrough = Cubic(0.34, 1.5, 0.64, 1);

  /// How far each segment moves out while open, in icon units.
  static const double bloom = 70;

  /// How far the wheel turns while open, in degrees.
  static const double turn = -14;

  /// The icon's share is pulled out this far, in icon units.
  static const double pull = 80;

  /// When the segments seat: the one haptic.
  static const double hapticAt = 530;

  /// Each settling group: its length and the stagger between groups.
  static const double settleLength = 160;
  static const double settleStagger = 24;

  /// How far a settling group rises, in logical pixels.
  static const double settleRise = 6;

  /// Index of the navigation bar's settle (it moves with the map).
  static const int navIndex = 2;

  static double duration(SplashVersion v) => switch (v) {
    SplashVersion.full => 1126,
    SplashVersion.short => 526,
    SplashVersion.reduced => 310,
  };

  /// Where a tap jumps to: the step-back.
  static double skipTo(SplashVersion v) => v == SplashVersion.full ? 750 : 150;

  /// When Today starts to settle; null when it does not move.
  static double? settleStart(SplashVersion v) => switch (v) {
    SplashVersion.full => 870,
    SplashVersion.short => 270,
    SplashVersion.reduced => null,
  };

  /// 0 → 1 between [a] and [b], eased.
  static double seg(
    double t,
    double a,
    double b, [
    Curve ease = AppMotion.lineInOut,
  ]) => ease.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  /// The overlay at [t].
  static SplashFrame frame(SplashVersion v, double t) {
    switch (v) {
      case SplashVersion.full:
        double bloomNow, rot, out;
        bool navy;
        if (t < 350) {
          // Opens fast and drifts to a stop.
          final b = seg(t, 150, 350, AppMotion.lineOut);
          bloomNow = bloom * b;
          rot = turn * b;
          out = pull * (1 - seg(t, 150, 300));
          navy = t < 210;
        } else {
          final c = seg(t, 350, 530);
          bloomNow = bloom * (1 - c);
          rot = turn * (1 - c);
          // 40 ms after the seat, today's share comes out.
          out = pull * seg(t, 570, 770, followThrough);
          navy = t >= 570;
        }
        return SplashFrame(
          growth: seg(t, 150, 350),
          bloom: bloomNow,
          turn: rot,
          out: out,
          navy: navy,
          scale: 1 - 0.08 * seg(t, 750, 910, AppMotion.lineOut),
          opacity: 1 - seg(t, 750, 910, Curves.linear),
        );
      case SplashVersion.short:
        return SplashFrame.still(
          scale: 1 - 0.08 * seg(t, 150, 310, AppMotion.lineOut),
          opacity: 1 - seg(t, 150, 310, Curves.linear),
        );
      case SplashVersion.reduced:
        return SplashFrame.still(
          opacity: 1 - seg(t, 150, 310, AppMotion.lineOut),
        );
    }
  }

  /// How far group [index] of Today has settled at [t] (0 hidden, 1 in
  /// place). Groups past the fifth settle with the fifth.
  static double settle(SplashVersion v, double t, int index) {
    final t0 = settleStart(v);
    if (t0 == null) return 1;
    final a = t0 + settleStagger * index.clamp(0, 4);
    return seg(t, a, a + settleLength, AppMotion.lineOut);
  }
}

/// One frame of the overlay.
class SplashFrame {
  /// 0: the wheel at its launch size; 1: grown to the disc's launch size.
  final double growth;

  /// How far each segment has moved out, in icon units.
  final double bloom;

  /// The wheel's turn, in degrees.
  final double turn;

  /// How far today's share is pulled out, in icon units (80 at rest).
  final double out;

  /// Whether today's share is navy (else segment red).
  final bool navy;

  /// The whole icon's scale about its centre, and the overlay's opacity.
  final double scale;
  final double opacity;

  const SplashFrame({
    required this.growth,
    required this.bloom,
    required this.turn,
    required this.out,
    required this.navy,
    required this.scale,
    required this.opacity,
  });

  /// The launch frame, unmoved.
  const SplashFrame.still({this.scale = 1, this.opacity = 1})
    : growth = 0,
      bloom = 0,
      turn = 0,
      out = SplashTimeline.pull,
      navy = true;
}
