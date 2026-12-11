import 'package:flutter/widgets.dart';

import 'app_haptics.dart';

/// One [AppHaptics.edge] when a list the user is scrolling reaches its end:
/// once per scroll, on the way down, whether the finger is still on it or
/// a fling carries it there.
///
/// Wraps the whole app, so every vertical list gets it. Not at the top
/// (pull to refresh lives there), not for lists too short to scroll, not
/// for scrolls the app starts itself, and nothing while a list moves.
class ScrollEdgeHaptics extends StatelessWidget {
  final Widget child;

  const ScrollEdgeHaptics({super.key, required this.child});

  /// The scrollables a finger started and that haven't reached the end yet.
  static final Expando<bool> _armed = Expando('ScrollEdgeHaptics');

  static bool _onScroll(ScrollNotification n) {
    final context = n.context;
    final m = n.metrics;
    if (context == null || m.axis != Axis.vertical) return false;
    switch (n) {
      case ScrollStartNotification(:final dragDetails):
        _armed[context] = dragDetails != null && m.pixels < m.maxScrollExtent;
      case ScrollEndNotification():
        _armed[context] = null;
      case OverscrollNotification(:final overscroll) when overscroll > 0:
        _reach(context, m);
      case ScrollUpdateNotification(:final scrollDelta?)
          when scrollDelta > 0 && m.pixels >= m.maxScrollExtent:
        _reach(context, m);
      default:
        break;
    }
    return false;
  }

  static void _reach(BuildContext context, ScrollMetrics m) {
    if (_armed[context] != true) return;
    _armed[context] = null;
    if (m.maxScrollExtent > m.minScrollExtent) AppHaptics.edge();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: child,
      );
}
