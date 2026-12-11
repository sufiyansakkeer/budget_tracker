import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:monivo/core/biometric/app_lock_bloc.dart';
import 'package:monivo/core/biometric/app_lock_event.dart';
import 'package:monivo/core/biometric/biometric_gate_screen.dart';
import 'package:monivo/core/biometric/lock_auth_result.dart';
import 'package:monivo/core/biometric/unlock_method.dart';

import 'app_lock_bloc_test.mocks.dart';

/// Back while the lock gate is up: the guard is on the gate's own route,
/// and nothing reaches the app hidden under the gate.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late MockBiometricInitializer initializer;
  late Completer<LockAuthResult> prompt;
  late List<String> platformCalls;

  setUp(() {
    initializer = MockBiometricInitializer();
    when(initializer.isLockEnabled()).thenAnswer((_) async => true);
    when(
      initializer.unlockMethod(),
    ).thenAnswer((_) async => UnlockMethod.fingerprint);
    prompt = Completer<LockAuthResult>();
    when(initializer.authenticateNow()).thenAnswer((_) => prompt.future);
    platformCalls = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  Future<void> systemBack(WidgetTester tester) async {
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
      (_) {},
    );
    await tester.pump();
  }

  Future<void> backGesture(String method, [Map<String, Object?>? args]) =>
      binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );

  /// The app under the gate, with a page open over its first screen.
  Future<AppLockBloc> pumpLockedOverOpenPage(WidgetTester tester) async {
    final bloc = AppLockBloc(biometricInitializer: initializer);
    addTearDown(() {
      if (!prompt.isCompleted) prompt.complete(LockAuthResult.failed);
      return bloc.close();
    });
    final appNavigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      BlocProvider<AppLockBloc>.value(
        value: bloc,
        child: BiometricGateScreen(
          child: MaterialApp(
            navigatorKey: appNavigator,
            home: const Text('app home'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Open a page in the app, unlocked, then lock again.
    bloc.add(const AppAuthenticated());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    appNavigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('open page')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('open page'), findsOneWidget);

    bloc.add(const AppLocked());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('open page'), findsNothing);
    expect(find.byIcon(Icons.fingerprint_rounded), findsOneWidget);
    return bloc;
  }

  testWidgets('the guard sits on the gate route', (tester) async {
    await pumpLockedOverOpenPage(tester);

    final guard = find.byKey(const Key('lockGateBackGuard'));
    expect(guard, findsOneWidget);
    expect(tester.widget<PopScope<Object?>>(guard).canPop, isFalse);
    // It is inside a route, so it actually guards one.
    expect(ModalRoute.of(tester.element(guard)), isNotNull);
  });

  testWidgets('Back while locked stays on the gate and pops nothing', (
    tester,
  ) async {
    final bloc = await pumpLockedOverOpenPage(tester);

    await systemBack(tester);

    expect(platformCalls, isNot(contains('SystemNavigator.pop')));
    expect(find.byIcon(Icons.fingerprint_rounded), findsOneWidget);

    // The page under the gate is still open after unlocking.
    bloc.add(const AppAuthenticated());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('open page'), findsOneWidget);
  });

  testWidgets('a predictive back gesture while locked pops nothing', (
    tester,
  ) async {
    final bloc = await pumpLockedOverOpenPage(tester);

    await backGesture('startBackGesture', {
      'touchOffset': <double>[5, 300],
      'progress': 0.0,
      'swipeEdge': 0,
    });
    await backGesture('updateBackGestureProgress', {
      'x': 200.0,
      'y': 300.0,
      'progress': 0.8,
      'swipeEdge': 0,
    });
    await backGesture('commitBackGesture');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(platformCalls, isNot(contains('SystemNavigator.pop')));
    bloc.add(const AppAuthenticated());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('open page'), findsOneWidget);
  });

  testWidgets('unlocked, Back reaches the app again', (tester) async {
    final bloc = await pumpLockedOverOpenPage(tester);
    bloc.add(const AppAuthenticated());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await systemBack(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('open page'), findsNothing);
    expect(find.text('app home'), findsOneWidget);
  });
}
