import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:monivo/core/biometric/app_lock_bloc.dart';
import 'package:monivo/core/biometric/app_lock_event.dart';
import 'package:monivo/core/biometric/app_lock_state.dart';
import 'package:monivo/core/biometric/lock_auth_result.dart';
import 'package:monivo/core/biometric/unlock_method.dart';
import 'package:monivo/core/biometric/biometric_gate_screen.dart';
import 'package:monivo/core/platform/system_ui_session.dart';
import 'package:monivo/core/splash/splash_mark.dart';

import 'app_lock_bloc_test.mocks.dart';

/// The "application" under the gate: its State must survive a lock.
class _App extends StatefulWidget {
  const _App();

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  static int mounts = 0;

  @override
  void initState() {
    super.initState();
    mounts++;
  }

  @override
  Widget build(BuildContext context) => const Text('app content');
}

const _fingerprintLine = 'Unlock with your fingerprint to see today’s amount.';

void main() {
  late MockBiometricInitializer initializer;
  late Completer<LockAuthResult> prompt;

  setUp(() {
    _AppState.mounts = 0;
    initializer = MockBiometricInitializer();
    when(initializer.isLockEnabled()).thenAnswer((_) async => true);
    when(
      initializer.unlockMethod(),
    ).thenAnswer((_) async => UnlockMethod.fingerprint);
    // The prompt never resolves on its own; tests drive the state directly.
    prompt = Completer<LockAuthResult>();
    when(initializer.authenticateNow()).thenAnswer((_) => prompt.future);
  });

  /// Built inside the test body so the bloc's stream subscription lives in
  /// the widget tester's fake-async zone; created in setUp, its handlers
  /// would only resume on the real event loop, after the test finished.
  ({AppLockBloc bloc, Widget widget}) harness() {
    final bloc = AppLockBloc(biometricInitializer: initializer);
    addTearDown(() {
      // close() waits for in-flight handlers; release the pending prompt.
      if (!prompt.isCompleted) prompt.complete(LockAuthResult.failed);
      return bloc.close();
    });
    return (
      bloc: bloc,
      widget: BlocProvider<AppLockBloc>.value(
        value: bloc,
        child: const BiometricGateScreen(child: _App()),
      ),
    );
  }

  testWidgets('shows a blank surface while checking, never the app', (
    tester,
  ) async {
    await tester.pumpWidget(harness().widget);
    expect(find.text('app content'), findsNothing);
    expect(find.byIcon(Icons.fingerprint_rounded), findsNothing);
    // The app is already building underneath, ready for the reveal.
    expect(find.text('app content', skipOffstage: false), findsOneWidget);
  });

  testWidgets('keeps the app mounted while locked and reveals it on unlock', (
    tester,
  ) async {
    final (:bloc, :widget) = harness();
    await tester.pumpWidget(widget);
    await tester.pump();
    // Locked (the prompt is in flight): the gate is up and the content is
    // hidden but alive.
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byIcon(Icons.fingerprint_rounded), findsOneWidget);
    expect(find.text('app content', skipOffstage: false), findsOneWidget);
    expect(find.text('app content'), findsNothing);
    expect(_AppState.mounts, 1);

    // Settle by hand: the bloc's new state lands on the first pump, the
    // gate rebuilds on the next (the lock screen is still, so no frame is
    // waiting to pick it up sooner), then fades out over
    // AppMotion.crossFade.
    Future<void> settle() async {
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    bloc.add(const AppAuthenticated());
    await settle();
    expect(find.text('app content'), findsOneWidget);
    expect(find.byIcon(Icons.fingerprint_rounded), findsNothing);

    // Re-locking hides the content again without rebuilding it.
    bloc.add(const AppLocked());
    await settle();
    expect(find.text('app content'), findsNothing);
    expect(find.text('app content', skipOffstage: false), findsOneWidget);

    bloc.add(const AppAuthenticated());
    await settle();
    expect(find.text('app content'), findsOneWidget);
    expect(_AppState.mounts, 1);
  });

  testWidgets(
    'no spinner while the prompt is open; Unlock rests, then returns',
    (tester) async {
      final (:bloc, :widget) = harness();
      await tester.pumpWidget(widget);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      ButtonStyleButton unlock() => tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Unlock'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
      // One heading and one line that says how it unlocks; nothing about
      // the money.
      expect(find.text(BiometricGateScreen.heading), findsOneWidget);
      expect(find.text(_fingerprintLine), findsOneWidget);
      expect(unlock().onPressed, isNull);

      // A dismissed or failed prompt (driven through the bloc, as the
      // prompt's future lives outside the test zone): the button comes back
      // with a plain note.
      bloc.add(const AppAuthFailed());
      // The state lands on the first pump and builds on the next (the
      // still lock screen schedules no frame of its own); the button's
      // colours then settle before contrast is read.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(_fingerprintLine), findsOneWidget);
      expect(
        find.textContaining('Not unlocked. Tap Unlock to try again.'),
        findsOneWidget,
      );
      expect(unlock().onPressed, isNotNull);
      expect(bloc.state.status, AppLockStatus.locked);

      final semantics = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    },
  );

  testWidgets('a lockout is explained under the description, icon inline and '
      'announced (UX-069)', (tester) async {
    // Made in the test body so its completion runs in the test's zone.
    prompt = Completer<LockAuthResult>();
    final (:bloc, :widget) = harness();
    await tester.pumpWidget(widget);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // The pending prompt reports a lockout.
    prompt.complete(LockAuthResult.lockedOut);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final note = find.textContaining('Too many attempts');
    expect(note, findsOneWidget);
    expect(find.text(_fingerprintLine), findsOneWidget);
    // The icon sits inside the centred text, not at the row's far edge.
    expect(
      find.descendant(
        of: note,
        matching: find.byIcon(Icons.error_outline_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: note,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.liveRegion == true,
        ),
      ),
      findsOneWidget,
    );
    expect(bloc.state.status, AppLockStatus.locked);
  });

  group('the spec\'s lock screen', () {
    /// Locked with the prompt in flight (arrival).
    Future<AppLockBloc> arrive(WidgetTester tester) async {
      final (:bloc, :widget) = harness();
      await tester.pumpWidget(widget);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(bloc.state.status, AppLockStatus.authenticating);
      return bloc;
    }

    testWidgets('the mark sits where the launch screen draws it', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = const Size(360, 780) * 2.0;
      tester.view.padding = const FakeViewPadding(top: 48, bottom: 32);
      addTearDown(tester.view.reset);
      await arrive(tester);
      // The disc's centre is the window's centre, status bar or not.
      expect(tester.getCenter(find.byType(SplashMark)), const Offset(180, 390));
      expect(tester.getSize(find.byType(SplashMark)), const Size(160, 160));
      // The one filled action sits at the bottom, in thumb reach.
      final unlock = find.ancestor(
        of: find.text('Unlock'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      );
      expect(tester.getBottomLeft(unlock).dy, greaterThan(780 - 32 - 48 - 1));
    });

    testWidgets('at 200 % text the mark moves up and the words scroll', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = const Size(360, 640) * 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final bloc = await arrive(tester);
      bloc.add(const AppAuthFailed());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getTopLeft(find.byType(SplashMark)).dy, 120);
      expect(tester.takeException(), isNull);
      // The failure line is reachable by scrolling, above the button.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -600),
      );
      await tester.pump();
      final note = find.textContaining('Not unlocked.');
      final unlock = find.ancestor(
        of: find.text('Unlock'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      );
      expect(
        tester.getBottomLeft(note).dy,
        lessThanOrEqualTo(tester.getTopLeft(unlock).dy),
      );
    });

    testWidgets('face only: the first frame of the gate already says face', (
      tester,
    ) async {
      // Not the state's default (screenLock), so a gate drawn before the
      // method is read would show the screen-lock line and padlock.
      when(
        initializer.unlockMethod(),
      ).thenAnswer((_) async => UnlockMethod.face);
      final (:bloc, :widget) = harness();
      await tester.pumpWidget(widget);
      // Frame by frame until the gate's words first appear.
      final words = find.textContaining('Unlock with');
      for (var i = 0; i < 10 && words.evaluate().isEmpty; i++) {
        await tester.pump();
      }
      expect(bloc.state.status, isNot(AppLockStatus.unlocked));
      expect(
        find.text('Unlock with your face to see today’s amount.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.face_unlock_rounded), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    });

    test('the "how it unlocks" line, per method and platform', () {
      String line(
        UnlockMethod m, [
        TargetPlatform p = TargetPlatform.android,
      ]) => BiometricGateScreen.howItUnlocks(m, p);
      expect(line(UnlockMethod.fingerprint), _fingerprintLine);
      expect(
        line(UnlockMethod.screenLock),
        'Unlock with your phone’s screen lock (PIN, pattern or password) '
        'to see today’s amount.',
      );
      expect(
        line(UnlockMethod.face),
        'Unlock with your face to see today’s amount.',
      );
      expect(
        line(UnlockMethod.biometrics),
        'Unlock with your fingerprint or face to see today’s amount.',
      );
      expect(
        line(UnlockMethod.screenLock, TargetPlatform.iOS),
        'Unlock with your passcode to see today’s amount.',
      );
      expect(
        line(UnlockMethod.face, TargetPlatform.iOS),
        'Unlock with your face to see today’s amount.',
      );
    });

    testWidgets('unlocking: the mark steps back as the gate fades, 160 ms', (
      tester,
    ) async {
      final bloc = await arrive(tester);
      final appTop = tester.getTopLeft(
        find.text('app content', skipOffstage: false),
      );
      bloc.add(const AppAuthenticated());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      // Halfway: the gate is still over the app, part faded, and the mark
      // part of the way to 92%. The app is shown and hasn't moved.
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('lock_gate')),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      final scale = tester.widget<ScaleTransition>(
        find.ancestor(
          of: find.byType(SplashMark),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(scale.scale.value, inExclusiveRange(0.92, 1));
      expect(find.text('app content'), findsOneWidget);
      expect(tester.getTopLeft(find.text('app content')), appTop);

      await tester.pump(const Duration(milliseconds: 90));
      expect(find.byKey(const ValueKey('lock_gate')), findsNothing);
      expect(tester.getTopLeft(find.text('app content')), appTop);
    });

    testWidgets('reduced motion: the gate goes at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final bloc = await arrive(tester);
      bloc.add(const AppAuthenticated());
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('lock_gate')), findsNothing);
      expect(find.text('app content'), findsOneWidget);
    });

    testWidgets('locking again mid-fade is instant', (tester) async {
      final bloc = await arrive(tester);
      bloc.add(const AppAuthenticated());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      bloc.add(const AppLocked());
      await tester.pump();
      await tester.pump();
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('lock_gate')),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, 1);
      expect(find.text('app content'), findsNothing);
    });
  });

  group('system screens the app opens itself', () {
    tearDown(() {
      SystemUiSession.reset();
      SystemUiSession.clock = DateTime.now;
    });

    Future<AppLockBloc> unlocked(WidgetTester tester) async {
      final (:bloc, :widget) = harness();
      await tester.pumpWidget(widget);
      await tester.pump();
      bloc.add(const AppAuthenticated());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(bloc.state.status, AppLockStatus.unlocked);
      return bloc;
    }

    void lifecycle(WidgetTester tester, List<AppLifecycleState> states) {
      for (final s in states) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
    }

    testWidgets('a picker or share sheet does not lock the app', (
      tester,
    ) async {
      final bloc = await unlocked(tester);
      final picker = Completer<void>();
      final session = SystemUiSession.run(() => picker.future);

      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.unlocked);

      lifecycle(tester, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      picker.complete();
      await session;
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.unlocked);

      // Leaving the app afterwards, for longer than the grace period,
      // locks as usual.
      var now = DateTime(2026, 10, 10, 12);
      SystemUiSession.clock = () => now;
      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      now = now.add(BiometricGateScreen.lockGracePeriod);
      lifecycle(tester, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump();
      expect(bloc.state.status, isNot(AppLockStatus.unlocked));
    });

    testWidgets('a system screen left open past the limit locks on return', (
      tester,
    ) async {
      var now = DateTime(2026, 10, 10, 12);
      SystemUiSession.clock = () => now;
      final bloc = await unlocked(tester);
      final picker = Completer<void>();
      final session = SystemUiSession.run(() => picker.future);

      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.unlocked);

      now = now.add(SystemUiSession.maxDuration + const Duration(seconds: 1));
      lifecycle(tester, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      picker.complete();
      await session;
      await tester.pump();
      expect(bloc.state.status, isNot(AppLockStatus.unlocked));
    });

    testWidgets('setting the clock back cannot stretch a system screen', (
      tester,
    ) async {
      var now = DateTime(2026, 10, 10, 12);
      SystemUiSession.clock = () => now;
      final bloc = await unlocked(tester);
      final picker = Completer<void>();
      addTearDown(() {
        if (!picker.isCompleted) picker.complete();
      });
      final session = SystemUiSession.run(() => picker.future);

      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      now = now.subtract(const Duration(hours: 1));
      expect(SystemUiSession.isActive, isFalse);
      lifecycle(tester, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      picker.complete();
      await session;
      await tester.pump();
      expect(bloc.state.status, isNot(AppLockStatus.unlocked));
    });
  });

  group('leaving and coming back', () {
    late DateTime now;
    late List<Completer<LockAuthResult>> prompts;

    setUp(() {
      now = DateTime(2026, 10, 10, 12);
      SystemUiSession.clock = () => now;
      // Each prompt is made when it is shown, inside the test zone, so
      // completing it resumes the bloc under the fake clock. Every test
      // closes its prompts before it ends.
      prompts = [];
      when(initializer.authenticateNow()).thenAnswer((_) {
        final prompt = Completer<LockAuthResult>();
        prompts.add(prompt);
        return prompt.future;
      });
    });

    tearDown(() {
      SystemUiSession.reset();
      SystemUiSession.clock = DateTime.now;
    });

    Future<AppLockBloc> start(WidgetTester tester) async {
      final (:bloc, :widget) = harness();
      await tester.pumpWidget(widget);
      await tester.pump();
      expect(prompts, hasLength(1));
      return bloc;
    }

    Future<AppLockBloc> unlocked(WidgetTester tester) async {
      final bloc = await start(tester);
      prompts.single.complete(LockAuthResult.success);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(bloc.state.status, AppLockStatus.unlocked);
      return bloc;
    }

    void leave(WidgetTester tester) {
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
    }

    Future<void> comeBack(WidgetTester tester) async {
      for (final s in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pump();
      await tester.pump();
    }

    testWidgets('a system prompt or Control Center (inactive) never locks', (
      tester,
    ) async {
      final bloc = await unlocked(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      now = now.add(const Duration(minutes: 10));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.unlocked);
      expect(prompts, hasLength(1));
    });

    testWidgets('a short trip to another app does not lock', (tester) async {
      final bloc = await unlocked(tester);
      leave(tester);
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.unlocked);
      // Covered while away, so the app-switcher snapshot shows no figures.
      expect(find.text('app content'), findsNothing);
      expect(find.byIcon(Icons.fingerprint_rounded), findsNothing);

      now = now.add(
        BiometricGateScreen.lockGracePeriod - const Duration(seconds: 1),
      );
      await comeBack(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(bloc.state.status, AppLockStatus.unlocked);
      expect(prompts, hasLength(1));
      expect(find.text('app content'), findsOneWidget);
    });

    testWidgets('past the grace period it locks and prompts at once', (
      tester,
    ) async {
      final bloc = await unlocked(tester);
      leave(tester);
      now = now.add(BiometricGateScreen.lockGracePeriod);
      await comeBack(tester);
      expect(bloc.state.status, AppLockStatus.authenticating);
      expect(prompts, hasLength(2));

      prompts.last.complete(LockAuthResult.success);
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.unlocked);
    });

    // SEC-01: the time away was a wall-clock difference, so a clock set
    // back made it negative and the app opened unlocked.
    testWidgets('setting the clock back while away still locks', (
      tester,
    ) async {
      final bloc = await unlocked(tester);
      leave(tester);
      now = now.subtract(const Duration(hours: 1));
      await comeBack(tester);
      expect(bloc.state.status, AppLockStatus.authenticating);
      expect(prompts, hasLength(2));

      prompts.last.complete(LockAuthResult.success);
      await tester.pump();
    });

    testWidgets('a clock set back by exactly the time away still locks', (
      tester,
    ) async {
      var running = Duration.zero;
      SystemUiSession.elapsed = () => running;
      final bloc = await unlocked(tester);
      leave(tester);
      // An hour away, then the clock is put back to the minute the app
      // was left: the wall clock shows no time away, the running clock
      // shows the hour.
      running += const Duration(hours: 1);
      await comeBack(tester);
      expect(bloc.state.status, AppLockStatus.authenticating);
      expect(prompts, hasLength(2));

      prompts.last.complete(LockAuthResult.success);
      await tester.pump();
    });

    testWidgets('coming back to the lock screen prompts again', (tester) async {
      final bloc = await start(tester);
      prompts.single.complete(LockAuthResult.failed);
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.locked);

      leave(tester);
      now = now.add(const Duration(seconds: 5));
      await comeBack(tester);
      expect(bloc.state.status, AppLockStatus.authenticating);
      expect(prompts, hasLength(2));

      // Closed inside the test: bloc.close() waits for an open prompt, and
      // a prompt made in the test zone only resumes while the test pumps.
      prompts.last.complete(LockAuthResult.failed);
      await tester.pump();
    });

    testWidgets("the prompt's own screen (the PIN pad) is not leaving", (
      tester,
    ) async {
      final bloc = await start(tester);
      expect(bloc.state.status, AppLockStatus.authenticating);
      // Android shows the device PIN as its own screen.
      leave(tester);
      now = now.add(const Duration(minutes: 1));
      await comeBack(tester);
      expect(prompts, hasLength(1));

      prompts.single.complete(LockAuthResult.success);
      await tester.pump();
      expect(bloc.state.status, AppLockStatus.unlocked);
    });
  });
}
