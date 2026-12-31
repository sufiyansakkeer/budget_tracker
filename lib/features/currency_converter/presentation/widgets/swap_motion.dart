import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/widgets/change_motion.dart';

/// Where one currency pill is drawn: [along] is its distance from its own
/// place, in steps from the From line to the To line; [dx] is sideways, dp,
/// towards the line's end.
typedef _Pose = ({double along, double dx, double scale, double opacity});

const _Pose _rest = (along: 0, dx: 0, scale: 1, opacity: 1);

/// The Swap in "Convert a price": the two pills trade lines (200 ms, on
/// [AppMotion.lineInOut]). The one going up swings out towards the amounts
/// and passes over; the one going down gives way, a little smaller and
/// paler. A swap while they are still moving turns them round from where
/// they are.
///
/// Paint-only: the pills are laid out at their new lines at once and drawn
/// on their way there.
class SwapMotion {
  SwapMotion(TickerProvider vsync)
    : controller = AnimationController(
        vsync: vsync,
        duration: AppMotion.move,
        value: 1,
      );

  final AnimationController controller;

  /// The rows, and the pill's place on each line.
  final GlobalKey rows = GlobalKey();
  final GlobalKey from = GlobalKey();
  final GlobalKey to = GlobalKey();

  /// The answer's words, which the passing pill keeps clear of.
  final GlobalKey answer = GlobalKey();

  /// How long after the tap the figures turn: as the pills pass.
  static const Duration figures = Duration(milliseconds: 60);

  /// How far the pill on top swings out, at most and at least, and the one
  /// under it the other way.
  static const double _swing = 46;
  static const double _leastSwing = 12;
  static const double _give = 8;

  _Pose _fromStart = _rest;
  _Pose _toStart = _rest;
  bool _turnedRound = false;
  double _out = _leastSwing;
  double _side = 1;
  int _way = 1;

  /// The Swap icon's half-turns so far; it turns back when the pills do.
  double turns = 0;

  /// Whether the pill arriving on the From line is the one on top.
  bool fromOnTop = false;

  bool get turnedRound => _turnedRound;

  /// What is left of [figures] for a figure that changes now.
  Duration get figuresDelay {
    if (_turnedRound || !controller.isAnimating) return Duration.zero;
    final left = figures - controller.duration! * controller.value;
    return left.isNegative ? Duration.zero : left;
  }

  /// The two currencies have changed places: draw them on their way.
  void swap({required bool reduced, required TextDirection direction}) {
    final moving = controller.isAnimating;
    _way = moving ? -_way : 1;
    turns += 0.5 * _way;
    _side = direction == TextDirection.ltr ? 1 : -1;
    if (reduced) {
      _turnedRound = false;
      controller.value = 1;
      return;
    }
    if (moving) {
      final up = _pose(from: false);
      final down = _pose(from: true);
      _fromStart = (
        along: up.along + 1,
        dx: up.dx,
        scale: up.scale,
        opacity: up.opacity,
      );
      _toStart = (
        along: down.along - 1,
        dx: down.dx,
        scale: down.scale,
        opacity: down.opacity,
      );
      _turnedRound = true;
      fromOnTop = !fromOnTop;
    } else {
      _fromStart = (along: 1, dx: 0, scale: 1, opacity: 1);
      _toStart = (along: -1, dx: 0, scale: 1, opacity: 1);
      _turnedRound = false;
      fromOnTop = true;
      _out = _room();
    }
    controller.forward(from: 0);
  }

  /// The swing that keeps 12 dp off the answer, when there is room for it.
  double _room() {
    final pill = _box(to);
    final words = _box(answer);
    if (pill == null || words == null) return _leastSwing;
    final stage = _box(rows);
    final p = pill.localToGlobal(Offset.zero, ancestor: stage).dx;
    final w = words.localToGlobal(Offset.zero, ancestor: stage).dx;
    final gap = _side > 0
        ? p - (w + words.size.width)
        : w - (p + pill.size.width);
    return (gap - 12).clamp(_leastSwing, _swing);
  }

  static RenderBox? _box(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }

  _Pose _pose({required bool from}) {
    final t = controller.value;
    if (t >= 1) return _rest;
    final start = from ? _fromStart : _toStart;
    if (_turnedRound) {
      final left = 1 - AppMotion.lineOut.transform(t);
      return (
        along: start.along * left,
        dx: start.dx * left,
        scale: 1 + (start.scale - 1) * left,
        // Whole again within 80 ms.
        opacity: start.opacity + (1 - start.opacity) * math.min(1, t / 0.4),
      );
    }
    final bow = math.sin(math.pi * t);
    return (
      along: start.along * (1 - AppMotion.lineInOut.transform(t)),
      dx: bow * (from ? -_out : _give),
      scale: 1 + bow * (from ? 0.03 : -0.08),
      opacity: from
          ? 1
          : t < 0.4
          ? 1 - 0.55 * t / 0.4
          : t < 0.6
          ? 0.45
          : 0.45 + 0.55 * (t - 0.6) / 0.4,
    );
  }

