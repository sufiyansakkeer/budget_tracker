import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../domain/entities/color_palette_entity.dart';
import 'palette_preview.dart';
import '../../../../l10n/l10n.dart';

/// The palette page's preview, old and new side by side: picking a palette
/// runs an edge across Today (260 ms) that leaves the new colours behind
/// it, then a handle looks in at the end. Pulled back, the handle uncovers
/// the palette in use now beside the new one, on the same figures; let go
/// near the end, or flicked there, it returns. Picking the palette in use
/// sends the new colours back the way they came (240 ms).
///
/// Colours never animate: whole previews, each in its own colours, lie on
/// top of each other and a straight clip moves over them, at paint time. A
/// pick mid-run starts a new edge over the one still running.
///
/// With reduced motion the colours swap at once and the handle still works.
class PaletteComparePreview extends StatefulWidget {
  final PalettePreviewWorld world;

  /// The palette in use now, and the one being tried.
  final ColorPalette yours;
  final ColorPalette tried;
  final Brightness brightness;
  final String semanticsLabel;

  /// Set while the edge stands somewhere across the preview, so the band
  /// can name the two sides.
  final ValueNotifier<bool> comparing;

  const PaletteComparePreview({
    super.key,
    required this.world,
    required this.yours,
    required this.tried,
    required this.brightness,
    required this.semanticsLabel,
    required this.comparing,
  });

  static const Key handleKey = Key('paletteCompareHandle');

  /// The edge's run across, and the new colours' way back.
  static const Duration run = Duration(milliseconds: 260);
  static const Duration back = Duration(milliseconds: 240);

  /// The handle looks in 180 ms after the pick, over 180 ms.
  static const Duration look = Duration(milliseconds: 360);

  /// The edge joins a touched handle, which rests apart from it.
  static const Duration join = Duration(milliseconds: 110);

  /// How far from the end the handle rests (dp), clear of the phone's own
  /// back swipe, and the least it can be pulled to.
  static const double rest = 48;
  static const double least = 24;

  /// Let go past this share of the width, or faster than this towards the
  /// end (dp/s), the handle returns.
  static const double returnsFrom = 0.8;
  static const double flick = 500;

  static String nameOf(ColorPalette palette) =>
      paletteOptions.firstWhere((o) => o.palette == palette).label;

  @override
  State<PaletteComparePreview> createState() => _PaletteComparePreviewState();
}

/// One tried palette lying over the preview, clipped at its edge.
class _Cover {
  final ColorPalette palette;
  final AnimationController run;

  /// Keeps the drawn preview when the tried one changes.
  final GlobalKey body = GlobalKey();

  /// Where its edge runs from and to; it stands at [to] after.
  double from = 0;
  double to = 0;
  bool leaving = false;

  _Cover(this.palette, this.run);
}

