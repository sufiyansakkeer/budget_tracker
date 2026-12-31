import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/line_tokens.dart';

/// The Bills list's change motion (spec §5 demo 1, the paid ending): every
/// keyed piece of the list (a heading, a totals line, a row) is measured
/// before a change and, in the frame the change lands, painted where it was
/// and glides to where it is (`translate`, 200 ms [AppMotion.lineOut]). A
/// piece that is new fades in (160 ms, 40 ms in, from 6 dp lower). Pieces
/// keep their key across sections, so a row that changes section moves
/// from where it was seen.
///
/// Paint-only: no build or layout per frame. With reduced motion nothing
/// moves.
class BillFlipBoard {
  final Map<Object, RenderBillFlip> _pieces = {};
  Map<Object, Rect>? _before;
  bool _armed = false;
  bool _reduced = false;
  final Set<Object> _hidden = {};

  /// How long a piece glides.
  static const Duration move = Duration(milliseconds: 200);

  /// Measures every piece where it is seen now (mid-glide included).
  void capture() {
    _before = {
      for (final MapEntry(:key, :value) in _pieces.entries)
        if (value.attached && value.hasSize) key: value.seenRect,
    };
  }

  /// The next frame's layout is the change: each piece glides from where
  /// [capture] saw it. Nothing moves with [reduced].
  void arm({required bool reduced}) {
    if (_before == null) return;
    _armed = true;
    _reduced = reduced;
    for (final p in _pieces.values) {
      p.markNeedsPaint();
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _armed = false;
      _before = null;
    });
  }

  /// Where [id] was seen at [capture], in global coordinates.
  Rect? capturedRectOf(Object id) => _before?[id];

  /// Where [id] is laid out now (no glide), in global coordinates.
  Rect? layoutRectOf(Object id) {
    final p = _pieces[id];
    if (p == null || !p.attached || !p.hasSize) return null;
    return p.localToGlobal(Offset.zero) & p.size;
  }

  /// The render object of [id], while it is shown.
  RenderBillFlip? renderOf(Object id) => _pieces[id];

  /// [id] isn't painted (the travel layer carries it).
  void hide(Object id) {
    if (_hidden.add(id)) _pieces[id]?.markNeedsPaint();
  }

  void show(Object id) {
    if (_hidden.remove(id)) _pieces[id]?.markNeedsPaint();
  }

  /// Every glide lands at once.
  void settle() {
    _armed = false;
    _before = null;
    for (final p in _pieces.values) {
      p._land();
    }
    for (final id in _hidden.toList()) {
      show(id);
    }
  }
}

/// One keyed piece of the Bills list; see [BillFlipBoard]. [leaving] fades
/// it out where it is (160 ms [AppMotion.lineIn]) before the change takes
/// its space. New in a change, it fades in over 160 ms after [enterDelay],
/// from [enterRise] lower (negative: from above; 0: in place).
class BillFlip extends StatefulWidget {
  final BillFlipBoard board;
  final Object id;
  final bool leaving;
  final double enterRise;
  final Duration enterDelay;
  final Widget child;

  const BillFlip({
    super.key,
    required this.board,
    required this.id,
    this.leaving = false,
    this.enterRise = 6,
    this.enterDelay = const Duration(milliseconds: 40),
    required this.child,
  });

  /// How long a leaving piece fades.
  static const Duration leave = Duration(milliseconds: 160);

  @override
  State<BillFlip> createState() => _BillFlipState();
}

class _BillFlipState extends State<BillFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: BillFlipBoard.move,
    value: 1,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.isReduced(context);
    return _BillFlipBox(
      board: widget.board,
      id: widget.id,
      controller: _c,
      enterRise: widget.enterRise,
      enterDelay: widget.enterDelay,
      child: AnimatedOpacity(
        opacity: widget.leaving ? 0 : 1,
        duration: reduced || !widget.leaving ? Duration.zero : BillFlip.leave,
        curve: AppMotion.lineIn,
        child: widget.child,
      ),
    );
  }
}

class _BillFlipBox extends SingleChildRenderObjectWidget {
  final BillFlipBoard board;
  final Object id;
  final AnimationController controller;
  final double enterRise;
  final Duration enterDelay;

