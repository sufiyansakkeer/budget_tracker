import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../settings/presentation/widgets/restore_backup_flow.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_event.dart';
import '../bloc/onboarding_state.dart';
import '../handoff/ready_hand_off.dart';
import '../widgets/amount_step_widget.dart';
import '../widgets/dates_step_widget.dart';
import '../widgets/onboarding_chrome.dart';
import '../widgets/ready_step_widget.dart';
import '../widgets/welcome_step_widget.dart';

/// Onboarding: Welcome, Amount, Dates and Ready (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §1 and §2.0).
///
/// The screen owns the flow: which step shows, the page move between
/// steps, the chrome above Amount, Dates and Ready ([OnboardingChrome]),
/// Back (on-screen and system), the restore flow, focus once a move has
/// settled, and what happens when the budget is created. Each step widget
/// documents what it gets from here.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The phone's own region: the app declares no supported locales, so
    // its resolved locale is always en_US and says nothing about where
    // the phone is.
    final countryCode =
        WidgetsBinding.instance.platformDispatcher.locale.countryCode;

    return BlocProvider<OnboardingBloc>(
      create: (context) =>
          getIt<OnboardingBloc>()
            ..add(OnboardingInitEvent(localeCountryCode: countryCode)),
      child: const _OnboardingView(),
    );
  }
}

class _OnboardingView extends StatefulWidget {
  const _OnboardingView();

  @override
  State<_OnboardingView> createState() => _OnboardingViewState();
}

/// The page move's delay before the incoming screen starts (no token).
const Duration _incomingDelay = Duration(milliseconds: 80);

/// How far the screens slide in the page move.
const double _moveShift = 24;

/// How far the chrome sinks as it leaves when Create starts.
const double _chromeLeaveShift = 6;

