import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../feedback/app_haptics.dart';
import '../theme/line_tokens.dart';
import '../widgets/app_window.dart';
import 'animated_bottom_navigation.dart';
import 'nav_destination.dart';
import '../../l10n/l10n.dart';

/// The navigation rail that takes the dock's place from 600 dp (the spec's
/// wide layout): the dock turned upright.
///
/// An 80 dp `nav-bg` column along the start edge with a `hair` line on its
/// end side: the [leading] action on top (the +, the rail's one filled
/// action), then the [destinations] with their labels always shown, drawn
/// and announced like the dock's tabs ([NavTabItem]: "Spending, Tab 2 of
/// 4"). On a short window (a phone turned sideways) it packs tighter, and
/// on one too short even for that it scrolls.
///
/// As in the dock, the mark moves once the leaving page has gone
/// ([AppMotion.navOut]), or with the tap under reduced motion. The rail
/// takes the window's top, bottom and start-side safe insets; the page
/// beside it gets none on that side.
class AppNavRail extends StatefulWidget {
  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget? leading;

  const AppNavRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.leading,
  }) : assert(destinations.length >= 2),
       assert(selectedIndex >= 0 && selectedIndex < destinations.length);

  /// Below this height the rail packs tighter.
  static const double shortHeight = 480;

  /// A destination's width and height (tighter on a short window).
  static const double itemWidth = 76;
  static const double itemHeight = 60;
  static const double shortItemHeight = 56;

  /// The rail's width at the start edge, safe inset included.
  static double widthOf(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final start = Directionality.of(context) == TextDirection.rtl
        ? padding.right
        : padding.left;
    return AppWindow.railWidth + start;
  }

  @override
  State<AppNavRail> createState() => _AppNavRailState();
}

class _AppNavRailState extends State<AppNavRail> {
  late int _marked = widget.selectedIndex;
  Timer? _markTimer;

  @override
  void didUpdateWidget(covariant AppNavRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex == oldWidget.selectedIndex) return;
    _markTimer?.cancel();
    if (AppMotion.isReduced(context)) {
      _marked = widget.selectedIndex;
      return;
    }
    _markTimer = Timer(AppMotion.navOut, () {
      if (mounted) setState(() => _marked = widget.selectedIndex);
    });
  }

  @override
  void dispose() {
    _markTimer?.cancel();
    super.dispose();
  }

  void _onTap(int index) {
    if (index != widget.selectedIndex) AppHaptics.selection();
    widget.onDestinationSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final padding = MediaQuery.paddingOf(context);
    final short = MediaQuery.sizeOf(context).height < AppNavRail.shortHeight;
    final marked = _marked.clamp(0, widget.destinations.length - 1);
    final itemHeight = short
        ? AppNavRail.shortItemHeight
        : AppNavRail.itemHeight;
    final gap = short ? 0.0 : 4.0;

    final column = Column(
      children: [
        if (widget.leading case final leading?) ...[
          leading,
          SizedBox(height: short ? 6 : 16),
        ],
        for (var i = 0; i < widget.destinations.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          SizedBox(
            width: AppNavRail.itemWidth,
            child: NavTabItem(
              key: widget.destinations[i].key,
              destination: widget.destinations[i],
              position: i + 1,
              count: widget.destinations.length,
              selected: i == marked,
              height: itemHeight,
              onTap: () => _onTap(i),
            ),
          ),
        ],
      ],
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: context.l10n.navMain,
      child: Material(
        color: line.navBg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: BorderDirectional(end: BorderSide(color: line.hair)),
          ),
          child: SizedBox(
            width: AppNavRail.widthOf(context),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: Directionality.of(context) == TextDirection.rtl
                    ? padding.right
                    : padding.left,
              ),
              // Labels follow large text up to 16 dp, as in the dock.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 16 / 12,
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: padding.top + (short ? 10 : 16),
                    bottom: math.max(padding.bottom, 12),
                  ),
                  child: column,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
