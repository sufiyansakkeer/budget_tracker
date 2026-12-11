import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_lock_event.dart';
import 'app_lock_state.dart';
import 'biometric_initializer.dart';
import 'lock_auth_result.dart';
import 'recents_privacy.dart';

/// Owns the authoritative application lock state machine.
///
/// State transitions:
/// - On start: runs [AppStartLockCheck]. If biometrics are enabled the app
///   becomes locked and immediately prompts; otherwise it becomes unlocked.
/// - [AppAuthenticated] -> unlocked (the app content is revealed).
/// - [AppAuthFailed] -> locked (stays on the gate).
/// - [AppLockRequested] (back from the background past the grace period)
///   -> locked again, but only if the lock is on.
/// - [AppReturned] (back from the background) prompts at once if locked.
/// - [AppLockPreferenceChanged] (Settings turned the lock on or off) takes
///   effect at once; it used to need a restart. [AppLockSyncRequested] (on
///   resume) re-reads the stored setting, e.g. after a restore.
///
/// Only a confirmed user unlocks. When the check cannot run (no screen lock,
/// locked out, an error) the gate stays up and says how to recover.
///
/// A concurrency guard prevents multiple simultaneous authentication prompts.
class AppLockBloc extends Bloc<AppLockEvent, AppLockState> {
  /// Shown after a failed or dismissed prompt; dismissing is not an error,
  /// so the copy only says what happened and what to do.
  static const _notUnlocked = 'Not unlocked. Tap Unlock to try again.';

  /// The device has nothing to confirm the user against.
  static const noScreenLock =
      "This phone has no screen lock or fingerprint set up, so Monivo can't "
      "confirm it's you. Set up a screen lock in your phone's settings, then "
      'tap Unlock.';

  /// The system paused authentication after too many attempts.
  static const lockedOutMessage =
      'Too many attempts. Unlock your phone with its PIN or password, then '
      'tap Unlock.';

  /// An unexpected failure; trying again may work.
  static const checkFailed =
      "Couldn't confirm it's you. Tap Unlock to try again.";

  final BiometricInitializer _biometricInitializer;

  /// Whether an authentication prompt is currently in flight.
  bool _authInProgress = false;

  /// Whether the app lock is on: read at start, then kept current by
  /// [AppLockPreferenceChanged] and [AppLockSyncRequested].
  bool _biometricEnabled = false;

  /// Whether the app lock is on, as far as the bloc knows.
  bool get lockEnabled => _biometricEnabled;

  /// Hides the app from the recent-apps screen while the lock is on.
  final RecentsPrivacy _recentsPrivacy;

  AppLockBloc({
    required BiometricInitializer biometricInitializer,
    RecentsPrivacy recentsPrivacy = const RecentsPrivacy(),
  }) : _biometricInitializer = biometricInitializer,
       _recentsPrivacy = recentsPrivacy,
       super(const AppLockState()) {
    on<AppStartLockCheck>(_onStartLockCheck);
    on<AppLockRequested>(_onLockRequested);
    on<AppUnlockRequested>(_onUnlockRequested);
    on<AppAuthenticated>(_onAuthenticated);
    on<AppAuthFailed>(_onAuthFailed);
    on<AppLocked>(_onLocked);
    on<AppLockPreferenceChanged>(_onPreferenceChanged);
    on<AppLockSyncRequested>(_onSyncRequested);
    on<AppReturned>(_onReturned);
  }

  Future<void> _onStartLockCheck(
    AppStartLockCheck event,
    Emitter<AppLockState> emit,
  ) async {
    debugPrint('[AppLockBloc] Current state: ${state.status}');
    // The setting alone decides: a lock that is on is never skipped because
    // the device cannot run it (the prompt then explains how to recover).
    final enabled = await _biometricInitializer.isLockEnabled() ?? false;
    if (!isClosed) {
      _biometricEnabled = enabled;
      _syncRecentsPrivacy();
    }

    if (!enabled) {
      debugPrint('[AppLockBloc] App lock off -> unlocked');
      emit(_at(AppLockStatus.unlocked));
      return;
    }

    // Read before the gate shows, so its "how it unlocks" line is right
    // from the first frame.
    final method = await _biometricInitializer.unlockMethod();
    if (isClosed) return;
    debugPrint('[AppLockBloc] Biometrics required -> locked');
    emit(AppLockState(status: AppLockStatus.locked, method: method));
    // Kick off the first authentication prompt.
    add(const AppUnlockRequested());
  }

  Future<void> _onLockRequested(
    AppLockRequested event,
    Emitter<AppLockState> emit,
  ) async {
    if (!_biometricEnabled) {
      debugPrint(
        '[AppLockBloc] Lock requested but biometrics disabled -> staying unlocked',
      );
      if (state.status != AppLockStatus.unlocked) {
        emit(_at(AppLockStatus.unlocked));
      }
      return;
    }

    // Only relock if we are currently unlocked. If we are already locked or
    // authenticating, do nothing (avoid re-prompting).
    if (state.status == AppLockStatus.unlocked) {
      debugPrint('[AppLockBloc] Backgrounding -> locked');
      emit(_at(AppLockStatus.locked));
    }
  }

