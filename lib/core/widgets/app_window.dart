import 'package:flutter/widgets.dart';

/// Material 3's window width classes, which decide the app's structure on
/// a wide window (the spec's tablet and landscape layout).
enum WindowWidth {
  /// Under 600 dp: a phone held upright. The bottom dock, one pane.
  compact,

  /// 600–839 dp: a phone turned sideways, a tablet held upright. The
  /// navigation rail, one pane beside it.
  medium,

  /// 840 dp and wider: a tablet turned sideways. The rail, and a list
  /// beside the details of the item picked in it.
  expanded,
}

/// The window's width class and the sizes of the wide layout.
///
/// Read the class with [widthOf], not from `MediaQuery.sizeOf`: under the
/// shell's rail the page's size is the width beside the rail
/// ([AppWindowScope]), while the class is the whole window's.
abstract final class AppWindow {
  /// Where medium and expanded start (M3 window size classes).
  static const double mediumMin = 600;
  static const double expandedMin = 840;

  /// The navigation rail, without the start-side safe inset.
  static const double railWidth = 80;

  /// The list pane of a list and details layout.
  static const double listPaneWidth = 400;

  /// The details pane's content stops here, so its lines stay near 65
  /// characters however wide the pane is.
  static const double detailMaxWidth = 480;

  /// From this text scale a 400 dp list would wrap its rows, so the list
  /// and its details share one pane.
  static const double largeTextScale = 1.5;

  static WindowWidth classify(double width) {
    if (width >= expandedMin) return WindowWidth.expanded;
    if (width >= mediumMin) return WindowWidth.medium;
    return WindowWidth.compact;
  }

  /// The class of the whole window, rail included.
  static WindowWidth widthOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppWindowScope>();
    return classify(scope?.windowWidth ?? MediaQuery.sizeOf(context).width);
  }

  /// Text at 1.5× or more.
  static bool largeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) >= 10 * largeTextScale;

  /// The list and the details of the picked item side by side: an
  /// expanded window at under 1.5× text.
  static bool listAndDetails(BuildContext context) =>
      widthOf(context) == WindowWidth.expanded && !largeText(context);
}

/// Set by the shell around the pages beside the rail, whose MediaQuery
/// size is narrowed to the room beside it: carries the whole window's
/// width, so the width class stays the window's.
class AppWindowScope extends InheritedWidget {
  final double windowWidth;

  const AppWindowScope({
    super.key,
    required this.windowWidth,
    required super.child,
  });

  @override
  bool updateShouldNotify(AppWindowScope oldWidget) =>
      AppWindow.classify(windowWidth) !=
      AppWindow.classify(oldWidget.windowWidth);
}

/// Gives [child] a MediaQuery whose size is [width] wide (the room it
/// really has) and drops the safe insets on the sides it doesn't touch,
/// so page bodies ([AppPageBody]) size their gutters for the pane, not the
/// window.
class AppPaneMedia extends StatelessWidget {
  final double width;

  /// The pane touches the window's start or end edge.
  final bool atStart;
  final bool atEnd;
  final Widget child;

  const AppPaneMedia({
    super.key,
    required this.width,
    this.atStart = true,
    this.atEnd = true,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final removeLeft = rtl ? !atEnd : !atStart;
    final removeRight = rtl ? !atStart : !atEnd;
    return MediaQuery(
      data: data
          .removePadding(removeLeft: removeLeft, removeRight: removeRight)
          .removeViewPadding(removeLeft: removeLeft, removeRight: removeRight)
          .copyWith(size: Size(width, data.size.height)),
      child: child,
    );
  }
}
