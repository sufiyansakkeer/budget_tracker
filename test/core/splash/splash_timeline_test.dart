import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/splash/splash_plan.dart';
import 'package:monivo/core/splash/splash_timeline.dart';

void main() {
  const full = SplashVersion.full;
  const short = SplashVersion.short;
  const reduced = SplashVersion.reduced;

  group('full', () {
    test('holds the launch frame for 150 ms', () {
      for (final t in [0.0, 100.0, 150.0]) {
        final f = SplashTimeline.frame(full, t);
        expect(f.growth, 0);
        expect(f.bloom, 0);
        expect(f.turn, 0);
        expect(f.out, SplashTimeline.pull);
        expect(f.navy, isTrue);
        expect(f.scale, 1);
        expect(f.opacity, 1);
      }
    });

    test('is fully open at 350 ms, the share back in, every segment red', () {
      final f = SplashTimeline.frame(full, 350);
      expect(f.bloom, closeTo(70, 1e-9));
      expect(f.turn, closeTo(-14, 1e-9));
      expect(f.out, closeTo(0, 1e-9));
      expect(f.growth, closeTo(1, 1e-9));
      expect(f.navy, isFalse);
    });

    test('the share swaps colour hard, at 210 and 570 ms', () {
      expect(SplashTimeline.frame(full, 209).navy, isTrue);
      expect(SplashTimeline.frame(full, 210).navy, isFalse);
      expect(SplashTimeline.frame(full, 569).navy, isFalse);
      expect(SplashTimeline.frame(full, 570).navy, isTrue);
    });

    test('is closed at 530 ms and the share is out again by 770 ms', () {
      final seated = SplashTimeline.frame(full, 530);
      expect(seated.bloom, closeTo(0, 1e-9));
      expect(seated.turn, closeTo(0, 1e-9));
      expect(seated.out, closeTo(0, 1e-9));
      expect(
        SplashTimeline.frame(full, 770).out,
        closeTo(SplashTimeline.pull, 1e-9),
      );
    });

    test('steps back to 92% and is gone by 910 ms', () {
      final f = SplashTimeline.frame(full, 910);
      expect(f.scale, closeTo(0.92, 1e-9));
      expect(f.opacity, closeTo(0, 1e-9));
    });

    test('Today settles from 870 ms, 24 ms apart, done at 1126 ms', () {
      expect(SplashTimeline.settle(full, 870, 0), 0);
      expect(SplashTimeline.settle(full, 1030, 0), closeTo(1, 1e-9));
      expect(SplashTimeline.settle(full, 966, 4), 0);
      expect(SplashTimeline.settle(full, 1126, 4), closeTo(1, 1e-9));
      // Groups past the fifth move with it.
      expect(
        SplashTimeline.settle(full, 1000, 9),
        SplashTimeline.settle(full, 1000, 4),
      );
      expect(
        SplashTimeline.duration(full),
        870 + 4 * SplashTimeline.settleStagger + SplashTimeline.settleLength,
      );
    });
  });

  test('short: only the step-back, then Today settles from 270 ms', () {
    expect(SplashTimeline.frame(short, 150).opacity, 1);
    final f = SplashTimeline.frame(short, 310);
    expect(f.scale, closeTo(0.92, 1e-9));
    expect(f.opacity, closeTo(0, 1e-9));
    expect(f.bloom, 0);
    expect(SplashTimeline.settle(short, 270, 0), 0);
    expect(SplashTimeline.settle(short, 526, 4), closeTo(1, 1e-9));
  });

  test('reduced: a cross-fade, nothing moves, Today stays put', () {
    for (final t in [0.0, 200.0, 310.0]) {
      final f = SplashTimeline.frame(reduced, t);
      expect(f.scale, 1);
      expect(f.bloom, 0);
      expect(f.turn, 0);
      expect(SplashTimeline.settle(reduced, t, 0), 1);
    }
    expect(SplashTimeline.frame(reduced, 310).opacity, closeTo(0, 1e-9));
  });

  test('a tap skips to the step-back', () {
    expect(SplashTimeline.skipTo(full), 750);
    expect(SplashTimeline.skipTo(short), 150);
    expect(SplashTimeline.skipTo(reduced), 150);
  });
}
