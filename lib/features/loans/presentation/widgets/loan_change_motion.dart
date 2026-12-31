import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/widgets/change_motion.dart';
import 'loan_stop.dart';

/// The one clock behind a change on a loan's page. Everything that moves
/// reads its own [LoanSpan] of it, so the parts keep step: the end stop
/// travels while the rows, the words and the figure change around it.
///
/// [begin] is called as the new loan arrives, before the page builds with
/// it. A change that comes mid-move starts the clock again, and each part
/// goes on from what it showed at [was].
class LoanChange {
  LoanChange(TickerProvider vsync)
    : clock = AnimationController(vsync: vsync, duration: length, value: 1);

  /// Long enough for the last part to land; no part takes all of it.
  static const Duration length = Duration(milliseconds: 600);

  /// How long everything that changes place takes.
  static const int moveMs = 240;

  final AnimationController clock;

  int _id = 0;
  double _was = 1;
  bool _fresh = false;
  bool _back = false;

  /// Counts the changes; a part that sees a new one starts its motion.
  int get id => _id;

  /// Where the clock stood when the last change began.
  double get was => _was;

  /// The change began this frame: what mounts now has just arrived.
  bool get fresh => _fresh;

  /// More is owed than before (an Undo), so the words go back first.
  bool get back => _back;

  bool get running => clock.value < 1;

  /// Starts a change. With [reduced] motion it is over at once.
  void begin({required bool reduced, bool back = false}) {
    // Twice before a frame: nothing moved in between.
    if (!_fresh) _was = clock.value;
    _id++;
    _back = back;
    if (reduced) {
      _fresh = false;
      clock.value = 1;
      return;
    }
    _fresh = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => _fresh = false);
    clock.forward(from: 0);
  }

  void dispose() => clock.dispose();
}

/// One part's piece of [LoanChange.clock], in milliseconds from its start.
@immutable
class LoanSpan {
  final double from;
  final double to;
  final int delay;
  final int length;
  final Curve curve;

  const LoanSpan(
    this.from,
    this.to, {
    this.delay = 0,
    required this.length,
    this.curve = AppMotion.lineOut,
  });

  const LoanSpan.still(double at) : this(at, at, length: 0);

  /// The value when the clock reads [t].
  double at(double t) {
    final ms = t * LoanChange.length.inMilliseconds - delay;
    if (ms >= length) return to;
    if (ms <= 0) return from;
    return from + (to - from) * curve.transform(ms / length);
  }

  Animation<double> on(LoanChange change) =>
      change.clock.drive(Animatable.fromCallback(at));
}

enum LoanEnterKind {
  fade,

  /// Up 6 dp as it fades.
  rise,

  /// A mark landing on the line: 60 %, just past full size, then full.
  land,

  /// A mark filling the ring it sits on, from 30 %.
  fill,
}

/// Brings [child] in when it mounts during a change, or when [shown] turns
/// on, and takes it out when [shown] turns off. Another change mid-way goes
/// on from what is on screen.
class LoanEnter extends StatefulWidget {
  final LoanChange change;
  final bool shown;
  final int delay;
  final int length;
  final int leaveDelay;
  final int leaveLength;
  final LoanEnterKind kind;
  final Widget child;

  const LoanEnter({
    super.key,
    required this.change,
    this.shown = true,
    this.delay = 0,
    this.length = 140,
    this.leaveDelay = 0,
    this.leaveLength = 60,
    this.kind = LoanEnterKind.fade,
    required this.child,
  });

  /// How long a part cut off half-way takes to finish.
  static const int resume = 120;

  @override
  State<LoanEnter> createState() => _LoanEnterState();
}

class _LoanEnterState extends State<LoanEnter> {
  late int _id;
  late LoanSpan _span;

  /// What it showed when a change began that it hasn't heard of. A part of
  /// something that leaves is never told: it holds this as that fades.
  double? _held;

  late final Animation<double> _progress = widget.change.clock.drive(
    Animatable.fromCallback(
      (t) => widget.change.id == _id ? _span.at(t) : _shown,
    ),
  );

  double get _shown => _held ??= _span.at(widget.change.was);

  @override
  void initState() {
    super.initState();
    _id = widget.change.id;
    _span = widget.shown && widget.change.fresh
        ? _arriving
        : LoanSpan.still(widget.shown ? 1 : 0);
  }

  LoanSpan get _arriving => LoanSpan(
    0,
    1,
    delay: widget.delay,
    length: widget.length,
    curve: switch (widget.kind) {
      LoanEnterKind.land || LoanEnterKind.fill => Curves.linear,
      _ => AppMotion.lineOut,
    },
  );

  @override
  void didUpdateWidget(LoanEnter old) {
    super.didUpdateWidget(old);
    final target = widget.shown ? 1.0 : 0.0;
    if (widget.change.id == _id) {
      if (old.shown != widget.shown) _span = LoanSpan.still(target);
      return;
    }
    final at = _shown;
    _held = null;
    _id = widget.change.id;
    _span = at == target
        ? LoanSpan.still(target)
        : !widget.shown
        ? LoanSpan(
            at,
            0,
            delay: widget.leaveDelay,
            length: widget.leaveLength,
            curve: AppMotion.lineIn,
          )
        : at == 0
        ? _arriving
        : LoanSpan(at, 1, length: LoanEnter.resume);
  }

