/// Monivo's lock in the outside window (IMPLEMENT.md §2.3): with App lock
/// on, nothing in the window opens (no card, no Quick add, nothing
/// recorded) until the person unlocks. Every opening asks again.
///
/// It runs the app's own [AppLockBloc] (the same prompt, the same rules),
/// and draws the app's lock words over the launcher. With App lock off it
/// shows nothing and the window opens at once: no lock screen flashes while
/// the setting is read. Back or "Not now" leaves without adding.
///
/// Motion: the lock screen fades in (180 ms lineOut) and, once unlocked,
/// fades away (160 ms lineIn) as the window's content arrives. Reduced
/// motion: at once.
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/biometric/app_lock_bloc.dart';
import '../../../core/biometric/app_lock_event.dart';
import '../../../core/biometric/app_lock_state.dart';
import '../../../core/biometric/biometric_gate_screen.dart';
import '../../../core/biometric/unlock_method.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/splash/splash_mark.dart';
import '../../../core/theme/line_type.dart';
import '../../../core/widgets/app_form_action_bar.dart';
import 'outside_window_copy.dart';

class OutsideLockGate extends StatefulWidget {
  /// A new bloc for this opening (closed by the gate).
  final AppLockBloc Function() createBloc;

  /// What the window shows once it may (unlocked, or no lock).
  final WidgetBuilder builder;

  /// Back or "Not now": the window closes, nothing added.
  final VoidCallback onCancel;

  const OutsideLockGate({
    super.key,
    required this.createBloc,
    required this.builder,
    required this.onCancel,
  });

  /// How long the lock screen takes to fade in.
  static const Duration fadeIn = Duration(milliseconds: 180);

  @override
  State<OutsideLockGate> createState() => _OutsideLockGateState();
}

class _OutsideLockGateState extends State<OutsideLockGate> {
  late final AppLockBloc _bloc = widget.createBloc()
    ..add(const AppStartLockCheck());

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.isReduced(context);
    return BlocProvider<AppLockBloc>.value(
      value: _bloc,
      child: BlocBuilder<AppLockBloc, AppLockState>(
        builder: (context, state) {
          final status = state.status;
          final open = status == AppLockStatus.unlocked;
          final checking = status == AppLockStatus.checking;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (open) Builder(builder: widget.builder),
              AnimatedSwitcher(
                duration: reduced ? Duration.zero : OutsideLockGate.fadeIn,
                reverseDuration: reduced ? Duration.zero : AppMotion.crossFade,
                switchInCurve: AppMotion.lineOut,
                switchOutCurve: AppMotion.lineIn,
                child: open || checking
                    ? const SizedBox.shrink(key: ValueKey('outsideOpen'))
                    : _LockPanel(
                        key: const ValueKey('outsideLock'),
                        state: state,
                        onUnlock: () => _bloc.add(const AppUnlockRequested()),
                        onCancel: widget.onCancel,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LockPanel extends StatelessWidget {
  final AppLockState state;
  final VoidCallback onUnlock;
  final VoidCallback onCancel;

  const _LockPanel({
    super.key,
    required this.state,
    required this.onUnlock,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final authenticating = state.isAuthenticating;
    final error = authenticating ? null : state.errorMessage;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onCancel();
      },
      child: Material(
        key: const Key('outsideLockGate'),
        color: theme.colorScheme.surface,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xxl,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    children: [
                      SplashMark(brightness: theme.brightness),
                      const SizedBox(height: AppSpacing.lg),
                      Semantics(
                        header: true,
                        child: Text(
                          BiometricGateScreen.heading,
                          style: LineType.sheetTitle.copyWith(color: ink),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        BiometricGateScreen.howItUnlocks(
                          state.method,
                          theme.platform,
                        ),
                        style: LineType.bodyLarge.copyWith(color: muted),
                        textAlign: TextAlign.center,
                      ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.smd),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              error,
                              style: LineType.bodyLarge.copyWith(
                                color: ink,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              AppFormActionBar(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      key: const Key('outsideUnlock'),
                      onPressed: authenticating ? null : onUnlock,
                      icon: Icon(_icon(state.method)),
                      label: Text(OutsideWindowCopy.unlock),
                    ),
                    TextButton(
                      key: const Key('outsideLockNotNow'),
                      onPressed: onCancel,
                      child: Text(OutsideWindowCopy.notNow),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _icon(UnlockMethod method) => switch (method) {
    UnlockMethod.fingerprint ||
    UnlockMethod.biometrics => Icons.fingerprint_rounded,
    UnlockMethod.face => Icons.face_unlock_rounded,
    UnlockMethod.screenLock => Icons.lock_outline_rounded,
  };
}
