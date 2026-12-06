import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/splash/splash_plan.dart';
import 'package:monivo/core/splash/splash_timeline.dart';
import 'package:monivo/core/splash/splash_wheel.dart';

/// Frames of the launch animation. Frame 0 must match the native launch
/// screens (android/.../drawable*/splash_mark.xml, the iOS LaunchImage):
/// compare it by eye with a device screenshot of the native frame.
void main() {
  Future<void> paint(
    WidgetTester tester,
    SplashColors colors,
    SplashFrame frame,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: SplashPainter(frame: frame, colors: colors),
        ),
      ),
    );
  }

  for (final (name, colors) in [
    ('light', SplashColors.light),
    ('dark', SplashColors.dark),
  ]) {
    testWidgets('frame 0, $name', (tester) async {
      await paint(tester, colors, SplashTimeline.frame(SplashVersion.full, 0));
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('goldens/splash_frame0.$name.png'),
      );
    });
  }

  testWidgets('open, 300 ms, light', (tester) async {
    await paint(
      tester,
      SplashColors.light,
      SplashTimeline.frame(SplashVersion.full, 300),
    );
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('goldens/splash_open_300ms.light.png'),
    );
  });
}
