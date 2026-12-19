import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import 'svg_path.dart';

part 'category_glyph_paths.dart';

/// A category's icon (spec §1.5, line 79): the app's own hand-drawn line
/// set on a 24 × 24 grid, in one ink, never a money colour. [selected]
/// draws the icon's solid (closed shapes filled, details cut out, so the
/// ground shows through them whatever it is).
///
/// The line keeps its weight at every size: 2 dp from 20 to 32 dp, 1.75 at
/// 18 (chips), 1.5 at 16 and below, 3 from 48. Icons keep their size under
/// text scaling.
///
/// A key the set doesn't have (none chosen yet, or one from a newer
/// backup) draws [name]'s first letter alone, no ring: a plain ring is a
/// money shape. Without a name it draws the General icon.
class CategoryIcon extends StatelessWidget {
  /// The stored icon key (`CategoryCatalog.iconNames`).
  final String? iconKey;
  final double size;

  /// Defaults to the ambient [IconTheme]'s colour.
  final Color? color;
  final bool selected;

  /// The category's name, for the letter a missing icon draws.
  final String? name;

  /// Announced when given; otherwise the icon is decoration beside words
  /// that already say what it is.
  final String? semanticLabel;

  const CategoryIcon(
    this.iconKey, {
    super.key,
    this.size = row,
    this.color,
    this.selected = false,
    this.name,
    this.semanticLabel,
  });

  /// The spec's sizes: 18 dp on chips, 22 dp for a category in a row.
  static const double chip = 18;
  static const double row = 22;

  /// Whether the drawn set has [key].
  static bool has(String? key) =>
      key != null && _outline.containsKey(_alias(key));

  /// Every key the set draws, in the catalogue's order.
  static Iterable<String> get keys => _outline.keys;

  /// The line's weight in dp at [size] dp.
  static double strokeAt(double size) => size <= 16
      ? 1.5
      : size <= 18
      ? 1.75
      : size >= 48
      ? 3
      : 2;

  @override
  Widget build(BuildContext context) {
    final ink =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    final key = iconKey == null ? null : _alias(iconKey!);
    final Widget drawn;
    if (key != null && _outline.containsKey(key)) {
      drawn = CustomPaint(
        size: Size.square(size),
        painter: _GlyphPainter(
          parts: _built(key, solid: selected),
          color: ink,
          strokeDp: strokeAt(size),
        ),
      );
    } else if (name != null && name!.trim().isNotEmpty) {
      drawn = _Letter(name: name!, size: size, color: ink);
    } else {
      drawn = CustomPaint(
        size: Size.square(size),
        painter: _GlyphPainter(
          parts: _built('category', solid: selected),
          color: ink,
          strokeDp: strokeAt(size),
        ),
      );
    }
    final box = SizedBox.square(dimension: size, child: drawn);
    if (semanticLabel == null) return ExcludeSemantics(child: box);
    return Semantics(label: semanticLabel, image: true, child: box);
  }
}

/// [CategoryIcon]'s outline, drawn in once when it mounts: each line runs
/// from its start over 200 ms (ease-out, 80 ms in), and the dots fade in
/// over 120 ms (160 ms in). It plays only where a new category is saved,
/// the one rare moment an icon animates (a recorded deviation: the spec's
/// motion is transform and opacity). With reduced motion it is drawn at
/// once.
class CategoryIconDrawIn extends StatefulWidget {
  final String? iconKey;
  final String? name;
  final double size;
  final Color? color;

  const CategoryIconDrawIn(
    this.iconKey, {
    super.key,
    this.name,
    this.size = CategoryIcon.row,
    this.color,
  });

  static const Duration duration = Duration(milliseconds: 280);

  @override
  State<CategoryIconDrawIn> createState() => _CategoryIconDrawInState();
}

class _CategoryIconDrawInState extends State<CategoryIconDrawIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: CategoryIconDrawIn.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.isReduced(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final key = widget.iconKey == null ? null : _alias(widget.iconKey!);
    if (key == null || !_outline.containsKey(key)) {
      // A letter has nothing to draw in.
      return CategoryIcon(
        widget.iconKey,
        size: widget.size,
        color: widget.color,
        name: widget.name,
      );
    }
    final ink =
        widget.color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    // Its own layer: the ticks repaint only the icon.
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _GlyphPainter(
            parts: _built(key, solid: false),
            color: ink,
            strokeDp: CategoryIcon.strokeAt(widget.size),
            drawIn: _c,
          ),
        ),
      ),
    );
  }
}

/// The name's first letter, upper case, alone: no ring (a money shape).
class _Letter extends StatelessWidget {
  final String name;
  final double size;
  final Color color;

