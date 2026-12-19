import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/settings/presentation/bloc/theme/theme_bloc.dart';
import '../../features/settings/presentation/bloc/theme/theme_state.dart';
import '../../features/widgets/home_widget_service.dart';
import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../platform/system_ui_session.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../splash/splash_mark.dart';
import '../theme/line_type.dart';
import '../widgets/app_fade_swap.dart';
import '../widgets/app_form_action_bar.dart';
import '../widgets/app_window.dart';
import 'app_lock_bloc.dart';
import 'app_lock_event.dart';
import 'app_lock_state.dart';
import 'unlock_method.dart';
import '../../l10n/l10n.dart';

/// Full-screen gate shown while the application is locked.
///
/// This widget is purely presentational: it does NOT own the lock state. The
/// authoritative state lives in [AppLockBloc]. When the app comes back from
/// the background after [lockGracePeriod] the widget dispatches
/// [AppLockRequested] so the BLoC can re-lock, then [AppReturned] so a locked
/// app prompts at once; while it is running the gate simply reflects the
/// BLoC state.
///
/// The child (the real application) is only revealed when the BLoC status is
/// [AppLockStatus.unlocked]. The gate renders inside its own [MaterialApp]
/// (it sits above the router) but is themed from [ThemeBloc], so it matches
/// the user's palette and light/dark preference.
class BiometricGateScreen extends StatefulWidget {
  final Widget child;

  const BiometricGateScreen({super.key, required this.child});

  /// How long the app can be in the background (a quick look at a message,
  /// copying a number from another app) before it locks.
  static const Duration lockGracePeriod = Duration(seconds: 30);

  /// The lock screen's heading.
  static String get heading => L10n.current.lockHeading;

  /// The lock screen's "how it unlocks" line. With nothing enrolled the
  /// prompt uses the phone's own screen lock, which iOS calls the
  /// passcode.
  static String howItUnlocks(UnlockMethod method, TargetPlatform platform) {
    final t = L10n.current;
    return switch (method) {
      UnlockMethod.fingerprint => t.lockWithFingerprint,
      UnlockMethod.face => t.lockWithFace,
      UnlockMethod.biometrics => t.lockWithBiometrics,
      UnlockMethod.screenLock =>
        platform == TargetPlatform.iOS
            ? t.lockWithPasscode
            : t.lockWithScreenLock,
    };
  }

  @override
  State<BiometricGateScreen> createState() => _BiometricGateScreenState();
}

