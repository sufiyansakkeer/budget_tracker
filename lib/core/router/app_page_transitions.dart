import 'package:flutter/cupertino.dart' show CupertinoRouteTransitionMixin;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_motion.dart';
import '../navigation/tab_back_gesture.dart';

/// How a page arrives.
///
/// * [platform] — every screen there is a way back from: the platform's own
///   page transition, with its back gesture. On iOS the page slides in from
///   the edge and can be swiped back from it; on Android it zooms in and
///   follows the predictive back gesture.
/// * [fadeThrough] — a swap with nothing to go back to (onboarding and the
///   app shell): the new page fades and settles in after the old one fades.
enum AppTransition { platform, fadeThrough }

/// Builds go_router pages and imperative routes with the app's transitions.
///
/// Pages arrive over [AppMotion.page] (300 ms) and leave over
/// [AppMotion.standard] (200 ms), the spec's limits, whatever the platform
/// transition would take on its own. Only transform and opacity change.
/// With reduced motion every page swaps at once; a back gesture still
/// follows the finger, since that motion is the user's own.
class AppPageTransitions {
  AppPageTransitions._();

  /// The platform transitions [AppTransition.platform] uses, with their back
  /// gestures: predictive back on Android (it zooms like Android's own pages
  /// when Back is a button), the edge swipe on iOS and macOS.
  ///
  /// The theme names the same builders, timed to the spec (in over
  /// [AppMotion.page], out over [AppMotion.standard]), so a route that takes
  /// its timing from the theme instead of an [AppPage] keeps the limits too.
  static const PageTransitionsTheme platformTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _PredictiveBackBuilder(),
      TargetPlatform.iOS: _CupertinoBuilder(),
      TargetPlatform.macOS: _CupertinoBuilder(),
      TargetPlatform.linux: _ZoomBuilder(),
      TargetPlatform.windows: _ZoomBuilder(),
      TargetPlatform.fuchsia: _ZoomBuilder(),
    },
  );

  /// A [Page] for a [GoRoute.pageBuilder].
  static Page<T> page<T>({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
    AppTransition transition = AppTransition.platform,
  }) {
    return AppPage<T>(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: state.pathParameters,
      restorationId: state.pageKey.value,
      transition: transition,
      reduceMotion: AppMotion.isReduced(context),
      child: child,
    );
  }

  /// A [PageRoute] for imperative `Navigator.push` calls.
  static PageRoute<T> route<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    AppTransition transition = AppTransition.platform,
  }) {
    return AppPageRoute<T>(
      builder: builder,
      transition: transition,
      reduceMotion: AppMotion.isReduced(context),
    );
  }

  /// The fade-through arrival: the incoming page waits out the first 30 %
  /// of [animation], then fades in and settles from 96 % on the ease-out
  /// curve.
  static Widget fadeThroughIn(Animation<double> animation, Widget child) {
    final incoming = animation.drive(
      CurveTween(curve: const Interval(0.3, 1, curve: AppMotion.lineOut)),
    );
    return FadeTransition(
      opacity: incoming,
      child: ScaleTransition(
        scale: incoming.drive(Tween<double>(begin: 0.96, end: 1)),
        child: child,
      ),
    );
  }
}

/// A page shown with [AppPageRoute]: the platform's transition and back
/// gesture, or a fade-through ([AppTransition]).
class AppPage<T> extends Page<T> {
  final Widget child;
  final AppTransition transition;

  /// Whether the platform asked for reduced motion when the page was built.
  final bool reduceMotion;