  void _onReturned(AppReturned event, Emitter<AppLockState> emit) {
    if (_biometricEnabled && state.status == AppLockStatus.locked) {
      add(const AppUnlockRequested());
    }
  }

  Future<void> _onUnlockRequested(
    AppUnlockRequested event,
    Emitter<AppLockState> emit,
  ) async {
    // Guard against concurrent authentication attempts (STEP 14).
    if (_authInProgress) {
      debugPrint(
        '[AppLockBloc] Authentication already in progress; ignoring request',
      );
      return;
    }
    _authInProgress = true;

    try {
      emit(
        state.copyWith(status: AppLockStatus.authenticating, clearError: true),
      );
      debugPrint('[AppLockBloc] Event: AppUnlockRequested (authenticating)');

      final result = await _biometricInitializer.authenticateNow();
      if (isClosed) return;

      if (result == LockAuthResult.success) {
        debugPrint('[AppLockBloc] Authentication successful -> unlocked');
        emit(_at(AppLockStatus.unlocked));
      } else {
        debugPrint('[AppLockBloc] Not unlocked ($result) -> locked');
        emit(
          _at(
            AppLockStatus.locked,
            errorMessage: switch (result) {
              LockAuthResult.unavailable => noScreenLock,
              LockAuthResult.lockedOut => lockedOutMessage,
              LockAuthResult.error => checkFailed,
              LockAuthResult.failed || LockAuthResult.success => _notUnlocked,
            },
          ),
        );
      }
    } finally {
      _authInProgress = false;
    }
  }

  Future<void> _onAuthenticated(
    AppAuthenticated event,
    Emitter<AppLockState> emit,
  ) async {
    debugPrint('[AppLockBloc] Event: AppAuthenticated -> unlocked');
    emit(_at(AppLockStatus.unlocked));
  }

  Future<void> _onAuthFailed(
    AppAuthFailed event,
    Emitter<AppLockState> emit,
  ) async {
    debugPrint('[AppLockBloc] Event: AppAuthFailed -> locked');
    emit(_at(AppLockStatus.locked, errorMessage: _notUnlocked));
  }

  Future<void> _onLocked(AppLocked event, Emitter<AppLockState> emit) async {
    debugPrint('[AppLockBloc] Event: AppLocked');
    emit(_at(AppLockStatus.locked));
  }

  /// Settings saved a new value: the next background locks (or not) at
  /// once, without a restart.
  Future<void> _onPreferenceChanged(
    AppLockPreferenceChanged event,
    Emitter<AppLockState> emit,
  ) async {
    debugPrint('[AppLockBloc] Lock turned ${event.enabled ? 'on' : 'off'}');
    _biometricEnabled = event.enabled;
    _syncRecentsPrivacy();
    if (!event.enabled) {
      if (state.status != AppLockStatus.unlocked) {
        emit(_at(AppLockStatus.unlocked));
      }
      return;
    }
    // Read now, not when the lock comes down: the cover must show at once
    // on return, and its "how it unlocks" line must be right from its
    // first frame.
    final method = await _biometricInitializer.unlockMethod();
    if (!isClosed && method != state.method) {
      emit(state.copyWith(method: method));
    }
  }

  /// Re-reads the stored setting (on resume), so a change made any other
  /// way, such as a restore, is honoured. An unreadable setting keeps the
  /// value already known.
  Future<void> _onSyncRequested(
    AppLockSyncRequested event,
    Emitter<AppLockState> emit,
  ) async {
    final enabled = await _biometricInitializer.isLockEnabled();
    if (enabled != null && !isClosed) {
      _biometricEnabled = enabled;
      _syncRecentsPrivacy();
    }
    // A fingerprint added or removed while away changes the lock
    // screen's "how it unlocks" line.
    if (!_biometricEnabled || isClosed) return;
    final method = await _biometricInitializer.unlockMethod();
    if (!isClosed && method != state.method) {
      emit(state.copyWith(method: method));
    }
  }

  /// A state with [status], keeping how the phone unlocks.
  AppLockState _at(AppLockStatus status, {String? errorMessage}) =>
      AppLockState(
        status: status,
        errorMessage: errorMessage,
        method: state.method,
      );

  @override
  void onChange(Change<AppLockState> change) {
    super.onChange(change);
    _syncRecentsPrivacy(change.nextState);
  }

  /// The recents thumbnail is hidden whenever the lock is on, unlocked or
  /// not: the app can be left inside the grace period.
  void _syncRecentsPrivacy([AppLockState? next]) {
    unawaited(
      _recentsPrivacy.update(
        protect: _biometricEnabled,
        authenticating: (next ?? state).isAuthenticating,
      ),
    );
  }
}