  static double _landScale(double v) => v < 0.6
      ? 0.6 + 0.46 * AppMotion.lineOut.transform(v / 0.6)
      : 1.06 - 0.06 * AppMotion.lineInOut.transform((v - 0.6) / 0.4);

  static double _fillScale(double v) => v < 0.6
      ? 0.3 + 0.8 * AppMotion.lineOut.transform(v / 0.6)
      : 1.1 - 0.1 * AppMotion.lineInOut.transform((v - 0.6) / 0.4);

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    Widget scaled(double Function(double) scale) => FadeTransition(
      opacity: progress.drive(
        Animatable.fromCallback((v) => math.min(1, v / 0.5)),
      ),
      child: ScaleTransition(
        scale: progress.drive(Animatable.fromCallback(scale)),
        child: widget.child,
      ),
    );
    return switch (widget.kind) {
      LoanEnterKind.land => scaled(_landScale),
      LoanEnterKind.fill => scaled(_fillScale),
      LoanEnterKind.fade => FadeTransition(
        opacity: progress,
        child: widget.child,
      ),
      LoanEnterKind.rise => FadeTransition(
        opacity: progress,
        child: PaintShift(
          animation: progress,
          offset: (_) => Offset(0, 6 * (1 - progress.value)),
          child: widget.child,
        ),
      ),
    };
  }
}

/// One item of a [LoanMotionColumn].
@immutable
class LoanMotionItem {
  /// The same item from one change to the next.
  final Object id;
  final Widget child;

  /// From the item's top to its mark's, for the line drawn between marks.
  final double? markTop;

  /// When and how fast it fades in.
  final int delay;
  final int length;

  /// How fast it fades out.
  final int leave;

  const LoanMotionItem({
    required this.id,
    required this.child,
    this.markTop,
    this.delay = 90,
    this.length = 140,
    this.leave = 60,
  });
}

/// A column that shows what a change did to it: an item that goes fades
/// where it was, taking no room; a new one fades in at its place; the rest
/// travel from where they were seen to where they are now, at paint time.
/// With a [rail] it draws the line from mark to mark, and the line follows
/// the marks as they travel.
class LoanMotionColumn extends StatefulWidget {
  final LoanChange change;
  final List<LoanMotionItem> items;
  final Color? rail;

  const LoanMotionColumn({
    super.key,
    required this.change,
    required this.items,
    this.rail,
  });

  @override
  State<LoanMotionColumn> createState() => _LoanMotionColumnState();
}

class _LoanMotionColumnState extends State<LoanMotionColumn> {
  late int _id;

  /// Items on their way out.
  List<LoanMotionItem> _leaving = const [];

