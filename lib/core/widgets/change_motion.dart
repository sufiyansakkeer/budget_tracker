import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../constants/app_motion.dart';

/// The C4 motions that explain a change in place (spec §5 demos 1, 4, 5):
/// opacity and transforms only, each with its reduced-motion jump.

/// Holds in-place motion while something leaves in front of it, so moves
/// play one after another instead of all at once (option B, "record"):
/// the Add sheet [hold]s for its 160 ms drop, then Home's line moves
/// ([after]), then the Undo snackbar rises. Without a hold, [after] runs
/// at once.
abstract final class MotionHold {
  static Timer? _timer;
  static final List<VoidCallback> _waiting = [];

  /// Holds for [duration], replacing any hold already running.
  static void hold(Duration duration) {
    _timer?.cancel();
    _timer = Timer(duration, _release);
  }

  static bool get active => _timer?.isActive ?? false;

  /// Runs [run] when the hold ends (at once if there is none).
  static void after(VoidCallback run) {
    if (!active) {
      run();
      return;
    }
    _waiting.add(run);
  }

  static void _release() {
    _timer = null;
    final waiting = List.of(_waiting);
    _waiting.clear();
    for (final run in waiting) {
      run();
    }
  }
}

/// Cross-fades from the old [child] to the new one when [swapKey] changes:
/// the old copy stays stacked in place, fading out on [AppMotion.lineIn],
/// while the new fades in on [AppMotion.lineOut] (160 ms). Only the new copy
/// is in the semantics tree and takes taps, so a figure is said once. A
/// change mid-fade continues from what is on screen: the copy that was
/// arriving leaves from its current opacity instead of popping to full.
/// With reduced motion the new copy shows at once.
class FadeSwap extends StatefulWidget {
  final Object? swapKey;
  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  const FadeSwap({
    super.key,
    required this.swapKey,
    required this.child,
    this.duration = const Duration(milliseconds: 160),
    this.alignment = AlignmentDirectional.topStart,
  });

  @override
  State<FadeSwap> createState() => _FadeSwapState();
}

class _FadeSwapState extends State<FadeSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  )..addListener(_onTick);
  late final Animation<double> _in = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineOut,
  );
  late final CurvedAnimation _outCurve = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineIn,
  );
  late Animation<double> _out = Tween(begin: 1.0, end: 0.0).animate(_outCurve);
  Widget? _old;

  /// The old copy leaves the tree once it has faded out.
  void _onTick() {
    if (_c.value >= 1 && _old != null && mounted) {
      setState(() => _old = null);
    }
  }

  @override
  void didUpdateWidget(FadeSwap old) {
    super.didUpdateWidget(old);
    _c.duration = widget.duration;
    if (old.swapKey == widget.swapKey) return;
    if (AppMotion.isReduced(context)) {
      _old = null;
      _c.value = 1;
      return;
    }
    // The arriving copy keeps the element; the leaving copy is rebuilt in
    // front of it, out of the semantics tree.
    _out = Tween(begin: _in.value, end: 0.0).animate(_outCurve);
    _old = old.child;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _outCurve.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return Stack(
      alignment: widget.alignment,
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        if (old != null)
          ExcludeSemantics(
            key: const ValueKey('fadeSwapOld'),
            child: IgnorePointer(
              child: FadeTransition(opacity: _out, child: old),
            ),
          ),
        FadeTransition(
          key: const ValueKey('fadeSwapNew'),
          opacity: _in,
          child: widget.child,
        ),
      ],
    );
  }
}

/// Fades [child] in from [from] to fully opaque over 160 ms on
/// [AppMotion.lineOut] when [changeKey] changes: the new words are set at
/// once, then fade up (spec §5 demo 1: rows 0 → 1, the sum 0.25 → 1). A
/// change mid-fade carries on from the current opacity rather than
/// dipping back. With reduced motion nothing fades.
class FadeOnChange extends StatefulWidget {
  final Object? changeKey;
  final double from;
  final Widget child;

  const FadeOnChange({
    super.key,
    required this.changeKey,
    required this.child,
    this.from = 0,
  });

  @override
  State<FadeOnChange> createState() => _FadeOnChangeState();
}

class _FadeOnChangeState extends State<FadeOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    value: 1,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineOut,
  );
  late Animation<double> _opacity = Tween(
    begin: widget.from,
    end: 1.0,
  ).animate(_curve);

  @override
  void didUpdateWidget(FadeOnChange old) {
    super.didUpdateWidget(old);
    if (old.from != widget.from) {
      _opacity = Tween(begin: widget.from, end: 1.0).animate(_curve);
    }
    if (old.changeKey == widget.changeKey) return;
    if (AppMotion.isReduced(context)) {
      _c.value = 1;
    } else {
      final begin = _c.isAnimating ? _opacity.value : widget.from;
      _opacity = Tween(begin: begin, end: 1.0).animate(_curve);
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}

/// Content under a block that changed height glides to its new place
/// instead of jumping (spec §5 demo 1): when [token] changes and the next
/// layout moves [child], it is painted where it was and slides to where it
/// is, `translateY` over 200 ms on [AppMotion.lineOut]. Only a move in the
/// frame [token] changed glides (scrolling, rotation and later changes do
/// not). With reduced motion it jumps.
class Glide extends StatefulWidget {
  final Object? token;
  final Widget child;

  const Glide({super.key, required this.token, required this.child});

  /// How long the glide takes.
  static const Duration duration = Duration(milliseconds: 200);

  @override
  State<Glide> createState() => _GlideState();
}

class _GlideState extends State<Glide> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Glide.duration,
    value: 1,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _GlideBox(
    token: widget.token,
    enabled: !AppMotion.isReduced(context),
    controller: _c,
    // Its own layer: gliding only moves the layer, and motion inside
    // another section never re-records this one.
    child: RepaintBoundary(child: widget.child),
  );
}

