import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../feedback/app_haptics.dart';
import '../theme/line_tokens.dart';
import 'nav_destination.dart';

/// Monivo's bottom dock (spec §3 navigation).
///
/// Five slots on `nav-bg` under a `hair` top line, padded 6 / 4 / 22: the
/// [destinations] with an optional [center] (the add button) in the middle
/// slot. The active tab has its filled icon in a 56 × 30 `raised` pill with
/// a 3 dp `brand` bar at its foot and an `fg` 700 label; the others are
/// `muted` 600. Labels are 12 dp and follow large text up to 16 dp, so
/// whole words always fit their slot; icons keep their 22 dp size.
///
/// The mark switches at once, never animating: while a tab change is under
/// way it moves when the leaving page has gone ([AppMotion.navOut]), between
/// the page's two moves (spec §5 demo 6). With reduced motion it moves with
/// the tap. Pressing a tab gives its pill the `raised` fill and a 0.94
/// scale (120 ms).
///
/// The dock knows nothing about routing; it only reports taps through
/// [onDestinationSelected], including a tap on the current tab (the shell
/// pops it back to its root). [center] is not a tab, so tab positions
/// ("Tab 2 of 4") count only [destinations]. The dock is announced as
/// "Main".
class AnimatedBottomNavigation extends StatefulWidget {
  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget? center;

  const AnimatedBottomNavigation({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.center,
  }) : assert(destinations.length >= 2),
       assert(selectedIndex >= 0 && selectedIndex < destinations.length);

  /// Height of a tab slot (spec §1.4: nav items 56 px).
  static const double itemHeight = 56;

  /// Dock padding: top, sides and bottom (spec §3: 6 / 4 / 22). The bottom
  /// grows to the system's own inset when that is larger.
  static const double padTop = 6;
  static const double padSide = 4;
  static const double padBottom = 22;

  /// The add button's diameter and how far above the tab slots it starts:
  /// it rests on the slot's foot and rises 4 dp above it, like the
  /// mockup's `margin-top: -22px` in a 56 dp row.
  static const double addSize = 60;

  @override
  State<AnimatedBottomNavigation> createState() =>
      _AnimatedBottomNavigationState();
}

class _AnimatedBottomNavigationState extends State<AnimatedBottomNavigation> {
  /// The tab drawn as active: [AnimatedBottomNavigation.selectedIndex],
  /// once the leaving page has moved out.
  late int _marked = widget.selectedIndex;
  Timer? _markTimer;

  @override
  void didUpdateWidget(covariant AnimatedBottomNavigation oldWidget) {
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
    final bottom = math.max(
      MediaQuery.viewPaddingOf(context).bottom,
      AnimatedBottomNavigation.padBottom,
    );
    // The + rises 4 dp above the slots; that space comes out of the top
    // padding, so the slots sit 1 (hairline) + 6 dp below the dock's edge.
    const rise =
        AnimatedBottomNavigation.addSize - AnimatedBottomNavigation.itemHeight;
    final marked = _marked.clamp(0, widget.destinations.length - 1);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Main',
      child: Material(
        color: line.navBg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: line.hair)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AnimatedBottomNavigation.padSide,
              1 + AnimatedBottomNavigation.padTop - rise,
              AnimatedBottomNavigation.padSide,
              bottom,
            ),
            // Labels follow large text up to 16 dp (12 dp × 4/3).
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 16 / 12,
              child: SizedBox(
                height: AnimatedBottomNavigation.addSize,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < widget.destinations.length; i++) ...[
                      if (widget.center != null &&
                          i == widget.destinations.length ~/ 2)
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: widget.center,
                          ),
                        ),
                      Expanded(
                        child: NavTabItem(
                          key: widget.destinations[i].key,
                          destination: widget.destinations[i],
                          position: i + 1,
                          count: widget.destinations.length,
                          selected: i == marked,
                          onTap: () => _onTap(i),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One tab of the dock or the rail: its icon in the 56 × 30 pill (`raised`
/// with a 3 dp `brand` bar at its foot when [selected]) over its label.
class NavTabItem extends StatefulWidget {
  final AppNavDestination destination;

  /// 1-based place in the bar and the number of tabs, read out as
  /// "Tab 2 of 4".
  final int position;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  /// The tap target's height: the dock's slot, or a rail destination.
  final double height;

  const NavTabItem({
    super.key,
    required this.destination,
    required this.position,
    required this.count,
    required this.selected,
    required this.onTap,
    this.height = AnimatedBottomNavigation.itemHeight,
  });

  @override
  State<NavTabItem> createState() => _NavTabItemState();
}

class _NavTabItemState extends State<NavTabItem> {
  bool _pressed = false;
  bool _focused = false;

  /// The active pill (spec §3: 56 × 30, radius 15) and its brand bar.
  static const double _pillWidth = 56;
  static const double _pillHeight = 30;
  static const double _barHeight = 3;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final selected = widget.selected;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    final ink = selected ? scheme.onSurface : scheme.onSurfaceVariant;

    Widget pill = SizedBox(
      width: _pillWidth,
      height: _pillHeight,
      child: Center(
        child: Icon(
          selected ? d.selectedIcon : d.icon,
          size: _iconSize,
          color: ink,
        ),
      ),
    );
    if (selected) {
      pill = DecoratedBox(
        key: const Key('nav_pill'),
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(_pillHeight / 2),
          // Dark has no shadows; a hairline keeps the pill's edge.
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_pillHeight / 2),
          child: Stack(
            children: [
              pill,
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _barHeight,
                child: ColoredBox(
                  key: const Key('nav_pill_bar'),
                  color: line.brand,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (_pressed) {
      pill = DecoratedBox(
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(_pillHeight / 2),
        ),
        child: pill,
      );
    }

    // The tooltip is for long-press only: its text is the label, so in the
    // semantics tree it would be read twice. The position comes after the
    // name, as in Material's NavigationBar.
    final position = MaterialLocalizations.of(
      context,
    ).tabLabel(tabIndex: widget.position, tabCount: widget.count);
    return Semantics(
      button: true,
      selected: selected,
      label: '${d.label}\n$position',
      child: Tooltip(
        message: d.label,
        excludeFromSemantics: true,
        child: InkResponse(
          onTap: widget.onTap,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          containedInkWell: true,
          highlightShape: BoxShape.rectangle,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: Container(
            height: widget.height,
            foregroundDecoration: _focused
                ? BoxDecoration(
                    border: Border.all(color: line.focus, width: 3),
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: _pressed ? 0.94 : 1,
                  duration: AppMotion.respectReducedMotion(
                    context,
                    AppMotion.micro,
                  ),
                  curve: AppMotion.lineOut,
                  child: pill,
                ),
                const SizedBox(height: 2),
                ExcludeSemantics(
                  child: DefaultTextStyle(
                    style: (theme.textTheme.labelSmall ?? const TextStyle())
                        .copyWith(
                          fontSize: 12,
                          height: 1.2,
                          letterSpacing: 0,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: ink,
                        ),
                    child: Text(
                      d.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