  @override
  void initState() {
    super.initState();
    _id = widget.change.id;
    widget.change.clock.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.change.clock.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _leaving.isEmpty) return;
    setState(() => _leaving = const []);
  }

  @override
  void didUpdateWidget(LoanMotionColumn old) {
    super.didUpdateWidget(old);
    final here = {for (final item in widget.items) item.id};
    if (widget.change.id == _id) {
      if (_leaving.any((item) => here.contains(item.id))) {
        _leaving = [
          for (final item in _leaving)
            if (!here.contains(item.id)) item,
        ];
      }
      return;
    }
    _id = widget.change.id;
    _leaving = !widget.change.running
        ? const []
        : [
            for (final item in [..._leaving, ...old.items])
              if (!here.contains(item.id)) item,
          ];
  }

  Widget _slot(LoanMotionItem item, {bool leaving = false}) => _Slot(
    key: ValueKey(item.id),
    markTop: item.markTop,
    leaving: leaving,
    // Its own layer: travelling only moves the layer.
    child: RepaintBoundary(
      child: IgnorePointer(
        ignoring: leaving,
        child: ExcludeFocus(
          excluding: leaving,
          child: ExcludeSemantics(
            excluding: leaving,
            child: LoanEnter(
              change: widget.change,
              shown: !leaving,
              delay: item.delay,
              length: item.length,
              leaveLength: item.leave,
              // Said on its own, not run together with the rest.
              child: Semantics(container: true, child: item.child),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => _MotionColumn(
    change: widget.change,
    changeId: widget.change.id,
    rail: widget.rail,
    rtl: Directionality.of(context) == TextDirection.rtl,
    children: [
      for (final item in _leaving) _slot(item, leaving: true),
      for (final item in widget.items) _slot(item),
    ],
  );
}

class _SlotData extends ContainerBoxParentData<RenderBox> {
  double? markTop;
  bool leaving = false;

  /// Laid out before, so it has a place to travel from.
  bool placed = false;

  /// Where its mark (or its top) was seen as the change began, until the
  /// next layout.
  double? seen;

  /// How far from its place it started, px down.
  double from = 0;
}

class _Slot extends ParentDataWidget<_SlotData> {
  final double? markTop;
  final bool leaving;

  const _Slot({
    super.key,
    required this.markTop,
    required this.leaving,
    required super.child,
  });

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _SlotData;
    if (data.markTop == markTop && data.leaving == leaving) return;
    data
      ..markTop = markTop
      ..leaving = leaving;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _MotionColumn;
}

class _MotionColumn extends MultiChildRenderObjectWidget {
  final LoanChange change;
  final int changeId;
  final Color? rail;
  final bool rtl;

  const _MotionColumn({
    required this.change,
    required this.changeId,
    required this.rail,
    required this.rtl,
    required super.children,
  });

  @override
  RenderLoanMotionColumn createRenderObject(BuildContext context) =>
      RenderLoanMotionColumn(
        change: change,
        changeId: changeId,
        rail: rail,
        rtl: rtl,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLoanMotionColumn renderObject,
  ) => renderObject
    ..changeId = changeId
    ..rail = rail
    ..rtl = rtl;
}

/// See [LoanMotionColumn].
class RenderLoanMotionColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SlotData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SlotData> {
  RenderLoanMotionColumn({
    required this.change,
    required int changeId,
    required Color? rail,
    required bool rtl,
  }) : _changeId = changeId,
       _rail = rail,
       _rtl = rtl;

  final LoanChange change;
  int _changeId;
  Color? _rail;
  bool _rtl;
  bool _travelling = false;

  static const LoanSpan _move = LoanSpan(
    1,
    0,
    length: LoanChange.moveMs,
    curve: AppMotion.lineInOut,
  );

  static _SlotData _data(RenderBox child) => child.parentData! as _SlotData;

  /// Set before the children change: where each one is on screen now is
  /// where it starts from.
  set changeId(int v) {
    if (v == _changeId) return;
    _changeId = v;
    final left = _move.at(change.was);
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final data = _data(c);
      if (!data.placed) continue;
      data.seen = data.offset.dy + (data.markTop ?? 0) + data.from * left;
    }
    markNeedsLayout();
  }

  set rail(Color? v) {
    if (v == _rail) return;
    _rail = v;
    markNeedsPaint();
  }

  set rtl(bool v) {
    if (v == _rtl) return;
    _rtl = v;
    markNeedsPaint();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SlotData) child.parentData = _SlotData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    change.clock.addListener(_tick);
  }

  @override
  void detach() {
    change.clock.removeListener(_tick);
    super.detach();
  }

  void _tick() {
    if (!_travelling) return;
    markNeedsPaint();
    if (_move.at(change.clock.value) == 0) {
      _travelling = false;
      // Painted moves leave the semantics rects where they started.
      markNeedsSemanticsUpdate();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final inner = BoxConstraints.tightFor(width: width);
    var y = 0.0;
    var travelling = false;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final data = _data(c);
      c.layout(inner, parentUsesSize: true);
      final mark = data.seen;
      final seen = mark == null ? null : mark - (data.markTop ?? 0);
      data.seen = null;
      if (data.leaving) {
        // Stays where it was seen and takes no room.
        if (seen != null) data.offset = Offset(0, seen);
        data.from = 0;
        continue;
      }
      if (seen != null) data.from = change.running ? seen - y : 0;
      if (data.from != 0) travelling = true;
      data
        ..offset = Offset(0, y)
        ..placed = true;
      y += c.size.height;
    }
    _travelling = travelling && change.running;
    size = constraints.constrain(Size(width, y));
  }

  /// Where [child] is painted now.
  Offset _shown(RenderBox child) {
    final data = _data(child);
    final from = data.from;
    if (from == 0) return data.offset;
    return data.offset.translate(0, from * _move.at(change.clock.value));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_rail case final color?) _paintRail(context.canvas, offset, color);
    for (var c = firstChild; c != null; c = childAfter(c)) {
      context.paintChild(c, offset + _shown(c));
    }
  }

  /// From under each mark to above the next. A piece never runs past a
  /// later mark still on its way down, so it grows behind it.
  void _paintRail(Canvas canvas, Offset offset, Color color) {
    const half = LoanStop.thickness / 2;
    const middle = LoanStop.markSize / 2;
    final x = offset.dx + (_rtl ? size.width - middle : middle);
    final paint = Paint()..color = color;
    var limit = double.infinity;
    for (var c = lastChild; c != null; c = childBefore(c)) {
      final data = _data(c);
      final markTop = data.markTop;
      if (data.leaving || markTop == null) continue;
      final mark = _shown(c).dy + markTop;
      final top = mark + LoanStop.markSize + LoanStop.gap;
      final bottom = limit - LoanStop.gap;
      if (limit.isFinite && bottom > top) {
        canvas.drawRect(
          Rect.fromLTRB(
            x - half,
            offset.dy + top,
            x + half,
            offset.dy + bottom,
          ),
          paint,
        );
      }
      limit = math.min(limit, mark);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (var c = lastChild; c != null; c = childBefore(c)) {
      final child = c;
      if (_data(child).leaving) continue;
      final hit = result.addWithPaintOffset(
        offset: _shown(child),
        position: position,
        hitTest: (result, at) => child.hitTest(result, position: at),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = _shown(child);
    transform.translate(at.dx, at.dy);
  }
}
