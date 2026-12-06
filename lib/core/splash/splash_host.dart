import 'dart:async';

import 'package:flutter/widgets.dart';

import '../constants/app_motion.dart';
import '../feedback/app_haptics.dart';
import 'splash_plan.dart';
import 'splash_timeline.dart';
import 'splash_wheel.dart';

/// The launch animation, over the whole app (lock gate included).
///
/// Its first frame repeats the native launch frame, and it holds that frame
/// until [locked] says whether the app lock is on. Then it plays:
/// [SplashPlan.atStart] picks the version. The app builds and lays out
/// underneath from the first frame; Today's sections and the navigation bar
/// settle in through [SplashSettle], on the same clock. A tap skips to the
/// step-back. When it ends the overlay leaves the tree and [finished]
/// completes.
class SplashHost extends StatefulWidget {
  /// The version chosen before the first frame ([SplashPlan.choose]).
  final SplashVersion planned;

  /// Completes once the lock check is done: true when the app opens locked.
  final Future<bool> locked;

  /// Called when the full version starts (to record the day).
  final VoidCallback? onFullStarted;

  final Widget child;

  const SplashHost({
    super.key,
    required this.planned,
    required this.locked,
    required this.child,
    this.onFullStarted,
  });

  static Completer<void>? _finished;

  /// Completes when the launch animation has left the screen; at once when
  /// there is none. Launch-time prompts (the update dialog) wait for it.
  static Future<void> get finished => _finished?.future ?? Future.value();

  @override
  State<SplashHost> createState() => _SplashHostState();
}

/// The running animation, for [SplashSettle].
class SplashRun extends ChangeNotifier {
  SplashVersion? _version;
  double _t = 0;
  bool _done = false;

  /// How far group [index] of the app has settled (0 hidden, 1 in place).
  double settle(int index) {
    final v = _version;
    if (_done) return 1;
    if (v == null) return 0;
    return SplashTimeline.settle(v, _t, index);
  }

  void _start(SplashVersion v) {
    _version = v;
    notifyListeners();
  }

  void _tick(double t) {
    _t = t;
    notifyListeners();
  }

  void _end() {
    _done = true;
    notifyListeners();
  }
}

class _SplashHostState extends State<SplashHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final SplashRun _run = SplashRun();
  final Completer<void> _finished = Completer<void>();
  SplashVersion? _version;
  bool _firstFrame = false;
  bool? _locked;
  bool _hapticDone = false;
  bool _done = false;

  double get _ms =>
      _controller.value * SplashTimeline.duration(_version ?? widget.planned);

  @override
  void initState() {
    super.initState();
    SplashHost._finished = _finished;
    _controller = AnimationController(vsync: this)
      ..addListener(_onTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _end();
      });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _firstFrame = true;
      _maybeStart();
    });
    widget.locked.then(
      (locked) {
        _locked = locked;
        _maybeStart();
      },
      onError: (Object _) {
        _locked = true;
        _maybeStart();
      },
    );
  }

  void _maybeStart() {
    if (!mounted || _version != null || !_firstFrame || _locked == null) {
      return;
    }
    final v = SplashPlan.atStart(
      widget.planned,
      reducedMotion: AppMotion.isReduced(context),
      locked: _locked!,
    );
    setState(() => _version = v);
    if (v == SplashVersion.full) widget.onFullStarted?.call();
    _run._start(v);
    _controller.duration = Duration(
      milliseconds: SplashTimeline.duration(v).round(),
    );
    _controller.forward();
  }

  void _onTick() {
    final t = _ms;
    if (_version == SplashVersion.full &&
        !_hapticDone &&
        t >= SplashTimeline.hapticAt) {
      _hapticDone = true;
      AppHaptics.confirm();
    }
    _run._tick(t);
  }

  /// A tap jumps to the step-back. Skipping past the seat skips its haptic.
  void _skip() {
    final v = _version;
    if (v == null || _done) return;
    final to = SplashTimeline.skipTo(v);
    if (_ms >= to) return;
    _hapticDone = true;
    _controller.forward(from: to / SplashTimeline.duration(v));
  }

  void _end() {
    if (_done) return;
    _run._end();
    setState(() => _done = true);
    if (!_finished.isCompleted) _finished.complete();
  }

  @override
  void dispose() {
    _controller.dispose();
    _run.dispose();
    if (!_finished.isCompleted) _finished.complete();
    if (identical(SplashHost._finished, _finished)) SplashHost._finished = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = SplashColors.of(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
    return SplashScope(
      run: _run,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (!_done)
              ExcludeSemantics(
                child: GestureDetector(
                  key: const ValueKey('splash_overlay'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _skip,
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => CustomPaint(
                        size: Size.infinite,
                        painter: SplashPainter(
                          frame: SplashTimeline.frame(
                            _version ?? SplashVersion.reduced,
                            _version == null ? 0 : _ms,
                          ),
                          colors: colors,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Hands the running animation to [SplashSettle]s below.
class SplashScope extends InheritedWidget {
  final SplashRun run;

  const SplashScope({super.key, required this.run, required super.child});

  static SplashRun? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SplashScope>()?.run;

  @override
  bool updateShouldNotify(SplashScope old) => old.run != run;
}

/// One group of the app settling in at the end of the launch animation:
/// it fades in and rises [SplashTimeline.settleRise] pixels, group [index]
/// starting 24 ms after the one before. Without a launch animation above
/// (tests, previews) it is just its [child]; with one, its shape never
/// changes, so the child keeps its state when the animation ends.
class SplashSettle extends StatelessWidget {
  final int index;
  final Widget child;

  const SplashSettle({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final run = SplashScope.maybeOf(context);
    if (run == null) return child;
    return AnimatedBuilder(
      animation: run,
      child: child,
      builder: (context, child) {
        final p = run.settle(index);
        return Opacity(
          opacity: p,
          child: Transform.translate(
            offset: Offset(0, (1 - p) * SplashTimeline.settleRise),
            child: child,
          ),
        );
      },
    );
  }
}
