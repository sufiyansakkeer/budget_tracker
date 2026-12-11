import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../constants/app_motion.dart';

/// Cross-fades between loading / loaded / empty / error views.
///
/// Give each branch a distinct [Key] (e.g. `ValueKey('loading')`) so the
/// switcher knows when the state actually changed.
///
/// A state nobody saw is not faded out: when the view being replaced was
/// never painted, or was on screen for no more than one frame ([glimpse]),
/// the new view takes its place at once. A detail screen whose data arrives
/// while it is still being pushed then shows its content with the push,
/// instead of fading it in behind it.
class AppStateSwitcher extends StatefulWidget {
  final Widget child;
  final Duration? duration;

  const AppStateSwitcher({super.key, required this.child, this.duration});

  /// How long a view may have been on screen and still count as unseen:
  /// one frame at 60 Hz, with room for timing jitter.
  static const Duration glimpse = Duration(milliseconds: 20);

  /// Whether [context] sits in a switcher's view, whose arrival the
  /// switcher already moves in: a view inside one adds no entrance of its
  /// own.
  static bool isAround(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SwitcherScope>() != null;

  @override
  State<AppStateSwitcher> createState() => _AppStateSwitcherState();
}

class _AppStateSwitcherState extends State<AppStateSwitcher> {
  /// Bumped for every instant switch: a new [AnimatedSwitcher] shows the
  /// new view with nothing fading out under it.
  int _generation = 0;

  /// Counts the views shown, so a paint noted for one view is never
  /// credited to the next.
  int _viewId = 0;

  /// The time stamp of the first frame that painted the current view; null
  /// until one has.
  Duration? _paintedAt;

  /// Whether the last build switched instantly (hidden tab or reduced
  /// motion).
  bool _instant = false;

  @override
  void initState() {
    super.initState();
    _notePaint();
  }

  void _notePaint() {
    final id = _viewId;
    SchedulerBinding.instance.addPostFrameCallback((timeStamp) {
      if (!mounted || id != _viewId) return;
      _paintedAt ??= timeStamp;
    });
  }

  @override
  void didUpdateWidget(covariant AppStateSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (Widget.canUpdate(oldWidget.child, widget.child)) return;
    final paintedAt = _paintedAt;
    final unseen =
        paintedAt == null ||
        SchedulerBinding.instance.currentFrameTimeStamp - paintedAt <=
            AppStateSwitcher.glimpse;
    if (unseen || _instant) _generation++;
    _viewId++;
    _paintedAt = null;
    _notePaint();
  }

  @override
  Widget build(BuildContext context) {
    // A state change while the tab is hidden (tickers paused: a preloaded
    // tab finishing its first load, a refresh from another tab) switches
    // instantly. Otherwise the cross-fade would start when the tab is next
    // shown and play on top of the tab transition.
    _instant = !TickerMode.of(context) || AppMotion.isReduced(context);
    return _SwitcherScope(child: _switcher());
  }

  Widget _switcher() {
    return AnimatedSwitcher(
      key: ValueKey<int>(_generation),
      duration: _instant
          ? Duration.zero
          : (widget.duration ?? AppMotion.medium),
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [...previousChildren, if (currentChild != null) currentChild],
      ),
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Marks the views of an [AppStateSwitcher] ([AppStateSwitcher.isAround]).
class _SwitcherScope extends InheritedWidget {
  const _SwitcherScope({required super.child});

  @override
  bool updateShouldNotify(_SwitcherScope oldWidget) => false;
}
