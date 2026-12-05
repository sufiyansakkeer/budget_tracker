import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/splash/splash_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 12, 5, 8, 30);

  group('SplashPlan.choose', () {
    SplashVersion choose({
      String? lastFullDay,
      bool firstLaunch = false,
      bool fromWidget = false,
    }) => SplashPlan.choose(
      now: now,
      lastFullDay: lastFullDay,
      firstLaunch: firstLaunch,
      fromWidget: fromWidget,
    );

    test('the first open of the day is full', () {
      expect(choose(), SplashVersion.full);
      expect(choose(lastFullDay: '2026-12-04'), SplashVersion.full);
    });

    test('a later open the same day is short', () {
      expect(choose(lastFullDay: '2026-12-05'), SplashVersion.short);
    });

    test('a first launch (onboarding follows) is short', () {
      expect(choose(firstLaunch: true), SplashVersion.short);
    });

    test('a launch from the home-screen widget is short', () {
      expect(choose(fromWidget: true), SplashVersion.short);
    });
  });

  group('SplashPlan.atStart', () {
    test('keeps the plan when nothing stands in the way', () {
      for (final v in SplashVersion.values) {
        expect(
          SplashPlan.atStart(v, reducedMotion: false, locked: false),
          v,
        );
      }
    });

    test('reduced motion plays the reduced version', () {
      expect(
        SplashPlan.atStart(
          SplashVersion.full,
          reducedMotion: true,
          locked: false,
        ),
        SplashVersion.reduced,
      );
    });

    test('the app lock plays the reduced version', () {
      expect(
        SplashPlan.atStart(
          SplashVersion.full,
          reducedMotion: false,
          locked: true,
        ),
        SplashVersion.reduced,
      );
    });
  });

  test('dayKey is the local day, zero-padded', () {
    expect(SplashPlan.dayKey(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
  });

  test('SplashDays records the day the full version played', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(SplashDays.lastFull(prefs), isNull);
    await SplashDays.recordFull(prefs, now);
    expect(SplashDays.lastFull(prefs), '2026-12-05');
  });
}