class _BiometricGateScreenState extends State<BiometricGateScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Kick off the initial lock check on app start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppLockBloc>().add(const AppStartLockCheck());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// When a lock was skipped because the app had opened a system screen
  /// itself (a file picker, the share sheet, the camera).
  ClockMark? _lockSkippedAt;

  /// When the user left the app (it went to the background).
  ClockMark? _leftAt;

  /// Covers the app while it is away with the lock on, so the app-switcher
  /// snapshot shows no figures even inside the grace period.
  bool _covered = false;

  /// Whether the gate covers the app (locked, or away with the lock on).
  bool get _hidden =>
      context.read<AppLockBloc>().state.status != AppLockStatus.unlocked ||
      _covered;

  // While the gate covers the app, Back and the predictive back gesture end
  // here. The gate observes the binding before the app below it (it is
  // created first), so neither ever reaches the hidden app's routes: they
  // would pop pages nobody can see.

  @override
  Future<bool> didPopRoute() => Future<bool>.value(mounted && _hidden);

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) =>
      mounted && _hidden;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bloc = context.read<AppLockBloc>();
    // Only leaving the app counts. `inactive` alone is a system prompt,
    // the notification shade or Control Center over the app; locking there
    // put every permission dialog and export behind the gate.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      // A system screen the app opened itself is not leaving the app:
      // locking there hid every export, import and restore result behind
      // the gate.
      if (SystemUiSession.isActive) {
        _lockSkippedAt ??= SystemUiSession.mark();
        return;
      }
      // Nor is the unlock prompt's own screen (Android's PIN pad).
      if (bloc.state.isAuthenticating) return;
      _leftAt ??= SystemUiSession.mark();
      if (bloc.lockEnabled && !_covered) setState(() => _covered = true);
    } else if (state == AppLifecycleState.resumed) {
      final skipped = _lockSkippedAt;
      final left = _leftAt;
      _lockSkippedAt = null;
      _leftAt = null;
      if (_covered) setState(() => _covered = false);
      // A system screen left open longer than a session allows locks on
      // return, so it is never a way around the lock. An ordinary trip
      // away locks after the grace period. The bloc decides whether the
      // lock is on at all. A clock set back counts as too long
      // (SystemUiSession.outlasted).
      if ((skipped != null &&
              SystemUiSession.outlasted(
                skipped,
                SystemUiSession.maxDuration,
              )) ||
          (left != null &&
              SystemUiSession.outlasted(
                left,
                BiometricGateScreen.lockGracePeriod,
              ))) {
        bloc.add(const AppLockRequested());
      }
      if (skipped != null || left != null) bloc.add(const AppReturned());
      bloc.add(const AppLockSyncRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AppLockBloc, AppLockState>(
      listenWhen: (previous, current) =>
          previous.status != AppLockStatus.unlocked &&
          current.status == AppLockStatus.unlocked,
      listener: (context, state) {
        final pending = consumePendingWidgetRoute();
        if (pending != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              AppRouter.openFromWidget(pending);
            } catch (e) {
              debugPrint('[error] Opening $pending from the widget: $e');
            }
          });
        }
      },
      builder: (context, state) {
        final locked = state.status != AppLockStatus.unlocked;
        final hidden = locked || _covered;
        final themeBloc = context.watch<ThemeBloc?>();
        final ThemeState? themeState = themeBloc?.state;

        // The real application stays mounted underneath the gate the whole
        // time. Unmounting it on lock would throw away every tab, scroll
        // position, route-scoped BLoC and open dialog, and every unlock would
        // then replay the cold-start skeletons. While locked the app is
        // off-stage: not painted (so nothing leaks into the app switcher),
        // not hit-testable, and its tickers are paused.
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Visibility(
                visible: !hidden,
                maintainState: true,
                child: widget.child,
              ),
              // Covering is instant so the content is hidden before the
              // system takes its app-switcher snapshot; unlocking (or coming
              // back inside the grace period) fades the gate away over the
              // already-restored app, which doesn't move.
              _GateExit(
                gate: hidden
                    ? KeyedSubtree(
                        key: const ValueKey('lock_gate'),
                        child: MaterialApp(
                          debugShowCheckedModeBanner: false,
                          theme: themeState == null
                              ? AppTheme.lightTheme
                              : AppTheme.buildLightTheme(themeState.palette),
                          darkTheme: themeState == null
                              ? AppTheme.darkTheme
                              : AppTheme.buildDarkTheme(themeState.palette),
                          themeMode:
                              themeState?.mode.toThemeMode() ??
                              ThemeMode.system,
                          // Colours change instantly (the spec).
                          themeAnimationDuration: Duration.zero,
                          // The app's language (Settings → Language), so
                          // the lock screen reads, and runs right to left,
                          // like the app it covers.
                          locale: themeState?.language.locale,
                          localizationsDelegates: L10n.delegates,
                          supportedLocales: L10n.supportedLocales,
                          // The lock screen has no AppBar either, so it needs
                          // the same status-bar annotation the main app
                          // applies.
                          builder: (context, child) =>
                              AnnotatedRegion<SystemUiOverlayStyle>(
                                value: AppTheme.systemOverlayStyle(
                                  Theme.of(context).brightness,
                                ),
                                child: L10nScope(
                                  child: child ?? const SizedBox.shrink(),
                                ),
                              ),
                          // Back stays on the gate: the guard sits on the
                          // gate's own route, so the gate's navigator tells
                          // the system it handles Back (predictive back
                          // included) and nothing pops.
                          home: PopScope(
                            key: const Key('lockGateBackGuard'),
                            canPop: false,
                            // Away inside the grace period: a plain surface,
                            // no lock screen to flash on a quick return.
                            child: locked
                                ? _LockScreenBody(
                                    state: state,
                                    onRetry: () {
                                      context.read<AppLockBloc>().add(
                                        const AppUnlockRequested(),
                                      );
                                    },
                                  )
                                : const Scaffold(body: SizedBox.expand()),
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The gate leaving: it fades out over [AppMotion.crossFade] on the exit
/// curve ([AppMotion.lineIn]) while the mark steps back to 92%, and the
/// app below stays still. Arriving is always instant, and so is leaving
/// under reduced motion.
class _GateExit extends StatefulWidget {
  /// The gate while the app is hidden; null once it shows.
  final Widget? gate;

  const _GateExit({required this.gate});

  /// The mark's scale at the end of the step-back (the splash's own).
  static const double markEndScale = 0.92;

  @override
  State<_GateExit> createState() => _GateExitState();
}

class _GateExitState extends State<_GateExit>
    with SingleTickerProviderStateMixin {
  // Made up front, never lazily: a gate disposed before it ever left
  // would otherwise create its ticker in dispose.
  late final AnimationController _leave;
  late final CurvedAnimation _eased;
  late final Animation<double> _opacity;
  late final Animation<double> _markScale;

  @override
  void initState() {
    super.initState();
    _leave = AnimationController(vsync: this, duration: AppMotion.crossFade)
      ..addStatusListener(_onStatus);
    _eased = CurvedAnimation(parent: _leave, curve: AppMotion.lineIn);
    _opacity = ReverseAnimation(_eased);
    _markScale = Tween<double>(
      begin: 1,
      end: _GateExit.markEndScale,
    ).animate(_eased);
  }

  /// The gate as last shown, while it leaves.
  Widget? _leaving;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _leaving = null);
    }
  }

  @override
  void didUpdateWidget(_GateExit old) {
    super.didUpdateWidget(old);
    if (widget.gate != null) {
      // Covering again (the app left mid-fade): back at once.
      _leaving = null;
      if (_leave.value != 0) _leave.value = 0;
    } else if (old.gate != null) {
      if (AppMotion.isReduced(context)) {
        _leaving = null;
      } else {
        _leaving = old.gate;
        _leave.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _eased.dispose();
    _leave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gate = widget.gate ?? _leaving;
    if (gate == null) return const SizedBox.shrink();
    // The same shape while shown and while leaving, so the gate keeps its
    // state into the fade.
    final leaving = widget.gate == null;
    return _GateLeave(
      markScale: _markScale,
      child: IgnorePointer(
        ignoring: leaving,
        child: ExcludeSemantics(
          excluding: leaving,
          child: FadeTransition(opacity: _opacity, child: gate),
        ),
      ),
    );
  }
}

/// Hands the leaving gate's mark scale to the lock screen inside it.
class _GateLeave extends InheritedWidget {
  final Animation<double> markScale;

  const _GateLeave({required this.markScale, required super.child});

  static Animation<double> markScaleOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GateLeave>()?.markScale ??
      kAlwaysCompleteAnimation;

  @override
  bool updateShouldNotify(_GateLeave old) => old.markScale != markScale;
}

class _LockScreenBody extends StatelessWidget {
  final AppLockState state;
  final VoidCallback onRetry;

  const _LockScreenBody({required this.state, required this.onRetry});

  /// The mark's top at large text, so the words have room; the match with
  /// the launch frame is given up there.
  static const double _largeTextMarkTop = 120;

  @override
  Widget build(BuildContext context) {
    // This context is *inside* the gate's MaterialApp, so Theme resolves to
    // the user's palette.
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ink = colorScheme.onSurface;
    final muted = colorScheme.onSurfaceVariant;
    final isAuthenticating = state.isAuthenticating;
    final isChecking = state.status == AppLockStatus.checking;

    // While the app is still deciding whether biometrics are required (a few
    // frames after launch) show a plain surface that continues the native
    // splash. Users without biometrics then never see a lock screen flash
    // before the dashboard fades in.
    if (isChecking) {
      return const Scaffold(body: SizedBox.expand());
    }

    // The mark sits where the native launch screen draws it: its disc
    // centred on the whole window. So a cold start goes from the launch
    // frame to the lock without a pixel moving.
    final media = MediaQuery.of(context);
    final launchTop = media.size.height / 2 - SplashMark.size / 2;
    final markTop = AppWindow.largeText(context)
        ? math.min(launchTop, _largeTextMarkTop)
        : launchTop;
    final error = isAuthenticating ? null : state.errorMessage;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        // The words flow under the mark and scroll above the pinned
        // button, so large text never clips.
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            math.max(0, markTop - media.padding.top),
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppWindow.detailMaxWidth,
              ),
              child: Column(
                children: [
                  ScaleTransition(
                    scale: _GateLeave.markScaleOf(context),
                    child: SplashMark(brightness: theme.brightness),
                  ),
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
                  // The failure fades into its own space below the words
                  // (spec §5: opacity, not size), in ink: crimson is only
                  // for over. Nothing sits under it, so nothing moves.
                  AppFadeSwap(
                    child: error == null
                        ? const SizedBox(
                            key: ValueKey('noLockError'),
                            width: double.infinity,
                          )
                        : Padding(
                            key: const ValueKey('lockError'),
                            padding: const EdgeInsets.only(top: AppSpacing.smd),
                            // Announced when it appears. The icon sits in
                            // the text, so a wrapped line reads as one
                            // sentence under the centred first line.
                            child: Semantics(
                              liveRegion: true,
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: Padding(
                                        padding:
                                            const EdgeInsetsDirectional.only(
                                              end: AppSpacing.xs,
                                            ),
                                        child: Icon(
                                          Icons.error_outline_rounded,
                                          size: AppSizes.iconSm,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                    TextSpan(text: error),
                                  ],
                                ),
                                style: LineType.bodyLarge.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      // The one action, in thumb reach. The system prompt opens by itself
      // on arrival, so this is for trying again; it rests while the prompt
      // is open. No spinner: the system prompt is the activity.
      bottomNavigationBar: AppFormActionBar(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isAuthenticating ? null : onRetry,
            icon: Icon(_buttonIcon(state.method)),
            label: Text(L10n.current.lockUnlock),
          ),
        ),
      ),
    );
  }

  static IconData _buttonIcon(UnlockMethod method) => switch (method) {
    UnlockMethod.fingerprint ||
    UnlockMethod.biometrics => Icons.fingerprint_rounded,
    UnlockMethod.face => Icons.face_unlock_rounded,
    UnlockMethod.screenLock => Icons.lock_outline_rounded,
  };
}