  const _Letter({required this.name, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().characters.first.toUpperCase();
    final base = Theme.of(context).textTheme.titleLarge ?? const TextStyle();
    return Center(
      child: Text(
        letter,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        textAlign: TextAlign.center,
        // Icons keep their size under text scaling; so does the letter
        // standing in for one.
        textScaler: TextScaler.noScaling,
        style: base.copyWith(
          fontSize: (size * 0.82).roundToDouble(),
          fontWeight: FontWeight.w800,
          height: 1,
          color: color,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

// ── Paths ───────────────────────────────────────────────────────────────

/// Keys older builds stored for the same picture.
String _alias(String key) => key == 'receipt' ? 'receipt_long' : key;

class _BuiltPart {
  final GlyphLayer layer;
  final Path path;
  List<ui.PathMetric>? _metrics;
  _BuiltPart(this.layer, this.path);

  List<ui.PathMetric> get metrics =>
      _metrics ??= path.computeMetrics().toList(growable: false);
}

final Map<String, List<_BuiltPart>> _cache = {};

/// The 45° turn about the grid's centre a tilted part takes.
/// Column-major, as [Path.transform] takes it; clockwise on screen, as
/// SVG's `rotate(45 12 12)`.
final Float64List _tilt = () {
  final c = math.cos(math.pi / 4), s = math.sin(math.pi / 4);
  return Float64List.fromList([
    c, s, 0, 0, //
    -s, c, 0, 0, //
    0, 0, 1, 0, //
    12 - 12 * c + 12 * s, 12 - 12 * s - 12 * c, 0, 1,
  ]);
}();

/// Each icon's paths, read once and kept.
List<_BuiltPart> _built(String key, {required bool solid}) =>
    _cache.putIfAbsent('$key${solid ? '#solid' : ''}', () {
      final parts = (solid ? _solid : _outline)[key]!;
      return [
        for (final p in parts)
          _BuiltPart(
            p.layer,
            p.tilt ? parseSvgPath(p.d).transform(_tilt) : parseSvgPath(p.d),
          ),
      ];
    });

class _GlyphPainter extends CustomPainter {
  final List<_BuiltPart> parts;
  final Color color;
  final double strokeDp;

  /// Runs the draw-in when given (0 nothing, 1 drawn).
  final Animation<double>? drawIn;

  _GlyphPainter({
    required this.parts,
    required this.color,
    required this.strokeDp,
    this.drawIn,
  }) : super(repaint: drawIn);

  static const _strokeIn = Interval(80 / 280, 1, curve: AppMotion.lineOut);
  static const _fillIn = Interval(160 / 280, 1, curve: AppMotion.lineOut);

  bool get _cuts => parts.any(
    (p) =>
        p.layer == GlyphLayer.knock ||
        p.layer == GlyphLayer.knockFill ||
        p.layer == GlyphLayer.solidRing,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);
    final width = strokeDp / scale;
    final t = drawIn?.value;
    final strokeT = t == null ? 1.0 : _strokeIn.transform(t);
    final fillT = t == null ? 1.0 : _fillIn.transform(t);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true
      ..color = color;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..color = color;
    final cutLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true
      ..blendMode = BlendMode.dstOut
      ..color = const Color(0xFF000000);
    final cutFill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..blendMode = BlendMode.dstOut
      ..color = const Color(0xFF000000);

    // Cut-outs clear only this icon's own ink, in its own layer.
    final cuts = _cuts;
    if (cuts) {
      canvas.saveLayer(const Rect.fromLTWH(-4, -4, 32, 32), Paint());
    }
    for (final p in parts) {
      switch (p.layer) {
        case GlyphLayer.stroke:
          if (strokeT >= 1) {
            canvas.drawPath(p.path, line);
          } else if (strokeT > 0) {
            for (final m in p.metrics) {
              canvas.drawPath(m.extractPath(0, m.length * strokeT), line);
            }
          }
        case GlyphLayer.fill:
          if (fillT >= 1) {
            canvas.drawPath(p.path, fill);
          } else if (fillT > 0) {
            canvas.drawPath(
              p.path,
              Paint()
                ..isAntiAlias = true
                ..color = color.withValues(alpha: color.a * fillT),
            );
          }
        case GlyphLayer.solid:
          canvas.drawPath(p.path, fill);
          canvas.drawPath(p.path, line);
        case GlyphLayer.knock:
          canvas.drawPath(p.path, cutLine);
        case GlyphLayer.knockFill:
          canvas.drawPath(p.path, cutFill);
        case GlyphLayer.solidRing:
          canvas.drawPath(p.path, fill);
          canvas.drawPath(p.path, cutLine);
      }
    }
    if (cuts) canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      !identical(old.parts, parts) ||
      old.color != color ||
      old.strokeDp != strokeDp ||
      old.drawIn != drawIn;
}