  Offset _offset({required bool from}) {
    final pose = _pose(from: from);
    if (pose == _rest) return Offset.zero;
    final a = _box(this.from);
    final b = _box(to);
    final stage = _box(rows);
    if (a == null || b == null) return Offset.zero;
    double middle(RenderBox box) =>
        box.localToGlobal(box.size.center(Offset.zero), ancestor: stage).dy;
    return Offset(pose.dx * _side, pose.along * (middle(b) - middle(a)));
  }

  late final Animation<double> _fromFade = _drive((p) => p.opacity, from: true);
  late final Animation<double> _toFade = _drive((p) => p.opacity, from: false);
  late final Animation<double> _fromScale = _drive((p) => p.scale, from: true);
  late final Animation<double> _toScale = _drive((p) => p.scale, from: false);

  Animation<double> _drive(
    double Function(_Pose pose) read, {
    required bool from,
  }) =>
      controller.drive(Animatable.fromCallback((_) => read(_pose(from: from))));

  /// [pill] on the From line ([onFrom]) or the To line.
  Widget seat({required bool onFrom, required Widget pill}) => FadeTransition(
    key: onFrom ? from : to,
    opacity: onFrom ? _fromFade : _toFade,
    child: PaintShift(
      animation: controller,
      offset: (_) => _offset(from: onFrom),
      child: ScaleTransition(
        scale: onFrom ? _fromScale : _toScale,
        child: RepaintBoundary(child: pill),
      ),
    ),
  );

  void dispose() => controller.dispose();
}

/// A [Column] that can paint its first child over the others, so the pill
/// arriving there passes over everything on its way.
class SwapRows extends Column {
  final bool firstOnTop;

  const SwapRows({
    super.key,
    required this.firstOnTop,
    super.crossAxisAlignment,
    super.children,
  });

  @override
  RenderFlex createRenderObject(BuildContext context) => _RenderSwapRows(
    firstOnTop: firstOnTop,
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: mainAxisSize,
    textDirection: getEffectiveTextDirection(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderFlex renderObject) {
    super.updateRenderObject(context, renderObject);
    (renderObject as _RenderSwapRows).firstOnTop = firstOnTop;
  }
}

class _RenderSwapRows extends RenderFlex {
  _RenderSwapRows({
    required bool firstOnTop,
    super.crossAxisAlignment,
    super.mainAxisSize,
    super.textDirection,
  }) : _firstOnTop = firstOnTop,
       super(direction: Axis.vertical);

  bool _firstOnTop;
  set firstOnTop(bool v) {
    if (v == _firstOnTop) return;
    _firstOnTop = v;
    markNeedsPaint();
  }

  @override
  void defaultPaint(PaintingContext context, Offset offset) {
    final first = firstChild;
    if (!_firstOnTop || first == null) {
      return super.defaultPaint(context, offset);
    }
    void paint(RenderBox child) => context.paintChild(
      child,
      (child.parentData! as FlexParentData).offset + offset,
    );
    for (var c = childAfter(first); c != null; c = childAfter(c)) {
      paint(c);
    }
    paint(first);
  }
}

/// A figure or a sign that turns when Swap changes it ([turns]): the old one
/// leaves as the new one comes the same way (160 ms, up for a larger
/// amount), never both readable at once. Going back to the one it came from
/// mid-turn runs the same turn backwards. Any other change (typing) fades in
/// place over 120 ms. At once with reduced motion.
///
/// Unlike Home's digit roll it always turns whole: a swap changes the
/// currency, so no digit has a column of its own to keep.
class TurningFigure extends StatefulWidget {
  final String text;
  final TextStyle style;

  /// Whether a change now comes from Swap.
  final bool turns;

  /// How long the turn waits; read when the text changes.
  final Duration Function() delay;

  /// Keep the text at the end of its box (a sign, against its digits).
  final bool atEnd;

  const TurningFigure(
    this.text, {
    super.key,
    required this.style,
    required this.turns,
    required this.delay,
    this.atEnd = false,
  });

  static const Duration turn = Duration(milliseconds: 160);

