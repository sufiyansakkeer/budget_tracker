import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_motion.dart';

/// The kinds of screen change the app makes, each with its own motion.
///
/// * [sharedAxisHorizontal] — drilling into a detail or list screen: the new
///   page slides in a little from the right while the old one eases left.
/// * [sharedAxisVertical] — a step "down" in a flow: slides up slightly.
/// * [fadeScale] — a modal-like screen (add/edit forms): fades and scales in
///   over the current screen, which stays put.
/// * [fadeThrough] — switching between peers (bottom-navigation tabs).
enum AppTransition {
  sharedAxisHorizontal,
  sharedAxisVertical,
  fadeScale,
  fadeThrough,
}

/// Builds go_router pages and imperative routes with the app's transitions.
///
/// Durations are short ([AppMotion.page] in, [AppMotion.standard] out),
/// pages shift [AppMotion.navShift] dp on the spec's curves, and
/// every transition collapses to an instant switch when the platform asks
/// for reduced motion.
class AppPageTransitions {
  AppPageTransitions._();

  /// A [Page] for a [GoRoute.pageBuilder].
  static Page<T> page<T>({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
    AppTransition transition = AppTransition.sharedAxisHorizontal,
  }) {
    final reduce = AppMotion.isReduced(context);
    return CustomTransitionPage<T>(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: state.pathParameters,
      restorationId: state.pageKey.value,
      child: child,
      transitionDuration: reduce ? Duration.zero : AppMotion.page,
      reverseTransitionDuration: reduce ? Duration.zero : AppMotion.standard,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (reduce) return child;
        return buildTransition(
          transition,
          animation,
          secondaryAnimation,
          child,
        );
      },
    );
  }

  /// A [PageRoute] for imperative `Navigator.push` calls.
  static PageRoute<T> route<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    AppTransition transition = AppTransition.sharedAxisHorizontal,
  }) {
    final reduce = AppMotion.isReduced(context);
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionDuration: reduce ? Duration.zero : AppMotion.page,
      reverseTransitionDuration: reduce ? Duration.zero : AppMotion.standard,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (reduce) return child;
        return buildTransition(
          transition,
          animation,
          secondaryAnimation,
          child,
        );
      },
    );
  }

  /// Applies [transition] to [child].
  ///
  /// [animation] drives this page entering/leaving; [secondaryAnimation]
  /// drives this page being covered/uncovered by the next one.
  static Widget buildTransition(
    AppTransition transition,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    switch (transition) {
      case AppTransition.sharedAxisHorizontal:
        return _sharedAxis(
          animation,
          secondaryAnimation,
          child,
          enterFrom: const Offset(AppMotion.navShift, 0),
          exitTo: const Offset(-AppMotion.navShift, 0),
        );
      case AppTransition.sharedAxisVertical:
        return _sharedAxis(
          animation,
          secondaryAnimation,
          child,
          enterFrom: const Offset(0, AppMotion.navShift),
          exitTo: const Offset(0, -AppMotion.navShift / 2),
        );
      case AppTransition.fadeScale:
        final eased = animation.drive(CurveTween(curve: AppMotion.lineOut));
        return FadeTransition(
          opacity: animation.drive(
            CurveTween(curve: const Interval(0, 0.7, curve: AppMotion.lineOut)),
          ),
          child: ScaleTransition(
            scale: eased.drive(Tween<double>(begin: 0.94, end: 1)),
            child: child,
          ),
        );
      case AppTransition.fadeThrough:
        // Outgoing fades first, incoming fades and settles in after it.
        final incoming = animation.drive(
          CurveTween(curve: const Interval(0.3, 1, curve: AppMotion.lineOut)),
        );
        final outgoing = ReverseAnimation(
          secondaryAnimation.drive(
            CurveTween(curve: const Interval(0, 0.3, curve: AppMotion.lineIn)),
          ),
        );
        return FadeTransition(
          opacity: outgoing,
          child: FadeTransition(
            opacity: incoming,
            child: ScaleTransition(
              scale: incoming.drive(Tween<double>(begin: 0.96, end: 1)),
              child: child,
            ),
          ),
        );
    }
  }

  static Widget _sharedAxis(
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child, {
    required Offset enterFrom,
    required Offset exitTo,
  }) {
    final enter = animation.drive(CurveTween(curve: AppMotion.lineOut));
    final enterFade = animation.drive(
      CurveTween(curve: const Interval(0, 0.6, curve: AppMotion.lineOut)),
    );
    final cover = secondaryAnimation.drive(CurveTween(curve: AppMotion.lineIn));
    final coverFade = ReverseAnimation(
      secondaryAnimation.drive(
        CurveTween(curve: const Interval(0, 0.6, curve: AppMotion.lineIn)),
      ),
    );

    return _Shift(
      animation: cover.drive(Tween<Offset>(begin: Offset.zero, end: exitTo)),
      child: FadeTransition(
        opacity: coverFade,
        child: _Shift(
          animation: enter.drive(
            Tween<Offset>(begin: enterFrom, end: Offset.zero),
          ),
          child: FadeTransition(opacity: enterFade, child: child),
        ),
      ),
    );
  }
}

