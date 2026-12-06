import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';

/// The Amount screen's typed figure (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.2 item 4 and its motion
/// table): "30,000.5" drawn one child per character, keyed `w0…` (whole
/// digits from the left), `c1…` (commas, counted from the right), `dot` and
/// `d0…` (decimals), so a digit keeps its identity while the commas move
/// around it.
///
/// * A new character fades in from 0.22 em to the right at 0.9 scale
///   (150 ms, [AppMotion.lineOut]); a new digit waits 40 ms so the commas
///   have cleared its place, except the first one and the commas
///   themselves.
/// * Characters that move glide from where they are drawn (150 ms).
/// * A leaving character leaves a ghost where it stood that lifts 6 dp,
///   shrinks to 0.92 and fades (120 ms, [AppMotion.lineIn]).
/// * It never wraps: a figure wider than its box is scaled down from its
///   start edge, and the scale glides (150 ms) from where it is.
/// * Empty, it shows a placeholder "0" in [placeholderStyle].
///
/// All of it is instant under reduced motion. The figure is one image
/// node with [semanticsLabel].
class AmountFigure extends StatefulWidget {
  /// The typed text: digits, at most one ".", no grouping ("30000.5").
  final String text;

  /// Whole digits and commas, sized (no text scaling is applied).
  final TextStyle style;

  /// The point and the decimals.
  final TextStyle decimalStyle;

  /// The "0" shown while [text] is empty.
  final TextStyle placeholderStyle;

  /// The box height; the glyphs sit on a shared baseline at its bottom.
  final double height;

  final String semanticsLabel;

  const AmountFigure({
    super.key,
    required this.text,
    required this.style,
    required this.decimalStyle,
    required this.placeholderStyle,
    required this.height,
    required this.semanticsLabel,
  });

  @override
  State<AmountFigure> createState() => _AmountFigureState();
}

/// What a glyph is drawn as.
enum _Kind { whole, comma, decimal, placeholder }

class _Token {
  final String key;
  final String char;
  final _Kind kind;
  const _Token(this.key, this.char, this.kind);
}

/// The characters of [raw], keyed so digits keep their identity.
List<_Token> _tokens(String raw) {
  if (raw.isEmpty) return const [_Token('ph', '0', _Kind.placeholder)];
  final dot = raw.indexOf('.');
  final whole = dot < 0 ? raw : raw.substring(0, dot);
  final out = <_Token>[];
  final n = whole.length;
  for (var i = 0; i < n; i++) {
    out.add(_Token('w$i', whole[i], _Kind.whole));
    final fromRight = n - 1 - i;
    if (fromRight > 0 && fromRight % 3 == 0) {
      out.add(_Token('c${fromRight ~/ 3}', ',', _Kind.comma));
    }
  }
  if (dot >= 0) {
    out.add(const _Token('dot', '.', _Kind.decimal));
    final decimals = raw.substring(dot + 1);
    for (var i = 0; i < decimals.length; i++) {
      out.add(_Token('d$i', decimals[i], _Kind.decimal));
    }
  }
  return out;
}

/// How long a new digit waits for the commas to clear its place.
const Duration _newDigitDelay = Duration(milliseconds: 40);

/// The ghost's lift.
const double _ghostLift = 6;

class _Glyph {
  final String key;
  String char;
  _Kind kind;

  /// Where it is laid out, from the figure's start (unscaled).
  double x = 0;
  double top = 0;

  /// Its arrival: 0 → 1.
  final AnimationController enter;

  /// Its glide: 0 (at [moveFrom] from [x]) → 1 (at [x]).
  final AnimationController move;
  double moveFrom = 0;

  _Glyph(this.key, this.char, this.kind, TickerProvider vsync)
    : enter = AnimationController(vsync: vsync, value: 1),
      move = AnimationController(
        vsync: vsync,
        duration: AppMotion.fast,
        value: 1,
      );

  /// The glide's offset from [x] as drawn now.
  double get offset => moveFrom * (1 - AppMotion.lineOut.transform(move.value));

  void dispose() {
    enter.dispose();
    move.dispose();
  }
}

class _Ghost {
  final String char;
  final _Kind kind;
  final double x;
  final double top;
  final AnimationController controller;
  _Ghost(this.char, this.kind, this.x, this.top, this.controller);
}

