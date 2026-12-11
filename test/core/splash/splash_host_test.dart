import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/splash/splash_host.dart';
import 'package:monivo/core/splash/splash_plan.dart';

const _haptics = MethodChannel('monivo/haptics');

void main() {
  late int haptics;

  setUp(() {
    haptics = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') haptics++;
          return null;
        });
    // Android plays the app's haptics through its own channel.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_haptics, (call) async {
          haptics++;
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_haptics, null);
  });

  final overlay = find.byKey(const ValueKey('splash_overlay'));
  const home = Key('home');

  Future<int> pumpHost(
    WidgetTester tester, {
    SplashVersion planned = SplashVersion.full,
    bool locked = false,
    bool reducedMotion = false,
  }) async {
    var fullStarts = 0;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: SplashHost(
          planned: planned,
          locked: Future.value(locked),
          onFullStarted: () => fullStarts++,
          child: const SplashSettle(
            index: 0,
            child: SizedBox.expand(key: home),
          ),
        ),
      ),
    );
    // The lock check is done; the clock starts on this frame.
    await tester.pump();
    return fullStarts;
  }

  double homeOpacity(WidgetTester tester) => tester
      .widget<Opacity>(
        find.ancestor(of: find.byKey(home), matching: find.byType(Opacity)),
      )
      .opacity;

  testWidgets('full: one haptic as the segments seat, at 530 ms', (
    tester,
  ) async {
    await pumpHost(tester);
    await tester.pump(const Duration(milliseconds: 528));
    expect(haptics, 0);
    await tester.pump(const Duration(milliseconds: 4));
    expect(haptics, 1);
    await tester.pumpAndSettle();
    expect(haptics, 1);
  });

  testWidgets('full: Today settles in, then the overlay leaves the tree', (
    tester,
  ) async {
    var finished = false;
    SplashHost.finished.then((_) => finished = true);
    await pumpHost(tester);
    expect(overlay, findsOneWidget);
    expect(homeOpacity(tester), 0);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(homeOpacity(tester), greaterThan(0));
    expect(overlay, findsOneWidget);

    await tester.pump(const Duration(milliseconds: 130));
    await tester.pump();
    expect(overlay, findsNothing);
    expect(homeOpacity(tester), 1);
    expect(finished, isTrue);
  });

  testWidgets('full: records the day when it starts', (tester) async {
    final starts = await pumpHost(tester);
    expect(starts, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a tap jumps to the step-back and skips the haptic', (
    tester,
  ) async {
    await pumpHost(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(overlay);
    await tester.pump();
    // From 750 ms, 376 ms are left.
    await tester.pump(const Duration(milliseconds: 370));
    expect(overlay, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
    expect(overlay, findsNothing);
    expect(haptics, 0);
  });

  testWidgets('short: no haptic, gone after 526 ms', (tester) async {
    final starts = await pumpHost(tester, planned: SplashVersion.short);
    expect(starts, 0);
    await tester.pump(const Duration(milliseconds: 530));
    await tester.pump();
    expect(overlay, findsNothing);
    expect(haptics, 0);
  });

  for (final (name, locked, reduced) in [
    ('reduced motion', false, true),
    ('the app lock', true, false),
  ]) {
    testWidgets('$name: a still cross-fade, Today never moves', (tester) async {
      final starts = await pumpHost(
        tester,
        locked: locked,
        reducedMotion: reduced,
      );
      // The full version is kept for a later start.
      expect(starts, 0);
      expect(homeOpacity(tester), 1);
      final move = tester.widget<Transform>(
        find
            .ancestor(of: find.byKey(home), matching: find.byType(Transform))
            .first,
      );
      expect(move.transform, Matrix4.identity());
      await tester.pump(const Duration(milliseconds: 312));
      await tester.pump();
      expect(overlay, findsNothing);
      expect(haptics, 0);
    });
  }

  testWidgets('holds the launch frame until the lock check is done', (
    tester,
  ) async {
    final lock = Future<bool>.delayed(
      const Duration(milliseconds: 500),
      () => false,
    );
    await tester.pumpWidget(
      SplashHost(
        planned: SplashVersion.short,
        locked: lock,
        child: const SizedBox.expand(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(overlay, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    expect(overlay, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
    expect(overlay, findsNothing);
  });

  testWidgets('SplashSettle without a launch animation is its child', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SplashSettle(index: 0, child: SizedBox(key: home)),
    );
    expect(find.byType(Opacity), findsNothing);
    expect(find.byKey(home), findsOneWidget);
  });
}
