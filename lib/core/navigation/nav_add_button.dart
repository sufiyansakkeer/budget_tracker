import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../theme/line_tokens.dart';
import 'add_success_signal.dart';
import '../../l10n/l10n.dart';

/// The + in the middle slot of the dock: an action, not a tab (spec §3).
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
///
/// Holding it in the dock draws an `fg` ring round the circle, inside the
/// `nav-bg` ring, from 120 ms into the hold until the long press lands at
/// 500 ms, so the shortcut shows itself before it opens. Letting go early
/// takes the ring back over 120 ms. Reduced motion draws no ring.
class NavAddButton extends StatefulWidget {
  final VoidCallback onPressed;

  /// Press and hold: a shortcut ("Convert a price"), never the only way
  /// to it. Announced with [longPressHint].
  final VoidCallback? onLongPress;
  final String? longPressHint;

  /// What the button listens to for a success; the app's own by default.
  final AddSuccessSignal? signal;

  /// In the dock: 60 dp, rising out of it in a `nav-bg` ring with a soft
  /// shadow. On the navigation rail (false) it is the rail's one filled
  /// action: a plain 56 dp circle at the top.
  final bool docked;

  const NavAddButton({
    super.key = const Key('nav_add'),
    required this.onPressed,
    this.onLongPress,
    this.longPressHint,
    this.signal,
    this.docked = true,
  });

  /// The circle's diameter in the dock.
  static const double size = 60;

  /// The circle's diameter on the rail.
  static const double railSize = 56;

  /// The `nav-bg` ring around it.
  static const double ring = 5;

  /// How long the tick shows.
  static const Duration tickDwell = Duration(milliseconds: 1400);

  /// The hold: the ring starts at [holdRingStart] and is full when the
  /// long press lands ([kLongPressTimeout], 500 ms).
  static const Duration holdRingStart = Duration(milliseconds: 120);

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

  /// The hold, 0 → 1 over [kLongPressTimeout]; the ring shows from
  /// [NavAddButton.holdRingStart].
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: kLongPressTimeout,
  );

  bool get _holdRing =>
      widget.docked &&
      widget.onLongPress != null &&
      !AppMotion.isReduced(context);

  void _onHighlight(bool pressed) {
    setState(() => _pressed = pressed);
    // Dragged off: the hold is over.
    if (!pressed) _releaseHold();
  }

  /// The hold's clock starts at the touch itself: the ink's highlight
  /// waits for the long press to be ruled out, so it comes late.
  void _startHold(PointerDownEvent _) {
    if (_holdRing) _hold.forward(from: 0);
  }

  void _releaseHold([PointerEvent? _]) {
    if (_hold.value == 0 || _hold.status == AnimationStatus.reverse) return;
    // The visible ring goes back over 120 ms, then the clock resets.
    final start = _HoldRingPainter.startFraction;
    if (_hold.value <= start) {
      _hold.value = 0;
      return;
    }
    _hold
        .animateBack(start, duration: AppMotion.micro, curve: AppMotion.lineOut)
        .whenComplete(() {
          if (mounted && _hold.status != AnimationStatus.forward) {
            _hold.value = 0;
          }
        });
  }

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
    _hold.dispose();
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
      label: context.l10n.navAddExpense,
      onLongPressHint: widget.onLongPress == null ? null : widget.longPressHint,
      child: Tooltip(
        message: context.l10n.navAddExpense,
        excludeFromSemantics: true,
        child: Listener(
          onPointerDown: _startHold,
          onPointerUp: _releaseHold,
          onPointerCancel: _releaseHold,
          child: CustomPaint(
            key: const Key('nav_add_hold_ring'),
            foregroundPainter: widget.docked
                ? _HoldRingPainter(
                    hold: _hold,
                    color: Theme.of(context).colorScheme.onSurface,
                  )
                : null,
            child: AnimatedScale(
              scale: _pressed ? 0.94 : 1,
              duration: AppMotion.respectReducedMotion(
                context,
                AppMotion.micro,
              ),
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
                      if (widget.docked && !dark)
                        BoxShadow(
                          color: line.scrim,
                          offset: const Offset(0, 6),
                          blurRadius: 14,
                          spreadRadius: -6,
                        ),
                      if (widget.docked)
                        BoxShadow(
                          color: line.navBg,
                          spreadRadius: NavAddButton.ring,
                        ),
                    ],
                  ),
                  child: Material(
                    color: line.action,
                    shape: shape,
                    child: InkWell(
                      customBorder: shape,
                      onTap: widget.onPressed,
                      onLongPress: widget.onLongPress,
                      onHighlightChanged: _onHighlight,
                      onFocusChange: (value) =>
                          setState(() => _focused = value),
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      child: SizedBox.square(
                        dimension: widget.docked
                            ? NavAddButton.size
                            : NavAddButton.railSize,
                        child: ExcludeSemantics(child: icons),
                      ),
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

/// The hold ring: an arc from the top, clockwise, in the middle of the
/// `nav-bg` ring, from [NavAddButton.holdRingStart] of the hold to its end.
class _HoldRingPainter extends CustomPainter {
  final Animation<double> hold;
  final Color color;

  _HoldRingPainter({required this.hold, required this.color})
    : super(repaint: hold);

  static const double stroke = 3;

  /// Where on the hold's clock the ring starts.
  static final double startFraction =
      NavAddButton.holdRingStart.inMicroseconds /
      kLongPressTimeout.inMicroseconds;

  @override
  void paint(Canvas canvas, Size size) {
    final start = startFraction;
    final p = ((hold.value - start) / (1 - start)).clamp(0.0, 1.0);
    if (p <= 0) return;
    final radius = size.shortestSide / 2 + NavAddButton.ring / 2;
    canvas.drawArc(
      Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
      -math.pi / 2,
      2 * math.pi * p,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_HoldRingPainter old) =>
      old.hold != hold || old.color != color;
}