  const AppPage({
    required this.child,
    this.transition = AppTransition.platform,
    this.reduceMotion = false,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  @override
  Route<T> createRoute(BuildContext context) => AppPageRoute<T>._page(this);
}

/// The app's page route (see [AppPageTransitions]).
///
/// A [AppTransition.platform] route uses
/// [AppPageTransitions.platformTransitions], so the iOS edge swipe and
/// Android's predictive back work on it, on the app's own durations. A
/// [AppTransition.fadeThrough] route fades in; once on screen it is covered
/// and uncovered with the same platform motion as any other page, so a back
/// gesture on the page above it reveals it as the platform does.
class AppPageRoute<T> extends PageRoute<T> {
  final WidgetBuilder? _builder;
  final AppTransition _transition;
  final bool _reduceMotion;

  AppPageRoute({
    required WidgetBuilder builder,
    AppTransition transition = AppTransition.platform,
    bool reduceMotion = false,
    super.settings,
  }) : _builder = builder,
       _transition = transition,
       _reduceMotion = reduceMotion;

  AppPageRoute._page(AppPage<T> page)
    : _builder = null,
      _transition = page.transition,
      _reduceMotion = page.reduceMotion,
      super(settings: page);

  AppPage<T>? get _page {
    final s = settings;
    return s is AppPage<T> ? s : null;
  }

  /// How this route arrives.
  AppTransition get transition => _page?.transition ?? _transition;

  @override
  Duration get transitionDuration =>
      _reduceMotion ? Duration.zero : AppMotion.page;

  @override
  Duration get reverseTransitionDuration =>
      _reduceMotion ? Duration.zero : AppMotion.standard;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  String get debugLabel => '${super.debugLabel}(${settings.name})';

  /// Moves aside only for another page that moves with the platform;
  /// dialogs and sheets open over a page that stays still.
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) {
    return switch (nextRoute) {
      AppPageRoute(:final transition) => transition == AppTransition.platform,
      MaterialRouteTransitionMixin(:final fullscreenDialog) ||
      CupertinoRouteTransitionMixin(
        :final fullscreenDialog,
      ) => !fullscreenDialog,
      _ => false,
    };
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = _page;
    final content = page != null ? page.child : _builder!(context);
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: content,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (transition == AppTransition.platform) {
      return AppPageTransitions.platformTransitions.buildTransitions<T>(
        this,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    // Fade-through: arrives on its own fade, then is covered with the
    // platform's motion (its own arrival counts as done for that).
    final arriving = _reduceMotion
        ? child
        : AppPageTransitions.fadeThroughIn(animation, child);
    return AppPageTransitions.platformTransitions.buildTransitions<T>(
      this,
      context,
      kAlwaysCompleteAnimation,
      secondaryAnimation,
      arriving,
    );
  }
}

/// Container for [StatefulShellRoute] branches that plays the shared-axis
/// tab change (spec §5 demo 6) instead of snapping like an [IndexedStack].
///
/// The leaving page moves 16 dp toward the start and fades out over 80 ms
/// on the ease-in curve ([AppMotion.lineIn]); then the arriving page moves
/// in from 16 dp toward the end and fades in over 120 ms on the ease-out
/// curve ([AppMotion.lineOut]). Only transform and opacity change. The
/// dock's tab mark switches between the two moves.
///
/// Every branch stays mounted in its own slot of a [Stack], so each tab keeps
/// its scroll position, navigation stack and BLoCs. Only two branches are
/// ever painted: the one leaving and the one arriving; every other branch is
/// [Offstage] (kept alive, not painted, not hit-testable).
///
/// The leaving page is hidden from screen readers ([ExcludeSemantics]) from
/// the first frame of the change, and ignores pointers and focus at once;
/// the arriving page gets all three back at once.
///
/// Rapid re-targeting (tapping several tabs quickly) starts each new change
/// from where the pages are, so nothing ever jumps back to fully opaque or
/// fully transparent mid-flight. Reduced motion swaps tabs instantly.
///
/// Android's predictive back previews the way home ([TabBackGesture]):
/// while the user swipes back on the root of another tab, Today shows
/// behind it and the tab shrinks over it, with e = ease-out(progress):
/// 10 dp × e toward the swipe, scale 1 − 0.08 × e and 24 dp × e corners.
/// Let go and the tab carries on toward the swipe (48 dp, scale 0.9, gone
/// by 60 % of [AppMotion.navOut] + 40 ms) while Today stays settled; slide
/// back and the shell eases the progress back to 0. Reduced motion has no
/// preview (the shell does not claim the gesture).
///
/// Every slot keeps the same wrapper chain in every state (Offstage,
/// IgnorePointer, ExcludeFocus, ExcludeSemantics, FadeTransition,
/// AnimatedBuilder, Transform, ClipRRect, RepaintBoundary, TickerMode):
/// swapping a wrapper in or out would remount the branch's Navigator and
/// lose the tab's state.
class FadeThroughBranchContainer extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  /// The back gesture to preview; the app's own by default.
  final TabBackGesture? backGesture;

  const FadeThroughBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
    this.backGesture,
  });

