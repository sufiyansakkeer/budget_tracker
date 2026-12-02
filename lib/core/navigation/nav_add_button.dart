import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../feedback/app_haptics.dart';
import '../theme/line_tokens.dart';

/// The + in the middle slot of the dock: an action, not a tab (C4 spec §3).
///
/// A 60 dp `action` circle with a 28 dp `on-brand` plus, set in a 5 dp
/// `nav-bg` ring and rising above the tab slots so the ring crosses the
/// dock's top line. Light adds a soft `scrim` shadow under it; dark keeps
/// only the ring. Pressing scales it to 0.94 (120 ms). It is announced as
/// "Add expense".
///
/// Tap calls [onPressed] and press and hold calls [onLongPress]; what they
/// open is the router's choice.
class NavAddButton extends StatefulWidget {
  final VoidCallback onPressed;
  final VoidCallback onLongPress;

  const NavAddButton({
    super.key = const Key('nav_add'),
    required this.onPressed,
    required this.onLongPress,
  });

  /// The circle's diameter.
  static const double size = 60;

  /// The `nav-bg` ring around it.
  static const double ring = 5;

  @override
  State<NavAddButton> createState() => _NavAddButtonState();
}

class _NavAddButtonState extends State<NavAddButton> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const shape = CircleBorder();
    return Semantics(
      button: true,
      label: 'Add expense',
      onLongPressHint: 'Add an expense',
      child: Tooltip(
        message: 'Add expense',
        excludeFromSemantics: true,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: AppMotion.respectReducedMotion(context, AppMotion.micro),
          curve: AppMotion.lineOut,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: ShapeDecoration(
              shape: CircleBorder(
                side: _focused
                    ? BorderSide(
                        color: line.focus,
                        width: 3,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      )
                    : BorderSide.none,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  // CSS lists the ring first (on top); Flutter paints the
                  // list in order, so the shadow goes first.
                  if (!dark)
                    BoxShadow(
                      color: line.scrim,
                      offset: const Offset(0, 6),
                      blurRadius: 14,
                      spreadRadius: -6,
                    ),
                  BoxShadow(color: line.navBg, spreadRadius: NavAddButton.ring),
                ],
              ),
              child: Material(
                color: line.action,
                shape: shape,
                child: InkWell(
                  customBorder: shape,
                  onTap: widget.onPressed,
                  onLongPress: () {
                    AppHaptics.confirm();
                    widget.onLongPress();
                  },
                  onHighlightChanged: (value) =>
                      setState(() => _pressed = value),
                  onFocusChange: (value) => setState(() => _focused = value),
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  child: SizedBox.square(
                    dimension: NavAddButton.size,
                    child: Icon(
                      Icons.add_rounded,
                      size: 28,
                      color: line.onBrand,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
