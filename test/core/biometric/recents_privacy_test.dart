import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:monivo/core/biometric/app_lock_bloc.dart';
import 'package:monivo/core/biometric/app_lock_event.dart';
import 'package:monivo/core/biometric/lock_auth_result.dart';
import 'package:monivo/core/biometric/recents_privacy.dart';
import 'package:monivo/core/biometric/unlock_method.dart';

import 'app_lock_bloc_test.mocks.dart';

/// With App lock on, the recent-apps screen shows no figures: the lock
/// tells the platform side, which hides the thumbnail (Android) or covers
/// the app when it stops being active (iOS).
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('monivo/privacy');

  late List<Map<Object?, Object?>> sent;

  setUp(() {
    RecentsPrivacy.resetForTest();
    sent = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'setRecentsProtected');
      sent.add(call.arguments as Map<Object?, Object?>);
      return null;
    });
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('sends each new setting once', () async {
    const privacy = RecentsPrivacy();
    await privacy.update(protect: true, authenticating: false);
    await privacy.update(protect: true, authenticating: false);
    await privacy.update(protect: true, authenticating: true);

    expect(sent, [
      {'protect': true, 'authenticating': false},
      {'protect': true, 'authenticating': true},
    ]);
  });

  test('without a platform side it never throws', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    await expectLater(
      const RecentsPrivacy().update(protect: true, authenticating: false),
      completes,
    );
  });

  group('the lock drives it', () {
    late MockBiometricInitializer initializer;

    setUp(() {
      initializer = MockBiometricInitializer();
      when(
        initializer.authenticateNow(),
      ).thenAnswer((_) async => LockAuthResult.success);
      when(
        initializer.unlockMethod(),
      ).thenAnswer((_) async => UnlockMethod.fingerprint);
    });

    blocTest<AppLockBloc, dynamic>(
      'lock on: protected, and not covered while the prompt is up',
      setUp: () =>
          when(initializer.isLockEnabled()).thenAnswer((_) async => true),
      build: () => AppLockBloc(biometricInitializer: initializer),
      act: (bloc) => bloc.add(const AppStartLockCheck()),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        expect(sent.first, {'protect': true, 'authenticating': false});
        expect(
          sent,
          anyElement(equals({'protect': true, 'authenticating': true})),
        );
        // Unlocked: still protected (the app can be left inside the grace
        // period).
        expect(sent.last, {'protect': true, 'authenticating': false});
      },
    );

    blocTest<AppLockBloc, dynamic>(
      'lock off: not protected; turning it on protects at once',
      setUp: () =>
          when(initializer.isLockEnabled()).thenAnswer((_) async => false),
      build: () => AppLockBloc(biometricInitializer: initializer),
      act: (bloc) async {
        bloc.add(const AppStartLockCheck());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        bloc.add(const AppLockPreferenceChanged(enabled: true));
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        expect(sent.first, {'protect': false, 'authenticating': false});
        expect(sent.last, {'protect': true, 'authenticating': false});
      },
    );
  });
}