class _OnboardingViewState extends State<_OnboardingView>
    with TickerProviderStateMixin {
  /// The step on screen (or arriving).
  int _step = OnboardingStep.welcome;

  /// The step leaving during a page move, or null.
  int? _leaving;

  /// Whether the last move went forward (the leaving screen moves left).
  bool _forward = true;

  /// Where the leaving screen starts from: a move that interrupts another
  /// takes the arriving screen from where it was.
  double _leaveFromOpacity = 1;
  double _leaveFromX = 0;

  /// Whether each step was last reached going forward.
  final List<bool> _enteredForward = List.filled(OnboardingStep.count, true);

  /// Welcome has been left once: going back to it shows it at rest.
  bool _leftWelcome = false;

  /// A Ready row opened this step: its Continue (then "Done") and Back
  /// both come back to Ready.
  bool _returnToReady = false;

  /// The Ready row that opened the detour, tinted when Ready comes back.
  String? _openedRow;

  /// Bumped each time Ready comes back from a detour, so its tint plays.
  int _returns = 0;

  /// The page move: outgoing 0–160 ms on [AppMotion.lineIn], incoming
  /// 80–320 ms on [AppMotion.lineOut] (the spec §2.0).
  late final AnimationController _move;

  static final double _outEnd =
      AppMotion.crossFade.inMicroseconds /
      (_incomingDelay + AppMotion.medium).inMicroseconds;
  static final double _inStart =
      _incomingDelay.inMicroseconds /
      (_incomingDelay + AppMotion.medium).inMicroseconds;
  late final Curve _outCurve = Interval(0, _outEnd, curve: AppMotion.lineIn);
  late final Curve _inCurve = Interval(_inStart, 1, curve: AppMotion.lineOut);

  /// The chrome's presence: 0 on Welcome, 1 on the other steps.
  late final AnimationController _chromeIn;

  /// The chrome leaving once Create has started (0 = shown).
  late final AnimationController _chromeOut;

  /// The step the chrome shows (kept while it fades out over Welcome).
  int _chromeStep = OnboardingStep.amount;

  /// Each step's focus target: its heading, or Amount's key handler.
  final List<FocusNode> _focus = [
    for (var i = 0; i < OnboardingStep.count; i++)
      FocusNode(debugLabel: 'onboarding step $i'),
  ];

  @override
  void initState() {
    super.initState();
    _move = AnimationController(
      vsync: this,
      duration: _incomingDelay + AppMotion.medium,
      value: 1,
    )..addStatusListener(_onMoveStatus);
    _chromeIn = AnimationController(vsync: this);
    _chromeOut = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _move.dispose();
    _chromeIn.dispose();
    _chromeOut.dispose();
    for (final node in _focus) {
      node.dispose();
    }
    super.dispose();
  }

  void _onMoveStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() => _leaving = null);
    _focusStep();
  }

  /// Focuses the settled step's heading (or Amount itself, so a hardware
  /// keyboard types at once). Waits a frame, so the node is attached.
  void _focusStep() {
    final step = _step;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || step != _step || _leaving != null) return;
      final node = _focus[step];
      if (node.context != null) node.requestFocus();
    });
  }

  double _sign(bool forward) =>
      (forward ? 1.0 : -1.0) *
      (Directionality.of(context) == TextDirection.rtl ? -1 : 1);

  /// The arriving screen at move value [t]: opacity and x.
  (double, double) _incomingAt(double t) {
    final p = _inCurve.transform(t);
    return (p, _sign(_forward) * _moveShift * (1 - p));
  }

  /// The leaving screen at move value [t].
  (double, double) _outgoingAt(double t) {
    final p = _outCurve.transform(t);
    final x = -_sign(_forward) * _moveShift;
    return (
      _leaveFromOpacity + (0 - _leaveFromOpacity) * p,
      _leaveFromX + (x - _leaveFromX) * p,
    );
  }

  void _goTo(int target, {required bool forward}) {
    if (target == _step || target < 0 || target >= OnboardingStep.count) {
      return;
    }
    final reduced = AppMotion.isReduced(context);
    // A move that interrupts another takes the arriving screen from where
    // it is drawn now; the screen that was leaving is dropped.
    final (fromOpacity, fromX) = _move.isAnimating
        ? _incomingAt(_move.value)
        : (1.0, 0.0);
    final from = _step;
    setState(() {
      if (from == OnboardingStep.welcome) _leftWelcome = true;
      _enteredForward[target] = forward;
      _forward = forward;
      _step = target;
      if (target != OnboardingStep.welcome) _chromeStep = target;
      if (reduced) {
        _leaving = null;
      } else {
        _leaving = from;
        _leaveFromOpacity = fromOpacity;
        _leaveFromX = fromX;
      }
    });
    context.read<OnboardingBloc>().add(OnboardingPageChangedEvent(target));
    _moveChrome(target, reduced);
    if (reduced) {
      _move.value = 1;
      _focusStep();
    } else {
      _move.forward(from: 0);
    }
  }

  /// The chrome fades in leaving Welcome (160 ms after 80 ms, linear) and
  /// out going back to it (160 ms, [AppMotion.lineIn]).
  void _moveChrome(int target, bool reduced) {
    final shown = target == OnboardingStep.welcome ? 0.0 : 1.0;
    if (_chromeIn.value == shown && !_chromeIn.isAnimating) return;
    if (reduced) {
      _chromeIn.value = shown;
    } else if (shown == 1) {
      _chromeIn.animateTo(
        1,
        duration: _incomingDelay + AppMotion.crossFade,
        curve: Interval(
          _incomingDelay.inMicroseconds /
              (_incomingDelay + AppMotion.crossFade).inMicroseconds,
          1,
        ),
      );
    } else {
      _chromeIn.animateTo(
        0,
        duration: AppMotion.crossFade,
        curve: AppMotion.lineIn,
      );
    }
  }

  void _next() {
    if (_returnToReady && _step != OnboardingStep.ready) {
      _backToReady();
      return;
    }
    _goTo(_step + 1, forward: true);
  }

  /// Back ends a detour from Ready: Ready comes back, from the right,
  /// where it sits in the flow, with what was typed kept.
  void _back() {
    if (_returnToReady && _step != OnboardingStep.ready) {
      _backToReady();
      return;
    }
    _goTo(_step - 1, forward: false);
  }

  void _backToReady() {
    _returnToReady = false;
    _returns++;
    _goTo(OnboardingStep.ready, forward: true);
  }

  /// A Ready row ([row]): back to [step]; its Continue and Back return to
  /// Ready.
  void _edit(int step, String row) {
    if (_step != OnboardingStep.ready || step >= OnboardingStep.ready) return;
    _returnToReady = true;
    _openedRow = row;
    _goTo(step, forward: false);
  }

  /// A returning user restores their backup instead of making a budget;
  /// Restore runs exactly as in Settings, then onboarding ends.
  bool _restoring = false;

  Future<void> _restoreBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    void show(String message) => AppSnack.showOn(messenger, message);

    final settings = getIt<SettingsBloc>();
    try {
      final path = await RestoreBackupFlow.pickAndConfirm(
        context,
        preview: settings.restoreDataUseCase.preview,
      );
      if (path == null || !mounted) return;
      setState(() => _restoring = true);
      settings.add(SettingsRestoreEvent(path));
      final done = await settings.stream.firstWhere((s) => !s.isBusy);
      if (!mounted) return;
      if (done.errorMessage case final error?) {
        show(error);
        return;
      }
      context.read<OnboardingBloc>().add(const OnboardingRestoredEvent());
    } finally {
      await settings.close();
      if (mounted) setState(() => _restoring = false);
    }
  }

  void _onStatus(BuildContext context, OnboardingState state) {
    final onReady = _step == OnboardingStep.ready;
    switch (state.status) {
      case OnboardingStatus.success:
        AppHaptics.confirm();
        // Home's page is built once Ready's hand-off has played, under its
        // still layer, so that build never lands mid-animation.
        final router = GoRouter.of(context);
        ReadyHandOff.settled.then((_) {
          if (mounted) router.go(AppRouter.homePath);
        });
      case OnboardingStatus.loading:
        // Create has started: the chrome leaves with Ready's hand-off.
        if (onReady && !AppMotion.isReduced(context)) {
          _chromeOut.animateTo(
            1,
            duration: AppMotion.micro,
            curve: AppMotion.lineIn,
          );
        }
      case OnboardingStatus.failure:
        _chromeOut.animateTo(
          0,
          duration: AppMotion.respectReducedMotion(
            context,
            AppMotion.crossFade,
          ),
          curve: Curves.linear,
        );
        if (state.errorMessage case final message?) {
          AppSnack.show(context, message);
        }
      case OnboardingStatus.initial:
        break;
    }
  }

  Widget _page(int index) {
    final bloc = context.read<OnboardingBloc>();
    return switch (index) {
      OnboardingStep.welcome => WelcomeStepWidget(
        onContinue: _next,
        onRestore: _restoreBackup,
        isRestoring: _restoring,
        playArrival: !_leftWelcome,
        focusNode: _focus[index],
      ),
      OnboardingStep.amount => AmountStepWidget(
        onContinue: _next,
        detour: _returnToReady,
        focusNode: _focus[index],
      ),
      OnboardingStep.dates => DatesStepWidget(
        onContinue: _next,
        detour: _returnToReady,
        playEntrance: _enteredForward[index],
        focusNode: _focus[index],
      ),
      _ => ReadyStepWidget(
        onEdit: _edit,
        onCreate: () => bloc.add(const OnboardingSubmittedEvent()),
        changedRow: _returns > 0 ? (row: _openedRow, mark: _returns) : null,
        focusNode: _focus[index],
      ),
    };
  }

  /// A step in its slot: Welcome takes the whole height, the others sit
  /// under the chrome. The same wrappers whether it is arriving or
  /// leaving, so a step keeps its state when a move turns round.
  Widget _slot(int index, {required bool leaving}) {
    return Positioned(
      key: ValueKey(index),
      top: index == OnboardingStep.welcome ? 0 : OnboardingChrome.height,
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: leaving,
        child: ExcludeFocus(
          excluding: leaving,
          child: ExcludeSemantics(
            excluding: leaving,
            child: AnimatedBuilder(
              animation: _move,
              builder: (context, child) {
                final (opacity, x) = leaving
                    ? _outgoingAt(_move.value)
                    : _incomingAt(_move.value);
                return Opacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(x, 0),
                    child: child,
                  ),
                );
              },
              child: _page(index),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingBloc, OnboardingState>(
      // Only status transitions matter here; a failure stays in state, so
      // without this every later emit (e.g. changing page) re-showed the
      // same error SnackBar.
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: _onStatus,
      buildWhen: (prev, curr) => prev.status != curr.status,
      builder: (context, state) {
        // System Back moves one step back instead of leaving onboarding,
        // and does nothing while the budget is being created or a backup
        // restored (the chrome's Back rests then too).
        final creating =
            state.status == OnboardingStatus.loading ||
            state.status == OnboardingStatus.success;
        final busy = creating || _restoring;
        final leaving = _leaving;
        return PopScope(
          canPop: _step == OnboardingStep.welcome && !busy,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !busy && _step != OnboardingStep.welcome) _back();
          },
          child: Scaffold(
            body: AppPageBody(
              // The whole flow keeps to the content width on a tablet.
              padding: EdgeInsets.zero,
              builder: (context, padding) => SafeArea(
                minimum: padding,
                child: Stack(
                  children: [
                    if (leaving != null) _slot(leaving, leaving: true),
                    _slot(_step, leaving: false),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: OnboardingChrome.height,
                      child: _chrome(locked: creating),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _chrome({required bool locked}) {
    final onWelcome = _step == OnboardingStep.welcome;
    return IgnorePointer(
      ignoring: onWelcome,
      child: ExcludeFocus(
        excluding: onWelcome,
        child: ExcludeSemantics(
          excluding: onWelcome,
          child: AnimatedBuilder(
            animation: Listenable.merge([_chromeIn, _chromeOut]),
            builder: (context, child) {
              final out = _chromeOut.value;
              final opacity = (_chromeIn.value * (1 - out)).clamp(0.0, 1.0);
              return Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, _chromeLeaveShift * out),
                  child: child,
                ),
              );
            },
            child: OnboardingChrome(
              step: _chromeStep,
              onBack: _back,
              locked: locked,
            ),
          ),
        ),
      ),
    );
  }
}