  const _BillFlipBox({
    required this.board,
    required this.id,
    required this.controller,
    required this.enterRise,
    required this.enterDelay,
    required super.child,
  });

  @override
  RenderBillFlip createRenderObject(BuildContext context) =>
      RenderBillFlip(board: board, id: id, controller: controller)
        ..enterRise = enterRise
        ..enterDelay = enterDelay;

  @override
  void updateRenderObject(BuildContext context, RenderBillFlip renderObject) {
    renderObject
      ..id = id
      ..enterRise = enterRise
      ..enterDelay = enterDelay;
  }
}

/// Paints its child shifted by the glide still to go; see [BillFlipBoard].
class RenderBillFlip extends RenderProxyBox {
  RenderBillFlip({
    required BillFlipBoard board,
    required Object id,
    required AnimationController controller,
  }) : _board = board,
       _id = id,
       _controller = controller;

  final BillFlipBoard _board;
  final AnimationController _controller;
  Object _id;

  /// How far below its place a new piece starts.
  double enterRise = 6;

  /// How long a new piece waits before it fades in.
  Duration enterDelay = const Duration(milliseconds: 40);

  static const Duration _enterFade = Duration(milliseconds: 160);

  Interval get _enterCurve => Interval(
    enterDelay.inMicroseconds / (enterDelay + _enterFade).inMicroseconds,
    1,
    curve: AppMotion.lineOut,
  );

  /// The glide's start, relative to the layout position.
  Offset _from = Offset.zero;

  /// New in this change: it fades in instead of gliding.
  bool _entering = false;

  /// Between the change's paint and the glide's first tick.
  bool _pending = false;

  set id(Object v) {
    if (v == _id) return;
    if (identical(_board._pieces[_id], this)) _board._pieces.remove(_id);
    _id = v;
    if (attached) _board._pieces[_id] = this;
  }

  double get _t =>
      _pending ? 0 : (_controller.isAnimating ? _controller.value : 1);

  /// The glide still to go.
  Offset get shift {
    if (_entering) {
      return Offset(0, enterRise * (1 - _enterCurve.transform(_t)));
    }
    if (_from == Offset.zero) return Offset.zero;
    return _from * (1 - AppMotion.lineOut.transform(_t));
  }

  /// How far it has faded in, as painted.
  double get seenOpacity => _entering ? _enterCurve.transform(_t) : 1;

  /// Where it is seen now, in global coordinates.
  Rect get seenRect => (localToGlobal(Offset.zero) + shift) & size;

  /// At its place; [repaint] unless it is painting now.
  void _land({bool repaint = true}) {
    _pending = false;
    _entering = false;
    _from = Offset.zero;
    if (_controller.isAnimating) _controller.stop();
    if (repaint) markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _board._pieces[_id] = this;
    _controller.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _controller.removeListener(markNeedsPaint);
    if (identical(_board._pieces[_id], this)) _board._pieces.remove(_id);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final before = _board._before;
    if (_board._armed && before != null && !_pending) {
      final was = before[_id];
      final now = localToGlobal(Offset.zero);
      if (_board._reduced) {
        _land(repaint: false);
      } else if (was == null) {
        _entering = true;
        _from = Offset.zero;
        _start();
      } else if ((was.topLeft - now).distance > 0.5) {
        _entering = false;
        _from = was.topLeft - now;
        _start();
      }
    }
    if (_board._hidden.contains(_id)) return;
    final child = this.child;
    if (child == null) return;
    final d = shift;
    final o = seenOpacity;
    if (o <= 0) return;
    if (o < 1) {
      context.pushOpacity(
        offset + d,
        (o * 255).round(),
        (context, offset) => context.paintChild(child, offset),
      );
      return;
    }
    context.paintChild(child, offset + d);
  }

  void _start() {
    _controller.duration = _entering
        ? enterDelay + _enterFade
        : BillFlipBoard.move;
    _pending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!_pending) return;
      _pending = false;
      if (attached) _controller.forward(from: 0);
    });
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: shift,
      position: position,
      hitTest: (result, transformed) =>
          child.hitTest(result, position: transformed),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final d = shift;
    if (d != Offset.zero) transform.translate(d.dx, d.dy);
  }
}

