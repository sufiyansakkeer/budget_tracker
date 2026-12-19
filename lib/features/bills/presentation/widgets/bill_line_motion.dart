import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/constants/app_motion.dart';

/// A bill page's raised fill ("this one") moving on its own layer from
/// [from] (global, measured before the change) to where [anchor] is laid
/// out now, on [animation] (240 ms [AppMotion.lineInOut], the day step's
/// curve). The rounded rect is drawn at the in-between rect each frame, so
/// its 12 dp corners never squash as its height changes.
///
/// Fills its parent and paints behind the line; takes no taps. Paint-only
/// per frame, on its own layer.
class BillFillMove extends StatelessWidget {
  final GlobalKey anchor;
  final Rect from;
  final Animation<double> animation;
  final Color color;

  const BillFillMove({
    super.key,
    required this.anchor,
    required this.from,
    required this.animation,
    required this.color,
  });

  /// How long the fill moves.
  static const Duration duration = Duration(milliseconds: 240);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: _FillMoveBox(
          anchor: anchor,
          from: from,
          animation: animation,
          color: color,
        ),
      ),
    ),
  );
}

class _FillMoveBox extends LeafRenderObjectWidget {
  final GlobalKey anchor;
  final Rect from;
  final Animation<double> animation;
  final Color color;

  const _FillMoveBox({
    required this.anchor,
    required this.from,
    required this.animation,
    required this.color,
  });

  @override
  _RenderFillMove createRenderObject(BuildContext context) => _RenderFillMove(
    anchor: anchor,
    from: from,
    animation: animation,
    color: color,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderFillMove renderObject) {
    renderObject
      ..anchor = anchor
      ..from = from
      ..animation = animation
      ..color = color;
  }
}

class _RenderFillMove extends RenderBox {
  _RenderFillMove({
    required GlobalKey anchor,
    required Rect from,
    required Animation<double> animation,
    required Color color,
  }) : _anchor = anchor,
       _from = from,
       _animation = animation,
       _color = color;

  GlobalKey _anchor;
  set anchor(GlobalKey v) {
    if (v == _anchor) return;
    _anchor = v;
    markNeedsPaint();
  }

  Rect _from;
  set from(Rect v) {
    if (v == _from) return;
    _from = v;
    markNeedsPaint();
  }

  Color _color;
  set color(Color v) {
    if (v == _color) return;
    _color = v;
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
  bool hitTestSelf(Offset position) => false;

  @override
  void paint(PaintingContext context, Offset offset) {
    final box = _anchor.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final to = box.localToGlobal(Offset.zero) & box.size;
    final t = AppMotion.lineInOut.transform(_animation.value.clamp(0, 1));
    final global = Rect.lerp(_from, to, t)!;
    final local = (globalToLocal(global.topLeft) + offset) & global.size;
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(local, const Radius.circular(12)),
      Paint()..color = _color,
    );
  }
}

/// Words that have just been replaced, left where they were seen ([from],
/// global) and fading out (120 ms [AppMotion.lineIn] on [opacity]) while
/// the new words fade in where they will stay.
///
/// Fills its parent and paints over the line; takes no taps and is not
/// read. Paint-only per frame.
class BillGhost extends StatelessWidget {
  final Rect from;
  final Animation<double> opacity;
  final Widget child;

  const BillGhost({
    super.key,
    required this.from,
    required this.opacity,
    required this.child,
  });

  /// How long the old words fade.
  static const Duration duration = Duration(milliseconds: 120);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: _GhostBox(from: from, opacity: opacity, child: child),
    ),
  );
}

class _GhostBox extends SingleChildRenderObjectWidget {
  final Rect from;
  final Animation<double> opacity;

  const _GhostBox({
    required this.from,
    required this.opacity,
    required super.child,
  });

  @override
  _RenderGhost createRenderObject(BuildContext context) =>
      _RenderGhost(from: from, opacity: opacity);

  @override
  void updateRenderObject(BuildContext context, _RenderGhost renderObject) {
    renderObject
      ..from = from
      ..opacity = opacity;
  }
}

class _RenderGhost extends RenderProxyBox {
  _RenderGhost({required Rect from, required Animation<double> opacity})
    : _from = from,
      _opacity = opacity;

  Rect _from;
  set from(Rect v) {
    if (v == _from) return;
    final width = v.width != _from.width;
    _from = v;
    if (width) markNeedsLayout();
    markNeedsPaint();
  }

  Animation<double> _opacity;
  set opacity(Animation<double> v) {
    if (identical(v, _opacity)) return;
    if (attached) _opacity.removeListener(markNeedsPaint);
    _opacity = v;
    if (attached) _opacity.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _opacity.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _opacity.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    child?.layout(BoxConstraints.tightFor(width: _from.width));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    final o = _opacity.value.clamp(0.0, 1.0);
    if (child == null || o <= 0) return;
    final at = globalToLocal(_from.topLeft) + offset;
    context.pushOpacity(
      at,
      (o * 255).round(),
      (context, offset) => context.paintChild(child, offset),
    );
  }
}