/// Moves [child] by a fixed distance in logical pixels (spec §5: pages
/// shift 16 dp whatever the screen width), mirrored in right-to-left
/// layouts. Transform only.
class _Shift extends AnimatedWidget {
  final Widget child;

  const _Shift({required Animation<Offset> animation, required this.child})
    : super(listenable: animation);

  @override
  Widget build(BuildContext context) {
    final o = (listenable as Animation<Offset>).value;
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    return Transform.translate(
      offset: Offset(rtl ? -o.dx : o.dx, o.dy),
      child: child,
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
/// Every slot keeps the same wrapper chain in every state (Offstage,
/// IgnorePointer, ExcludeFocus, ExcludeSemantics, AnimatedBuilder, Opacity,
/// Transform, RepaintBoundary, TickerMode): swapping a wrapper in or out
/// would remount the branch's Navigator and lose the tab's state.
class FadeThroughBranchContainer extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  const FadeThroughBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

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

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _previous != null) {
      setState(() => _previous = null);
    }
  }

  @override
  void didUpdateWidget(covariant FadeThroughBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != _current) _switchTo(widget.currentIndex);
  }

  void _switchTo(int index) {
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _Branch(
            // Slots keep their position and widget type in every state so a
            // change of role never remounts the branch's Navigator.
            active: i == _current,
            visible: i == _current || i == _previous,
            animation: _controller,
            motion: i == _current
                ? _incoming
                : i == _previous
                ? _outgoing
                : const _BranchMotion.hidden(),
            child: widget.children[i],
          ),
      ],
    );
  }
}

/// Opacity and sideways offset of one branch over a change, sampled by
/// progress.
class _BranchMotion {
  final double opacityFrom;
  final double opacityTo;
  final double dxFrom;
  final double dxTo;
  final Curve curve;

  const _BranchMotion({
    required this.opacityFrom,
    required this.opacityTo,
    required this.dxFrom,
    required this.dxTo,
    required this.curve,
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

  double opacityAt(double t) => _lerp(opacityFrom, opacityTo, _eased(t));

  double dxAt(double t) => _lerp(dxFrom, dxTo, _eased(t));

  double _eased(double t) => curve.transform(t.clamp(0.0, 1.0));

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

class _Branch extends StatelessWidget {
  final bool active;
  final bool visible;
  final Animation<double> animation;
  final _BranchMotion motion;
  final Widget child;

  const _Branch({
    required this.active,
    required this.visible,
    required this.animation,
    required this.motion,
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
            child: AnimatedBuilder(
              animation: animation,
              child: RepaintBoundary(
                child: TickerMode(enabled: active, child: child),
              ),
              // The wrapper structure is identical on every frame (an
              // Opacity of 1 and an offset of 0 are free); swapping wrappers
              // in and out would remount the branch's Navigator.
              builder: (context, child) => Opacity(
                opacity: motion.opacityAt(animation.value),
                child: Transform.translate(
                  offset: Offset(motion.dxAt(animation.value), 0),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