class _AmountFigureState extends State<AmountFigure>
    with TickerProviderStateMixin {
  final Map<String, _Glyph> _glyphs = {};
  final List<_Ghost> _ghosts = [];
  List<_Token> _order = const [];
  double _width = 0;

  @override
  void initState() {
    super.initState();
    _sync(animate: false);
  }

  @override
  void didUpdateWidget(AmountFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.style != widget.style ||
        oldWidget.decimalStyle != widget.decimalStyle) {
      _sync(
        animate: oldWidget.text != widget.text && !AppMotion.isReduced(context),
      );
    }
  }

  @override
  void dispose() {
    for (final g in _glyphs.values) {
      g.dispose();
    }
    for (final g in _ghosts) {
      g.controller.dispose();
    }
    super.dispose();
  }

  TextStyle _styleFor(_Kind kind) => switch (kind) {
    _Kind.whole || _Kind.comma => widget.style,
    _Kind.decimal => widget.decimalStyle,
    _Kind.placeholder => widget.placeholderStyle,
  };

  TextPainter _paint(String char, _Kind kind) => TextPainter(
    text: TextSpan(text: char, style: _styleFor(kind)),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  void _sync({required bool animate}) {
    final tokens = _tokens(widget.text);
    final keep = {for (final t in tokens) t.key};
    final fromEmpty = _glyphs.containsKey('ph') && !keep.contains('ph');

    // The shared baseline: the whole digits' own, at the box's bottom.
    final ref = _paint('0', _Kind.whole);
    final baseline =
        widget.height -
        ref.height +
        ref.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    ref.dispose();

    // Leaving characters: a ghost where each stood (the placeholder just
    // goes).
    for (final key in _glyphs.keys.toList()) {
      if (keep.contains(key)) continue;
      final g = _glyphs.remove(key)!;
      _enterCurves.remove(key);
      if (animate && g.kind != _Kind.placeholder) {
        final c = AnimationController(vsync: this, duration: AppMotion.micro);
        final ghost = _Ghost(g.char, g.kind, g.x + g.offset, g.top, c);
        _ghosts.add(ghost);
        c.forward().whenComplete(() {
          if (!mounted) return;
          setState(() => _ghosts.remove(ghost));
          c.dispose();
        });
      }
      g.dispose();
    }

    var x = 0.0;
    for (final t in tokens) {
      final tp = _paint(t.char, t.kind);
      final top =
          baseline -
          tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      var g = _glyphs[t.key];
      if (g == null) {
        g = _Glyph(t.key, t.char, t.kind, this);
        _glyphs[t.key] = g;
        if (animate) {
          final wait = fromEmpty || t.kind == _Kind.comma
              ? Duration.zero
              : _newDigitDelay;
          final total = wait + AppMotion.fast;
          g.enter
            ..duration = total
            ..forward(from: 0);
          _enterCurves[t.key] = Interval(
            wait.inMicroseconds / total.inMicroseconds,
            1,
            curve: AppMotion.lineOut,
          );
        }
      } else {
        g
          ..char = t.char
          ..kind = t.kind;
        if (animate) {
          final from = g.offset + (g.x - x);
          if (from.abs() > 0.5) {
            g.moveFrom = from;
            g.move.forward(from: 0);
          }
        }
      }
      g
        ..x = x
        ..top = top;
      x += tp.width;
      tp.dispose();
    }
    _order = tokens;
    _width = x;
  }

  /// Each new glyph's arrival curve (its delay, then [AppMotion.lineOut]).
  final Map<String, Curve> _enterCurves = {};

  Widget _glyph(String char, _Kind kind) => Text(
    char,
    style: _styleFor(kind),
    textScaler: TextScaler.noScaling,
    maxLines: 1,
    softWrap: false,
    textDirection: TextDirection.ltr,
  );

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.isReduced(context);
    final listenables = <Listenable>[
      for (final g in _glyphs.values) ...[g.enter, g.move],
      for (final g in _ghosts) g.controller,
    ];
    final figure = AnimatedBuilder(
      animation: Listenable.merge(listenables),
      builder: (context, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (final ghost in _ghosts)
            _placed(
              x: ghost.x,
              top: ghost.top,
              opacity: 1 - AppMotion.lineIn.transform(ghost.controller.value),
              dy:
                  -_ghostLift *
                  AppMotion.lineIn.transform(ghost.controller.value),
              scale:
                  1 - 0.08 * AppMotion.lineIn.transform(ghost.controller.value),
              child: _glyph(ghost.char, ghost.kind),
            ),
          for (final t in _order)
            if (_glyphs[t.key] case final g?) _arriving(g),
        ],
      ),
    );

    return Semantics(
      image: true,
      label: widget.semanticsLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final fit = _width <= 0
                  ? 1.0
                  : math.min(1.0, constraints.maxWidth / _width);
              return TweenAnimationBuilder<double>(
                tween: Tween(end: fit),
                duration: reduced ? Duration.zero : AppMotion.fast,
                curve: AppMotion.lineOut,
                builder: (context, scale, child) => OverflowBox(
                  alignment: AlignmentDirectional.bottomStart,
                  minWidth: 0,
                  maxWidth: double.infinity,
                  child: Transform.scale(
                    scale: scale,
                    alignment: AlignmentDirectional.bottomStart,
                    child: child,
                  ),
                ),
                child: SizedBox(
                  width: _width,
                  height: widget.height,
                  child: figure,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _arriving(_Glyph g) {
    final curve = _enterCurves[g.key] ?? AppMotion.lineOut;
    final t = curve.transform(g.enter.value);
    final em = _styleFor(g.kind).fontSize ?? 14;
    return _placed(
      x: g.x + g.offset + 0.22 * em * (1 - t),
      top: g.top,
      opacity: t,
      dy: 0,
      scale: 0.9 + 0.1 * t,
      child: _glyph(g.char, g.kind),
    );
  }

  Widget _placed({
    required double x,
    required double top,
    required double opacity,
    required double dy,
    required double scale,
    required Widget child,
  }) {
    Widget out = child;
    if (scale != 1 || dy != 0) {
      out = Transform(
        alignment: const Alignment(-1, 0.6),
        transform: Matrix4.translationValues(0, dy, 0)
          ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
        child: out,
      );
    }
    if (opacity < 1) {
      out = Opacity(opacity: opacity.clamp(0.0, 1.0), child: out);
    }
    return Positioned(left: x, top: top, child: out);
  }
}