  /// The tab Back previews: Today.
  static const int home = 0;

  /// The committed tab's exit: [AppMotion.standard] in all, of which it
  /// moves for the first 60 % and is gone by 36 %.
  static const double commitMove = 0.6;
  static const double commitFade = 0.36;

  /// Fraction of the change spent moving the leaving page out.
  static final double outgoingFraction =
      AppMotion.navOut.inMicroseconds /
      (AppMotion.navOut + AppMotion.navIn).inMicroseconds;

  @override
  State<FadeThroughBranchContainer> createState() =>
      _FadeThroughBranchContainerState();
}

class _FadeThroughBranchContainerState extends State<FadeThroughBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.navOut + AppMotion.navIn,
    value: 1,
  );

  late int _current = widget.currentIndex;
  int? _previous;

  /// Motion of the arriving tab for the change in flight.
  _BranchMotion _incoming = const _BranchMotion.settled();

  /// Motion of the leaving tab for the change in flight.
  _BranchMotion _outgoing = const _BranchMotion.hidden();

  TabBackGesture get _back => widget.backGesture ?? TabBackGesture.instance;

  /// Whether Today shows behind the current tab for a back preview.
  bool _previewing = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onStatus);
    _back.addListener(_onBack);
  }

  void _onBack() {
    // Held through a commit until the switch home lands.
    final previewing =
        (_back.previewing || _back.committed) &&
        _current != FadeThroughBranchContainer.home &&
        !AppMotion.isReduced(context);
    if (previewing != _previewing) setState(() => _previewing = previewing);
  }

  /// The back preview's shape for the current tab at [progress].
  _Shape _previewShape(double progress) {
    final e = AppMotion.lineOut.transform(progress);
    final side = _back.fromLeft ? 1.0 : -1.0;
    return _Shape(dx: side * 10 * e, scale: 1 - 0.08 * e, radius: 24 * e);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _previous != null) {
      setState(() => _previous = null);
    }
  }

  @override
  void didUpdateWidget(covariant FadeThroughBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldBack = oldWidget.backGesture ?? TabBackGesture.instance;
    if (!identical(oldBack, _back)) {
      oldBack.removeListener(_onBack);
      _back.addListener(_onBack);
    }
    if (widget.currentIndex != _current) _switchTo(widget.currentIndex);
  }

  void _switchTo(int index) {
    if (_back.committed &&
        index == FadeThroughBranchContainer.home &&
        _previewing) {
      _commitHome();
      return;
    }
    _previewing = false;
    if (AppMotion.isReduced(context)) {
      setState(() {
        _previous = null;
        _current = index;
        _incoming = const _BranchMotion.settled();
        _outgoing = const _BranchMotion.hidden();
      });
      _controller.value = 1;
      return;
    }

    // Start-to-end in reading order: the leaving page moves toward the
    // start, the arriving one comes from the end.
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final shift = rtl ? -AppMotion.navShift : AppMotion.navShift;

    final t = _controller.value;
    // Where each slot is *right now*, so a retarget mid-flight continues
    // from the visible state instead of snapping.
    final currentOpacity = _incoming.opacityAt(t);
    final currentDx = _incoming.dxAt(t);
    final previousOpacity = _outgoing.opacityAt(t);
    final previousDx = _outgoing.dxAt(t);

    final leaving = _current;
    final wasLeaving = _previous;

    // Bouncing straight back to the tab that is still moving out picks it
    // up from where it is rather than from the far side.
    final bounce = index == wasLeaving;
    final fromOpacity = bounce ? previousOpacity : 0.0;
    final fromDx = bounce ? previousDx : shift;

    final split = FadeThroughBranchContainer.outgoingFraction;
    setState(() {
      _previous = leaving;
      _current = index;
      _outgoing = _BranchMotion(
        opacityFrom: currentOpacity,
        opacityTo: 0,
        dxFrom: currentDx,
        dxTo: -shift,
        curve: Interval(0, split, curve: AppMotion.lineIn),
      );
      _incoming = _BranchMotion(
        opacityFrom: fromOpacity,
        opacityTo: 1,
        dxFrom: fromDx,
        dxTo: 0,
        curve: Interval(split, 1, curve: AppMotion.lineOut),
      );
    });

    _controller.forward(from: 0);
  }

  /// Back let go: the tab carries on from the preview's shape toward the
  /// swipe and fades, while Today, already behind it, stays settled.
  void _commitHome() {
    final from = _previewShape(_back.progress);
    final side = _back.fromLeft ? 1.0 : -1.0;
    setState(() {
      _previewing = false;
      _previous = _current;
      _current = FadeThroughBranchContainer.home;
      _incoming = const _BranchMotion.settled();
      _outgoing = _BranchMotion(
        opacityFrom: 1,
        opacityTo: 0,
        dxFrom: from.dx,
        dxTo: side * 48,
        scaleFrom: from.scale,
        scaleTo: 0.9,
        radiusFrom: from.radius,
        radiusTo: 24,
        curve: const Interval(
          0,
          FadeThroughBranchContainer.commitMove,
          curve: AppMotion.lineIn,
        ),
        opacityCurve: const Interval(
          0,
          FadeThroughBranchContainer.commitFade,
          curve: AppMotion.lineIn,
        ),
      );
    });
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _back.removeListener(_onBack);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const home = FadeThroughBranchContainer.home;
    // Today behind the current tab, settled, while Back previews it.
    final behind = _previewing && _current != home && _previous != home;
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _Branch(
            // Slots keep their position and widget type in every state so a
            // change of role never remounts the branch's Navigator.
            active: i == _current,
            visible: i == _current || i == _previous || (behind && i == home),
            animation: _controller,
            motion: i == _current
                ? _incoming
                : i == _previous
                ? _outgoing
                : behind && i == home
                ? const _BranchMotion.settled()
                : const _BranchMotion.hidden(),
            preview: _previewing && i == _current
                ? () => _previewShape(_back.progress)
                : null,
            previewListenable: _back,
            child: widget.children[i],
          ),
      ],
    );
  }
}