class _PaletteComparePreviewState extends State<PaletteComparePreview>
    with TickerProviderStateMixin {
  /// The edge's curve: a slow start, a long finish.
  static const Curve _runCurve = Cubic(0.5, 0, 0.2, 1);

  final GlobalKey _yoursBody = GlobalKey();
  final List<_Cover> _covers = [];

  late final AnimationController _look = AnimationController(
    vsync: this,
    duration: PaletteComparePreview.look,
    value: 1,
  );

  /// The handle on its way somewhere by itself.
  late final AnimationController _go = AnimationController(
    vsync: this,
    duration: AppMotion.move,
    value: 1,
  )..addStatusListener((s) => _settledIf(s));
  late final AnimationController _join = AnimationController(
    vsync: this,
    duration: PaletteComparePreview.join,
    value: 1,
  );

  /// The handle left behind by a new pick fades where it stood.
  late final AnimationController _ghost = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
    value: 1,
  )..addStatusListener((s) => _settledIf(s));
  double _ghostAt = 0;

  /// Where the handle stands, as a share of the width; null at rest.
  final ValueNotifier<double?> _at = ValueNotifier(null);

  /// Where the handle is laid out: moved only once it stands still, so its
  /// moves are paint-only and a screen reader's box is right at rest.
  double? _laidOutAt;

  double _width = 0;
  double _goFrom = 0;
  double _goTo = 0;
  double _clipFrom = 0;
  double _clipTo = 0;
  double _gap = 0;

  /// The finger holding the handle: where it and the handle were.
  ({double finger, double handle})? _grab;

  /// Where a handle caught mid-way was going.
  double? _caughtFrom;

  late final Listenable _handleMoves = Listenable.merge([
    _look,
    _go,
    _join,
    _at,
  ]);

  bool get _comparable => widget.tried != widget.yours && _covers.isNotEmpty;

  double get _restInset {
    final insets = MediaQuery.systemGestureInsetsOf(context);
    return math.max(
      PaletteComparePreview.rest,
      (_ltr ? insets.right : insets.left) + 18,
    );
  }

  double get _least {
    final insets = MediaQuery.systemGestureInsetsOf(context);
    return math.max(
      PaletteComparePreview.least,
      (_ltr ? insets.left : insets.right) + 14,
    );
  }

  bool get _ltr => Directionality.of(context) == TextDirection.ltr;
  double get _side => _ltr ? 1 : -1;

  double get _restAt => _width - _restInset;

  /// Past the end, so no sliver of the old colours shows.
  double get _wholeWidth => _width + 3;

  double get _handleAt {
    if (_look.isAnimating) {
      final t = (_look.value * 2 - 1).clamp(0.0, 1.0);
      return lerpDouble(_width + 20, _restAt, AppMotion.lineOut.transform(t))!;
    }
    if (_go.isAnimating) return _lerpGo(_goFrom, _goTo);
    final at = _at.value;
    return at == null ? _restAt : at * _width;
  }

  /// Where the top cover's edge is once it has run across: off the end
  /// while the handle rests, with the handle when it is held or left
  /// somewhere.
  double get _edgeAt {
    if (_go.isAnimating) return _lerpGo(_clipFrom, _clipTo);
    if (_at.value == null) return _wholeWidth;
    return _handleAt + _gap * (1 - AppMotion.lineOut.transform(_join.value));
  }

  double _lerpGo(double a, double b) =>
      lerpDouble(a, b, AppMotion.lineOut.transform(_go.value))!;

  double _clipOf(_Cover cover) {
    if (cover.run.isAnimating || cover.leaving) {
      return lerpDouble(
        cover.from,
        cover.to,
        _runCurve.transform(cover.run.value),
      )!;
    }
    return identical(cover, _covers.last) ? _edgeAt : cover.to;
  }

  @override
  void initState() {
    super.initState();
    _restHandle();
    if (widget.tried != widget.yours) _covers.add(_cover(widget.tried));
  }

  _Cover _cover(ColorPalette palette) {
    final cover = _Cover(
      palette,
      AnimationController(
        vsync: this,
        duration: PaletteComparePreview.run,
        value: 1,
      ),
    );
    cover.run.addStatusListener((status) {
      if (!status.isCompleted || !mounted || !_covers.contains(cover)) return;
      // A finished edge has covered all under it; a leaving one is gone.
      setState(() {
        final i = _covers.indexOf(cover);
        _drop(cover.leaving ? [cover] : _covers.sublist(0, i));
      });
    });
    return cover;
  }

  /// Off the preview now; their controllers go once this frame is done with
  /// them.
  void _drop(List<_Cover> covers) {
    final gone = List.of(covers);
    if (gone.isEmpty) return;
    _covers.removeWhere(gone.contains);
    for (final c in gone) {
      c.run.stop();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in gone) {
        c.run.dispose();
      }
    });
  }

  @override
  void didUpdateWidget(PaletteComparePreview old) {
    super.didUpdateWidget(old);
    if (old.tried == widget.tried) return;
    if (AppMotion.isReduced(context) || _width == 0) {
      _drop(_covers);
      if (widget.tried != widget.yours) _covers.add(_cover(widget.tried));
      _restHandle();
      return;
    }
    if (old.tried != widget.yours && _handleAt < _width + 14) {
      _ghostAt = _handleAt;
      _ghost.forward(from: 0);
    }
    for (final c in _covers) {
      // Stands (or runs on) as it is, without following the handle.
      if (!c.run.isAnimating && !c.leaving) c.to = _clipOf(c);
    }
    _restHandle();
    if (widget.tried == widget.yours) {
      for (final c in _covers) {
        if (c.leaving) continue;
        c
          ..from = c.run.isAnimating ? _clipOf(c) : c.to
          ..to = -4
          ..leaving = true
          ..run.duration = PaletteComparePreview.back
          ..run.forward(from: 0);
      }
      return;
    }
    final cover = _cover(widget.tried)
      ..from = 0
      ..to = _wholeWidth;
    _covers.add(cover);
    cover.run.forward(from: 0);
    _look.forward(from: 0);
  }

  /// The handle at its place, with nothing held.
  void _restHandle() {
    _grab = null;
    _caughtFrom = null;
    _look.value = 1;
    _go.value = 1;
    _join.value = 1;
    _at.value = null;
    _laidOutAt = null;
  }

  @override
  void dispose() {
    for (final c in _covers) {
      c.run.dispose();
    }
    _covers.clear();
    _look.dispose();
    _go.dispose();
    _join.dispose();
    _ghost.dispose();
    _at.dispose();
    super.dispose();
  }

  void _settledIf(AnimationStatus status) {
    if (!status.isCompleted || !mounted) return;
    setState(() => _laidOutAt = _at.value);
  }

  void _sayComparing() =>
      widget.comparing.value = (_at.value ?? 1) * _width < _restAt - 4;

  /// A finger down catches the handle only on its way somewhere: at rest a
  /// touch may still turn out to scroll the page.
  void _touch() {
    if (!_go.isAnimating) return;
    _caughtFrom = _goTo;
    _stop();
  }

  /// The touch was a tap or a scroll after all: a caught handle goes on.
  void _letGo() {
    final to = _caughtFrom;
    _caughtFrom = null;
    if (to != null) _goHandle(to);
  }

  void _hold(Offset finger) {
    _caughtFrom = null;
    _stop();
    _grab = (finger: finger.dx, handle: _handleAt);
  }

  /// Stands the handle where it is, with the edge on its way to it.
  void _stop() {
    final handle = _handleAt;
    final edge = _covers.last.run.isAnimating ? _wholeWidth : _edgeAt;
    if (_covers.last.run.isAnimating) _covers.last.run.value = 1;
    _look.value = 1;
    _go.stop();
    _go.value = 1;
    _gap = edge - handle;
    _at.value = handle / _width;
    if (AppMotion.isReduced(context)) {
      _join.value = 1;
    } else {
      _join.forward(from: 0);
    }
  }

  void _drag(Offset finger) {
    final grab = _grab;
    if (grab == null) return;
    final to = grab.handle + (finger.dx - grab.finger) * _side;
    _at.value = to.clamp(math.min(_least, _restAt), _restAt) / _width;
    _sayComparing();
  }

  void _release(double velocity) {
    if (_grab == null) return;
    _grab = null;
    if (_handleAt > _width * PaletteComparePreview.returnsFrom ||
        velocity * _side > PaletteComparePreview.flick) {
      _goHandle(_restAt);
    } else {
      setState(() => _laidOutAt = _at.value);
    }
  }

  void _goHandle(double to) {
    final target = to.clamp(math.min(_least, _restAt), _restAt).toDouble();
    final resting = target >= _restAt - 0.5;
    _goFrom = _handleAt;
    _clipFrom = _edgeAt;
    _goTo = target;
    _clipTo = resting ? _wholeWidth : target;
    _look.value = 1;
    _join.value = 1;
    _at.value = resting ? null : target / _width;
    _sayComparing();
    if (AppMotion.isReduced(context)) {
      _go.value = 1;
      setState(() => _laidOutAt = _at.value);
    } else {
      _go.forward(from: 0);
    }
  }

  /// A tenth of the width at a time, for a screen reader or the keyboard.
  void _step(int way) {
    if (_covers.last.run.isAnimating) _covers.last.run.value = 1;
    _goHandle((_go.isAnimating ? _goTo : _handleAt) + way * _width / 10);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        final last = _covers.lastOrNull;
        return ClipRect(
          clipper: const _Sides(),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              _preview(
                widget.yours,
                _yoursBody,
                tried: widget.tried == widget.yours,
              ),
              for (final cover in _covers)
                Positioned.fill(
                  key: ObjectKey(cover),
                  child: _covered(
                    cover,
                    tried: identical(cover, last) && !cover.leaving,
                    superseded: !identical(cover, last) && !cover.leaving,
                  ),
                ),
              if (_ghost.isAnimating)
                PositionedDirectional(
                  key: const ValueKey('ghost'),
                  start: _ghostAt - _Handle.area.width / 2,
                  top: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: FadeTransition(
                        opacity: ReverseAnimation(_ghost),
                        child: const CustomSingleChildLayout(
                          delegate: _BesideHeading(),
                          child: _Handle(),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_comparable) _handle(),
            ],
          ),
        );
      },
    );
  }

  Widget _preview(ColorPalette palette, GlobalKey body, {required bool tried}) {
    return Theme(
      data: PaletteLooks.theme(palette, widget.brightness),
      child: PaletteTodayPreview(
        key: tried ? const Key('palettePreview') : null,
        bodyKey: body,
        world: widget.world,
        semanticsLabel: tried ? widget.semanticsLabel : null,
      ),
    );
  }

  Widget _covered(
    _Cover cover, {
    required bool tried,
    required bool superseded,
  }) {
    final moves = Listenable.merge([cover.run, _handleMoves]);
    double at() => _clipOf(cover);
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          clipper: _UpToEdge(moves, at, ltr: _ltr),
          child: _preview(cover.palette, cover.body, tried: tried),
        ),
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: superseded ? 0 : 1,
            duration: const Duration(milliseconds: 60),
            child: CustomPaint(
              painter: _EdgePainter(
                moves,
                at,
                ltr: _ltr,
                color: PaletteLooks.theme(
                  cover.palette,
                  widget.brightness,
                ).colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _handle() {
    final l10n = context.l10n;
    final tried = PaletteComparePreview.nameOf(widget.tried);
    final yours = PaletteComparePreview.nameOf(widget.yours);
    final laidOut = _laidOutAt == null ? _restAt : _laidOutAt! * _width;
    // Said for where the handle is going, or stands.
    final at = (_at.value == null ? _restAt : _at.value! * _width) / _restAt;
    final step = _width / 10 / _restAt;
    final least = math.min(_least, _restAt) / _restAt;
    String value(double share) => l10n.paletteCompareValue(
      (share.clamp(least, 1.0) * 100).round(),
      tried,
      yours,
    );
    // The moving layer spans the preview, so the handle is caught wherever
    // it is drawn, not only where it is laid out.
    return Positioned.fill(
      key: const ValueKey('handle'),
      child: PaintShift(
        animation: _handleMoves,
        offset: (_) => Offset((_handleAt - laidOut) * _side, 0),
        child: Stack(
          children: [
            PositionedDirectional(
              start: laidOut - _Handle.area.width / 2,
              top: 0,
              bottom: 0,
              child: CustomSingleChildLayout(
                delegate: const _BesideHeading(),
                child: Semantics(
                  container: true,
                  slider: true,
                  label: l10n.paletteCompareSpoken(yours),
                  value: value(at),
                  increasedValue: at < 1 ? value(at + step) : null,
                  decreasedValue: at > least ? value(at - step) : null,
                  onIncrease: at < 1 ? () => _step(1) : null,
                  onDecrease: at > least ? () => _step(-1) : null,
                  child: Theme(
                    data: PaletteLooks.theme(widget.tried, widget.brightness),
                    child: _HandleControl(
                      key: PaletteComparePreview.handleKey,
                      onTouch: _touch,
                      onHold: _hold,
                      onDrag: _drag,
                      onRelease: _release,
                      onLetGo: _letGo,
                      onStep: (right) => _step(right == _ltr ? 1 : -1),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clips the sides only: the preview ends between two pixels, and a clip
/// there would harden the row it shares with the panel below.
class _Sides extends CustomClipper<Rect> {
  const _Sides();

  static const double past = 2;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -past, size.width, size.height + past);

  @override
  bool shouldReclip(_Sides old) => false;
}

/// Clips to what lies before the edge.
class _UpToEdge extends CustomClipper<Rect> {
  final double Function() at;
  final bool ltr;

  _UpToEdge(Listenable moves, this.at, {required this.ltr})
    : super(reclip: moves);

  @override
  Rect getClip(Size size) {
    final x = at().clamp(0.0, size.width);
    return ltr
        ? Rect.fromLTRB(0, -_Sides.past, x, size.height + _Sides.past)
        : Rect.fromLTRB(
            size.width - x,
            -_Sides.past,
            size.width,
            size.height + _Sides.past,
          );
  }

  @override
  bool shouldReclip(_UpToEdge old) => true;
}

/// The edge itself: a 2 dp line in the new palette's ink.
class _EdgePainter extends CustomPainter {
  final double Function() at;
  final bool ltr;
  final Color color;

  _EdgePainter(
    Listenable moves,
    this.at, {
    required this.ltr,
    required this.color,
  }) : super(repaint: moves);

  @override
  void paint(Canvas canvas, Size size) {
    final x = at();
    if (x <= -1 || x >= size.width + 1) return;
    canvas.drawRect(
      Rect.fromLTWH((ltr ? x : size.width - x) - 1, 0, 2, size.height),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_EdgePainter old) => true;
}

/// Puts the handle beside the "This budget" heading, where the preview has
/// nothing to cover.
class _BesideHeading extends SingleChildLayoutDelegate {
  const _BesideHeading();

  @override
  Size getSize(BoxConstraints constraints) =>
      Size(_Handle.area.width, constraints.maxHeight);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(_Handle.area);

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    0,
    (size.height - _Handle.pill.height) * 0.74 -
        (childSize.height - _Handle.pill.height) / 2,
  );

  @override
  bool shouldRelayout(_BesideHeading old) => false;
}

/// The handle's touch and keys. It is held once a finger has moved
/// sideways by the system's own distance; a swipe up or down that starts on
/// it, slanted or not, scrolls the page and leaves it alone.
class _HandleControl extends StatefulWidget {
  /// A finger is down, not yet known to be a drag.
  final VoidCallback onTouch;
  final ValueChanged<Offset> onHold;
  final ValueChanged<Offset> onDrag;

  /// Let go, at this speed across (dp/s).
  final ValueChanged<double> onRelease;

  /// The touch was no drag.
  final VoidCallback onLetGo;

  /// An arrow key: true for right.
  final ValueChanged<bool> onStep;

  const _HandleControl({
    super.key,
    required this.onTouch,
    required this.onHold,
    required this.onDrag,
    required this.onRelease,
    required this.onLetGo,
    required this.onStep,
  });

  @override
  State<_HandleControl> createState() => _HandleControlState();
}

class _HandleControlState extends State<_HandleControl> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.resizeLeftRight,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(false),
        SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(true),
      },
      actions: {
        _StepIntent: CallbackAction<_StepIntent>(
          onInvoke: (intent) => widget.onStep(intent.right),
        ),
      },
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        // The slider's own actions speak for it.
        excludeFromSemantics: true,
        gestures: {
          HorizontalDragGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<
                HorizontalDragGestureRecognizer
              >(
                () => HorizontalDragGestureRecognizer(debugOwner: this),
                (recognizer) => recognizer
                  ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
                  ..onDown = ((_) => widget.onTouch())
                  ..onStart = ((d) => widget.onHold(d.globalPosition))
                  ..onUpdate = ((d) => widget.onDrag(d.globalPosition))
                  ..onEnd = ((d) =>
                      widget.onRelease(d.velocity.pixelsPerSecond.dx))
                  ..onCancel = widget.onLetGo,
              ),
        },
        child: _Handle(focused: _focused),
      ),
    );
  }
}

class _StepIntent extends Intent {
  final bool right;

  const _StepIntent(this.right);
}

/// The handle as drawn, a 28 × 44 dp pill with two grip lines, in the
/// middle of the [area] that takes a touch.
class _Handle extends StatelessWidget {
  final bool focused;

  const _Handle({this.focused = false});

  static const Size area = Size(56, 72);
  static const Size pill = Size(28, 44);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    Widget grip() => Container(
      width: 2,
      height: 14,
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(1),
      ),
    );
    return SizedBox.fromSize(
      size: area,
      child: Center(
        child: Container(
          width: pill.width,
          height: pill.height,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: focused
                ? Border.all(
                    color: context.line.focus,
                    width: LineShapes.focusWidth,
                  )
                : Border.all(color: ink),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [grip(), const SizedBox(width: 4), grip()],
          ),
        ),
      ),
    );
  }
}