  @override
  State<TurningFigure> createState() => _TurningFigureState();
}

class _TurningFigureState extends State<TurningFigure>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      final before = _before;
      if (status.isAnimating || before == null || !mounted) return;
      setState(() {
        // Turned round, it ends on what it began from.
        if (status.isDismissed) _after = before;
        _before = null;
      });
    });

  /// What the turn began from; null at rest. [_after] is what it ends on;
  /// the text shown is either of them, as the turn can run backwards.
  String? _before;
  String _after = '';
  double _beforeOpacity = 1;
  double _lift = 0;
  double _wait = 0;

  /// The share of the way by which the old figure has gone.
  static const double _gone = 0.36;

  double get _e => AppMotion.lineOut.transform(
    ((_c.value - _wait) / (1 - _wait)).clamp(0, 1),
  );
  double get _beforeNow => _beforeOpacity * (1 - _e / _gone).clamp(0.0, 1.0);
  double get _afterNow => ((_e - _gone) / (1 - _gone)).clamp(0.0, 1.0);

  late final Animation<double> _beforeFade = _c.drive(
    Animatable.fromCallback((_) => _beforeNow),
  );
  late final Animation<double> _afterFade = _c.drive(
    Animatable.fromCallback((_) => _before == null ? 1 : _afterNow),
  );

  @override
  void initState() {
    super.initState();
    _after = widget.text;
  }

  static double _amount(String text) =>
      double.tryParse(text.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0;

  @override
  void didUpdateWidget(TurningFigure old) {
    super.didUpdateWidget(old);
    final text = widget.text;
    if (text == old.text) return;
    if (AppMotion.isReduced(context)) {
      _before = null;
      _after = text;
      _c.value = 1;
      return;
    }
    if (_before != null && widget.turns) {
      if (text == _before && old.text == _after) {
        _c.reverse();
        return;
      }
      if (text == _after && old.text == _before) {
        _c.forward();
        return;
      }
    }
    // From whichever of the two is on screen, as faint as it is.
    final newer = _before == null || _afterNow > 0;
    final shown = _before == null ? 1.0 : (newer ? _afterNow : _beforeNow);
    final before = newer ? _after : _before!;
    // Back to the start first: getting there ends the turn that was on.
    _c.value = 0;
    _before = before;
    _beforeOpacity = shown;
    _after = text;
    final wait = widget.turns ? widget.delay() : Duration.zero;
    final length = widget.turns ? TurningFigure.turn : AppMotion.micro;
    _c.duration = wait + length;
    _wait = wait.inMicroseconds / (wait + length).inMicroseconds;
    _lift = !widget.turns
        ? 0
        : _amount(text) >= _amount(before)
        ? 0.45
        : -0.45;
    // Again, now that the turn is set: the fades read it only on a tick, and
    // the first frame would draw the new text at full strength.
    _c.value = 0;
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final before = _before;
    Widget part(String text, {required bool first}) => FadeTransition(
      opacity: first ? _beforeFade : _afterFade,
      child: PaintShift(
        animation: _c,
        offset: (size) => _before == null
            ? Offset.zero
            : Offset(0, size.height * _lift * (first ? -_e : 1 - _e)),
        child: Text(text, style: widget.style, maxLines: 1, softWrap: false),
      ),
    );
    final backwards = before != null && widget.text == before;
    final leaving = before == null
        ? null
        : backwards
        ? _after
        : before;
    return Stack(
      clipBehavior: Clip.none,
      alignment: widget.atEnd
          ? AlignmentDirectional.topEnd
          : AlignmentDirectional.topStart,
      children: [
        if (leaving != null)
          PositionedDirectional(
            key: const ValueKey('leaving'),
            top: 0,
            start: widget.atEnd ? null : 0,
            end: widget.atEnd ? 0 : null,
            child: ExcludeSemantics(child: part(leaving, first: !backwards)),
          ),
        KeyedSubtree(
          key: const ValueKey('shown'),
          child: part(widget.text, first: backwards),
        ),
      ],
    );
  }
}

/// Shows [child] in a place that is always kept for it: it fades in (160 ms)
/// once what was there has gone, and fades out (70 ms) when it becomes null,
/// out of reach as it goes. A change mid-fade carries on from there. At once
/// with reduced motion.
class KeptPlace extends StatefulWidget {
  final Widget? child;

  const KeptPlace({super.key, required this.child});

  @override
  State<KeptPlace> createState() => _KeptPlaceState();
}

class _KeptPlaceState extends State<KeptPlace>
    with SingleTickerProviderStateMixin {
  /// The first 70 of the 230 ms wait for the other to leave.
  static const double _wait = 70 / 230;

  late final AnimationController _c =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 230),
        reverseDuration: const Duration(milliseconds: 100),
        value: widget.child == null ? 0 : 1,
      )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && mounted) {
          setState(() => _kept = null);
        }
      });
  late final CurvedAnimation _opacity = CurvedAnimation(
    parent: _c,
    curve: const Interval(_wait, 1, curve: AppMotion.lineOut),
    reverseCurve: const Interval(_wait, 1),
  );
  late Widget? _kept = widget.child;

  @override
  void didUpdateWidget(KeptPlace old) {
    super.didUpdateWidget(old);
    final child = widget.child;
    if (child != null) _kept = child;
    if ((child == null) == (old.child == null)) return;
    if (AppMotion.isReduced(context)) {
      _c.value = child == null ? 0 : 1;
      _kept = child;
    } else if (child == null) {
      _c.reverse();
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leaving = widget.child == null;
    return IgnorePointer(
      ignoring: leaving,
      child: ExcludeFocus(
        excluding: leaving,
        child: ExcludeSemantics(
          excluding: leaving,
          child: FadeTransition(opacity: _opacity, child: _kept),
        ),
      ),
    );
  }
}