/// A branch's sideways offset, scale and corner radius.
class _Shape {
  final double dx;
  final double scale;
  final double radius;

  const _Shape({required this.dx, this.scale = 1, this.radius = 0});
}

/// Opacity and sideways offset of one branch over a change, sampled by
/// progress.
class _BranchMotion {
  final double opacityFrom;
  final double opacityTo;
  final double dxFrom;
  final double dxTo;
  final double scaleFrom;
  final double scaleTo;
  final double radiusFrom;
  final double radiusTo;
  final Curve curve;

  /// The fade's own timing, when it differs from the move's.
  final Curve? opacityCurve;

  const _BranchMotion({
    required this.opacityFrom,
    required this.opacityTo,
    required this.dxFrom,
    required this.dxTo,
    this.scaleFrom = 1,
    this.scaleTo = 1,
    this.radiusFrom = 0,
    this.radiusTo = 0,
    required this.curve,
    this.opacityCurve,
  });

  /// Fully visible and at rest.
  const _BranchMotion.settled()
    : this(
        opacityFrom: 1,
        opacityTo: 1,
        dxFrom: 0,
        dxTo: 0,
        curve: Curves.linear,
      );

  /// Fully transparent and at rest.
  const _BranchMotion.hidden()
    : this(
        opacityFrom: 0,
        opacityTo: 0,
        dxFrom: 0,
        dxTo: 0,
        curve: Curves.linear,
      );

