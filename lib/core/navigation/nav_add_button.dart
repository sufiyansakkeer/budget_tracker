import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../theme/line_tokens.dart';
import 'add_success_signal.dart';

/// The + in the middle slot of the dock: an action, not a tab (C4 spec §3).
///
/// A 60 dp `action` circle with a 28 dp `on-brand` plus, set in a 5 dp
/// `nav-bg` ring and rising above the tab slots so the ring crosses the
/// dock's top line. Light adds a soft `scrim` shadow under it; dark keeps
/// only the ring. Pressing scales it to 0.94 (120 ms). It is announced as
/// "Add expense"; tapping it calls [onPressed] (the router opens New
/// expense).
///
/// After an expense is added ([AddSuccessSignal]) the plus swaps to a tick
/// for [tickDwell], then back (spec §5 demo 8). Both icons are stacked from
/// the start: the plus fades out over 120 ms (ease-in) as the tick scales
/// 0.6 → 1 and fades in over 160 ms (ease-out), and the reverse on the way
/// back. With reduced motion the icons swap at once; the dwell stays.
class NavAddButton extends StatefulWidget {
  final VoidCallback onPressed;

  /// What the button listens to for a success; the app's own by default.
  final AddSuccessSignal? signal;

  const NavAddButton({
    super.key = const Key('nav_add'),
    required this.onPressed,
    this.signal,
  });

  /// The circle's diameter.
  static const double size = 60;

  /// The `nav-bg` ring around it.
  static const double ring = 5;

  /// How long the tick shows.
  static const Duration tickDwell = Duration(milliseconds: 1400);

  @override
  State<NavAddButton> createState() => _NavAddButtonState();
}

class _NavAddButtonState extends State<NavAddButton>
    with TickerProviderStateMixin {
  bool _pressed = false;
  bool _focused = false;

  /// 0 = the plus, 1 = the tick. Forward runs the tick's 160 ms; the plus
  /// fades over the first 120 ms of it ([_plusOut]).
  late final AnimationController _tick = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  Timer? _back;

  // Going: the plus fades out over 120 of the 160 ms on ease-in; the tick
  // fades and grows on ease-out. Coming back the tick leaves over 120 ms on
  // ease-in and the plus arrives over 160 ms on ease-out. A reverse run
  // reads its curve backwards in time, so the reverse curves are the
  // flipped ones. Made once: each listens to [_tick] until disposed.
  late final CurvedAnimation _plusOut = CurvedAnimation(
    parent: _tick,
    curve: const Interval(0, 0.75, curve: AppMotion.lineIn),
    reverseCurve: AppMotion.lineOut.flipped,
  );
  late final Animation<double> _plusOpacity = ReverseAnimation(_plusOut);
  late final CurvedAnimation _tickIn = CurvedAnimation(
    parent: _tick,
    curve: AppMotion.lineOut,
    reverseCurve: Interval(0.25, 1, curve: AppMotion.lineIn.flipped),
  );
  late final Animation<double> _tickScale = Tween<double>(
    begin: 0.6,
    end: 1,
  ).animate(_tickIn);

  AddSuccessSignal get _signal => widget.signal ?? AddSuccessSignal.instance;

  @override
  void initState() {
    super.initState();
    _signal.addListener(_onSuccess);
  }

  @override
  void didUpdateWidget(covariant NavAddButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.signal ?? AddSuccessSignal.instance;
    if (!identical(old, _signal)) {
      old.removeListener(_onSuccess);
      _signal.addListener(_onSuccess);
    }
  }

  @override
  void dispose() {
    _signal.removeListener(_onSuccess);
    _back?.cancel();
    _plusOut.dispose();
    _tickIn.dispose();
    _tick.dispose();
    super.dispose();
  }

  void _onSuccess() {
    if (!mounted) return;
    final reduced = AppMotion.isReduced(context);
    _back?.cancel();
    if (reduced) {
      _tick.value = 1;
    } else {
      _tick.forward();
    }
    _back = Timer(NavAddButton.tickDwell, () {
      if (!mounted) return;
      if (AppMotion.isReduced(context)) {
        _tick.value = 0;
      } else {
        _tick.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const shape = CircleBorder();
    final icons = Stack(
      alignment: Alignment.center,
      children: [
        FadeTransition(
          key: const Key('nav_add_plus'),
          opacity: _plusOpacity,
          child: Icon(Icons.add_rounded, size: 28, color: line.onBrand),
        ),
        FadeTransition(
          key: const Key('nav_add_tick'),
          opacity: _tickIn,
          child: ScaleTransition(
            scale: _tickScale,
            child: Icon(Icons.check_rounded, size: 28, color: line.onBrand),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      label: 'Add expense',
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
                  onHighlightChanged: (value) =>
                      setState(() => _pressed = value),
                  onFocusChange: (value) => setState(() => _focused = value),
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  child: SizedBox.square(
                    dimension: NavAddButton.size,
                    child: ExcludeSemantics(child: icons),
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