class _GlideBox extends SingleChildRenderObjectWidget {
  final Object? token;
  final bool enabled;
  final AnimationController controller;

  const _GlideBox({
    required this.token,
    required this.enabled,
    required this.controller,
    required super.child,
  });

  @override
  RenderGlide createRenderObject(BuildContext context) =>
      RenderGlide(token: token, enabled: enabled, controller: controller);

  @override
  void updateRenderObject(BuildContext context, RenderGlide renderObject) {
    renderObject
      ..enabled = enabled
      ..token = token;
  }
}

/// Paints its child shifted by the glide still to go; see [Glide].
class RenderGlide extends RenderProxyBox {
  RenderGlide({
    required Object? token,
    required bool enabled,
    required AnimationController controller,
  }) : _token = token,
       _enabled = enabled,
       _controller = controller;

  final AnimationController _controller;
  Object? _token;
  bool _enabled;
  bool _armed = false;
  bool _pending = false;
  Offset? _last;
  double _from = 0;

  set enabled(bool v) {
    _enabled = v;
    if (!v) {
      _from = 0;
      _pending = false;
    }
  }

  set token(Object? v) {
    if (v == _token) return;
    _token = v;
    if (!_enabled) return;
    _armed = true;
    // Only the frame the change lands in counts.
    SchedulerBinding.instance.addPostFrameCallback((_) => _armed = false);
  }

  /// The glide still to go, px down (negative: it is still above).
  double get shift {
    if (_pending) return _from;
    if (!_controller.isAnimating) return 0;
    return _from * (1 - AppMotion.lineOut.transform(_controller.value));
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _controller.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final last = _last;
    if (_armed && last != null && (offset.dy - last.dy).abs() > 0.5) {
      // Painted where it was seen (mid-glide included), then glides home.
      _from = last.dy + shift - offset.dy;
      _pending = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _pending = false;
        if (attached) _controller.forward(from: 0);
      });
    }
    _armed = false;
    _last = offset;
    final dy = shift;
    final child = this.child;
    if (child == null) return;
    context.paintChild(child, dy == 0 ? offset : offset.translate(0, dy));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: Offset(0, shift),
      position: position,
      hitTest: (result, transformed) =>
          child.hitTest(result, position: transformed),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final dy = shift;
    if (dy != 0) transform.translate(0.0, dy);
  }
}

/// Paints [child] moved by [offset] (and stretched by [scaleX] from its
/// start edge), both read at paint time, and repaints when [animation]
/// ticks: no build and no layout per frame, unlike an `AnimatedBuilder`
/// (whose rebuild inside a `LayoutBuilder` lays the page out again).
class PaintShift extends SingleChildRenderObjectWidget {
  final Listenable animation;
  final Offset Function(Size size) offset;
  final double Function()? scaleX;

  const PaintShift({
    super.key,
    required this.animation,
    required this.offset,
    this.scaleX,
    super.child,
  });

  @override
  RenderPaintShift createRenderObject(BuildContext context) =>
      RenderPaintShift(animation: animation, offset: offset, scaleX: scaleX);

  @override
  void updateRenderObject(BuildContext context, RenderPaintShift renderObject) {
    renderObject
      ..animation = animation
      ..offset = offset
      ..scaleX = scaleX;
  }
}

/// See [PaintShift].
class RenderPaintShift extends RenderProxyBox {
  RenderPaintShift({
    required Listenable animation,
    required Offset Function(Size size) offset,
    double Function()? scaleX,
  }) : _animation = animation,
       _offset = offset,
       _scaleX = scaleX;

  Listenable _animation;
  Offset Function(Size size) _offset;
  double Function()? _scaleX;

  /// Whether the last tick drew a transform: semantics rects are brought
  /// up to date when a move starts and when it ends.
  bool _moving = false;

  set animation(Listenable v) {
    if (identical(v, _animation)) return;
    if (attached) _animation.removeListener(_tick);
    _animation = v;
    if (attached) _animation.addListener(_tick);
    markNeedsPaint();
  }

  void _tick() {
    markNeedsPaint();
    if (!hasSize) return;
    final moving = _transform != null;
    if (moving != _moving) {
      _moving = moving;
      // Paint-only moves leave semantics rects where the move started;
      // refresh them as it finishes (and as it starts).
      markNeedsSemanticsUpdate();
    }
  }

  set offset(Offset Function(Size size) v) {
    _offset = v;
    markNeedsPaint();
  }

  set scaleX(double Function()? v) {
    _scaleX = v;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(_tick);
  }

  @override
  void detach() {
    _animation.removeListener(_tick);
    super.detach();
  }

  Matrix4? get _transform {
    final o = _offset(size);
    final s = _scaleX?.call() ?? 1;
    // At rest within float noise: no transform.
    if (o.distance < 1e-6 && (s - 1).abs() < 1e-9) return null;
    return Matrix4.translationValues(o.dx, o.dy, 0)
      ..multiply(Matrix4.diagonal3Values(s, 1, 1));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final t = _transform;
    if (t == null) {
      layer = null;
      return super.paint(context, offset);
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      t,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final t = _transform;
    if (t == null) return super.hitTestChildren(result, position: position);
    return result.addWithPaintTransform(
      transform: t,
      position: position,
      hitTest: (result, p) => super.hitTestChildren(result, position: p),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final t = _transform;
    if (t != null) transform.multiply(t);
  }
}