  double opacityAt(double t) => _lerp(
    opacityFrom,
    opacityTo,
    (opacityCurve ?? curve).transform(t.clamp(0.0, 1.0)),
  );

  /// [opacityAt] as an [Animatable], for a [FadeTransition].
  Animatable<double> get opacity => Tween<double>(
    begin: opacityFrom,
    end: opacityTo,
  ).chain(CurveTween(curve: opacityCurve ?? curve));

  double dxAt(double t) => _lerp(dxFrom, dxTo, _eased(t));

  _Shape shapeAt(double t) {
    final e = _eased(t);
    return _Shape(
      dx: _lerp(dxFrom, dxTo, e),
      scale: _lerp(scaleFrom, scaleTo, e),
      radius: _lerp(radiusFrom, radiusTo, e),
    );
  }

  double _eased(double t) => curve.transform(t.clamp(0.0, 1.0));

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

class _Branch extends StatelessWidget {
  final bool active;
  final bool visible;
  final Animation<double> animation;
  final _BranchMotion motion;

  /// The back preview's shape, read each frame, while it shows.
  final _Shape Function()? preview;
  final Listenable previewListenable;
  final Widget child;

  const _Branch({
    required this.active,
    required this.visible,
    required this.animation,
    required this.motion,
    required this.preview,
    required this.previewListenable,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // The fade and move sit *outside* TickerMode so the outgoing tab can
    // still animate away after its own tickers are paused. RepaintBoundary
    // keeps the two tabs' repaints independent while both are on screen.
    return Offstage(
      offstage: !visible,
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeFocus(
          excluding: !active,
          // The leaving page is never read out (spec §6, round-6 defect).
          child: ExcludeSemantics(
            excluding: !active,
            // The wrapper structure is identical on every frame (an
            // opacity of 1 and an offset of 0 are free); swapping wrappers
            // in and out would remount the branch's Navigator. The fade
            // sets its layer's opacity directly, with no rebuild per frame.
            child: FadeTransition(
              opacity: animation.drive(motion.opacity),
              child: AnimatedBuilder(
                animation: Listenable.merge([animation, previewListenable]),
                child: RepaintBoundary(
                  child: TickerMode(enabled: active, child: child),
                ),
                builder: (context, child) {
                  final shape =
                      preview?.call() ?? motion.shapeAt(animation.value);
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.translationValues(shape.dx, 0, 0)
                      ..multiply(
                        Matrix4.diagonal3Values(shape.scale, shape.scale, 1),
                      ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(shape.radius),
                      clipBehavior: shape.radius > 0
                          ? Clip.antiAlias
                          : Clip.none,
                      child: child,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// The platform builders at the spec's durations ([AppPageTransitions
// .platformTransitions]).

class _PredictiveBackBuilder extends PredictiveBackPageTransitionsBuilder {
  const _PredictiveBackBuilder();

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Duration get reverseTransitionDuration => AppMotion.standard;
}

class _CupertinoBuilder extends CupertinoPageTransitionsBuilder {
  const _CupertinoBuilder();

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Duration get reverseTransitionDuration => AppMotion.standard;
}

class _ZoomBuilder extends ZoomPageTransitionsBuilder {
  const _ZoomBuilder();

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Duration get reverseTransitionDuration => AppMotion.standard;
}