/// Carries one row of the Bills list over the rest while it moves to its
/// new section, so it never passes under the pieces it crosses: [child]
/// (a copy of the row) is painted from [from] to where the board lays the
/// real piece [id] out, on [animation] (260 ms [AppMotion.lineInOut]). It
/// lifts as it goes: a 1 dp hairline and a soft shadow fade in and out
/// around it. The real piece is hidden meanwhile ([BillFlipBoard.hide]).
///
/// Fills the list's area, clips to it and takes no taps. Paint-only per
/// frame, on its own layer.
class BillTravelLayer extends StatelessWidget {
  final BillFlipBoard board;
  final Object id;
  final Rect from;
  final Animation<double> animation;
  final Widget child;

  const BillTravelLayer({
    super.key,
    required this.board,
    required this.id,
    required this.from,
    required this.animation,
    required this.child,
  });

  /// How long the row travels.
  static const Duration duration = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: _TravelBox(
            board: board,
            id: id,
            from: from,
            animation: animation,
            fill: Theme.of(context).scaffoldBackgroundColor,
            edge: dark ? line.track : line.hair,
            shadow: dark ? null : line.scrim,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _TravelBox extends SingleChildRenderObjectWidget {
  final BillFlipBoard board;
  final Object id;
  final Rect from;
  final Animation<double> animation;
  final Color fill;
  final Color edge;
  final Color? shadow;

  const _TravelBox({
    required this.board,
    required this.id,
    required this.from,
    required this.animation,
    required this.fill,
    required this.edge,
    required this.shadow,
    required super.child,
  });

  @override
  _RenderTravel createRenderObject(BuildContext context) => _RenderTravel(
    board: board,
    id: id,
    from: from,
    animation: animation,
    fill: fill,
    edge: edge,
    shadow: shadow,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderTravel renderObject) {
    renderObject
      ..id = id
      ..from = from
      ..animation = animation
      ..fill = fill
      ..edge = edge
      ..shadow = shadow;
  }
}

class _RenderTravel extends RenderProxyBox {
  _RenderTravel({
    required this.board,
    required Object id,
    required Rect from,
    required Animation<double> animation,
    required this.fill,
    required this.edge,
    required this.shadow,
  }) : _id = id,
       _from = from,
       _animation = animation;

  final BillFlipBoard board;
  Color fill;
  Color edge;
  Color? shadow;

  Object _id;
  set id(Object v) {
    _id = v;
    markNeedsPaint();
  }

  Rect _from;
  set from(Rect v) {
    if (v == _from) return;
    final width = v.width != _from.width;
    _from = v;
    if (width) markNeedsLayout();
    markNeedsPaint();
  }

  Animation<double> _animation;
  set animation(Animation<double> v) {
    if (identical(v, _animation)) return;
    if (attached) _animation.removeListener(markNeedsPaint);
    _animation = v;
    if (attached) _animation.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _animation.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    child?.layout(
      BoxConstraints.tightFor(width: _from.width),
      parentUsesSize: true,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;

  /// The lift's strength over the move: in by 30 %, held, out from 75 %.
  static double _lift(double t) {
    if (t < 0.3) return t / 0.3;
    if (t < 0.75) return 1;
    return (1 - t) / 0.25;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    final t = AppMotion.lineInOut.transform(_animation.value.clamp(0, 1));
    final to = board.layoutRectOf(_id)?.topLeft ?? _from.topLeft;
    final global = Offset.lerp(_from.topLeft, to, t)!;
    final at = globalToLocal(global) + offset;
    final rect = at & child.size;
    final card = RRect.fromRectAndRadius(
      Rect.fromLTRB(rect.left - 10, rect.top, rect.right + 10, rect.bottom),
      const Radius.circular(12),
    );
    final lift = _lift(_animation.value.clamp(0, 1));
    context.pushClipRect(needsCompositing, offset, Offset.zero & size, (
      context,
      offset,
    ) {
      final canvas = context.canvas;
      if (shadow case final s? when lift > 0) {
        canvas.drawRRect(
          card.shift(const Offset(0, 8)).deflate(4),
          Paint()
            ..color = s.withValues(alpha: s.a * lift)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      canvas.drawRRect(card, Paint()..color = fill);
      if (lift > 0) {
        canvas.drawRRect(
          card,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = edge.withValues(alpha: edge.a * lift),
        );
      }
      context.paintChild(child, at);
    });
  }
}
