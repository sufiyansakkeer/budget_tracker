import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../dashboard/presentation/line/line_geometry.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import '../../../dashboard/presentation/line/line_row_layout.dart';
import '../../../dashboard/presentation/line/line_styles.dart';
import '../../../dashboard/presentation/line/platform_painter.dart';

/// Home's day bar with nothing spent yet ("all of it left today"), drawn
/// as Home's map draws it: the same geometry ([LineGeometry.map]), sizes
/// and colours as [PlatformPainter], so at the same width it is
/// pixel-identical to Home. Used by Welcome and Amount (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.1 item 5 and §2.2 item 5).
///
/// Top to bottom, at the width it is given:
/// * [RowLayout.mapAbove] (4) of room, then the row, [PlatformPainter.height]
///   (38) tall: the tangerine platform (14 tall, radius 7 at the start,
///   to 3 short of the end), the "here" ring centred on the start (20 dp,
///   `fg` centre in a 5 dp `brand` border, 2 dp `bg` halo), the end stop
///   (5 × 26 `fg`, `bg` halo) and the bracket (9 tall) under the whole row;
/// * 1 dp, then the [words] slot, start-aligned under the bracket's start
///   (pass a [DayBarWords] for Home's own "₹967.74 left today").
///
/// **Empty and full** ([full]): empty scales the platform to 0 from its
/// start, the ring turns `bg` with a `hair` border, the stop `track` and
/// the bracket `hair`. The platform grows over 240 ms on
/// [AppMotion.lineOut] and shrinks over 160 ms on [AppMotion.lineIn]; the
/// colours change over 160 ms, linear. A change mid-move starts from where
/// it is. Instant under reduced motion. The first build draws [full] at
/// rest. [rail] adds the `hair` rail under the platform, so the empty bar
/// still shows its length (Amount).
///
/// **Welcome's reveal**: [showPlatform], [ringOpacity] / [ringScale]
/// (about the ring's centre), [stopOpacity] / [stopScaleY] (about the
/// stop's centre) and [bracketReveal] (0 = clipped away, 1 = whole,
/// revealed from the start) are drawn as given, every build; drive them
/// from your own controllers. They default to the bar at rest.
///
/// **Semantics**: with [semanticsLabel] the drawing is one image with that
/// label; without it the drawing is excluded. The [words] keep their own
/// semantics (wrap them in [ExcludeSemantics] if your label says them).
class DayBarPreview extends StatefulWidget {
  /// Full (Home's colours, platform shown) or empty; see the class comment.
  final bool full;

  /// The `hair` rail under the platform.
  final bool rail;

  /// Under the bracket; null leaves the slot out.
  final Widget? words;

  /// Draws the platform (Welcome hides it while the share moves).
  final bool showPlatform;
  final double ringOpacity;
  final double ringScale;
  final double stopOpacity;
  final double stopScaleY;

  /// How much of the bracket shows, from its start: 0 to 1.
  final double bracketReveal;

  /// The drawing's image label; null excludes the drawing from semantics.
  final String? semanticsLabel;

  const DayBarPreview({
    super.key,
    this.full = true,
    this.rail = false,
    this.words,
    this.showPlatform = true,
    this.ringOpacity = 1,
    this.ringScale = 1,
    this.stopOpacity = 1,
    this.stopScaleY = 1,
    this.bracketReveal = 1,
    this.semanticsLabel,
  });

  /// Key of the drawing itself (the row and bracket).
  static const Key drawingKey = Key('dayBarPreviewDrawing');

  @override
  State<DayBarPreview> createState() => DayBarPreviewState();
}

/// [DayBarPreview]'s state; public only for tests to read what is drawn.
class DayBarPreviewState extends State<DayBarPreview>
    with TickerProviderStateMixin {
  /// The platform's scaleX, as drawn.
  late final AnimationController _platform;

  /// Empty (0) to full (1) colours, as drawn.
  late final AnimationController _colour;

  /// The platform's scaleX as drawn now (0 empty, 1 full).
  @visibleForTesting
  double get debugPlatformScale => _platform.value;

  /// The colours as drawn now: 0 empty, 1 full.
  @visibleForTesting
  double get debugFullness => _colour.value;

  @override
  void initState() {
    super.initState();
    final rest = widget.full ? 1.0 : 0.0;
    _platform = AnimationController(vsync: this, value: rest);
    _colour = AnimationController(vsync: this, value: rest);
  }

  @override
  void didUpdateWidget(DayBarPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.full == widget.full) return;
    final target = widget.full ? 1.0 : 0.0;
    if (AppMotion.isReduced(context)) {
      _platform.value = target;
      _colour.value = target;
      return;
    }
    _platform.animateTo(
      target,
      duration: widget.full ? AppMotion.medium : AppMotion.crossFade,
      curve: widget.full ? AppMotion.lineOut : AppMotion.lineIn,
    );
    _colour.animateTo(
      target,
      duration: AppMotion.crossFade,
      curve: Curves.linear,
    );
  }

  @override
  void dispose() {
    _platform.dispose();
    _colour.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget drawing = SizedBox(
      key: DayBarPreview.drawingKey,
      height: PlatformPainter.height,
      width: double.infinity,
      child: CustomPaint(
        painter: _DayBarPainter(
          platform: _platform,
          colour: _colour,
          line: context.line,
          ground: theme.scaffoldBackgroundColor,
          ink: theme.colorScheme.onSurface,
          dark: theme.brightness == Brightness.dark,
          rail: widget.rail,
          showPlatform: widget.showPlatform,
          ringOpacity: widget.ringOpacity,
          ringScale: widget.ringScale,
          stopOpacity: widget.stopOpacity,
          stopScaleY: widget.stopScaleY,
          bracketReveal: widget.bracketReveal,
        ),
      ),
    );
    final label = widget.semanticsLabel;
    drawing = label == null
        ? ExcludeSemantics(child: drawing)
        : Semantics(
            image: true,
            label: CurrencyFormatter.speechLabel(label) ?? label,
            child: ExcludeSemantics(child: drawing),
          );
    final words = widget.words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: RowLayout.mapAbove),
        drawing,
        if (words != null) ...[
          const SizedBox(height: 1),
          Align(alignment: AlignmentDirectional.topStart, child: words),
        ],
      ],
    );
  }
}

/// Home's bracket words, "₹967.74 left today": the figure (22 sp 800,
/// `fg`) then the words (17 sp 600), in Home's map styles
/// ([LineStyles.forMap]), read as one sentence.
class DayBarWords extends StatelessWidget {
  /// "₹967.74"; null shows [words] alone.
  final String? figure;

  /// "left today".
  final String words;

  const DayBarWords({super.key, this.figure, required this.words});

  @override
  Widget build(BuildContext context) {
    final styles = LineStyles.of(context).forMap;
    final span = TextSpan(
      children: [
        if (figure != null) TextSpan(text: figure, style: styles.bracketFigure),
        TextSpan(
          text: figure == null ? words : ' $words',
          style: styles.bracketWords,
        ),
      ],
    );
    return Text.rich(
      span,
      semanticsLabel: CurrencyFormatter.speechLabel(span.toPlainText()),
    );
  }
}

class _DayBarPainter extends CustomPainter {
  final Animation<double> platform;
  final Animation<double> colour;
  final LineTokens line;
  final Color ground;
  final Color ink;
  final bool dark;
  final bool rail;
  final bool showPlatform;
  final double ringOpacity;
  final double ringScale;
  final double stopOpacity;
  final double stopScaleY;
  final double bracketReveal;

  _DayBarPainter({
    required this.platform,
    required this.colour,
    required this.line,
    required this.ground,
    required this.ink,
    required this.dark,
    required this.rail,
    required this.showPlatform,
    required this.ringOpacity,
    required this.ringScale,
    required this.stopOpacity,
    required this.stopScaleY,
    required this.bracketReveal,
  }) : super(repaint: Listenable.merge([platform, colour]));

  static Color _faded(Color c, double opacity) =>
      c.withValues(alpha: c.a * opacity.clamp(0.0, 1.0));

  Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    // Home's map with nothing spent: the platform is the whole of today.
    final g = LineGeometry.map(
      rowWidth: size.width,
      safe: 1,
      spentInOrder: const [],
      daysAfterToday: 0,
      today: DateTime(2000),
    );
    final f = LineFrame.of(g);
    final t = colour.value;
    const centre = PlatformPainter.rowHeight / 2;

    RRect platformShape(double x, double w) => RRect.fromRectAndCorners(
      Rect.fromLTWH(x, 6, w, 14),
      topLeft: const Radius.circular(7),
      bottomLeft: const Radius.circular(7),
    );

    final rest = f.rest;
    if (rest != null) {
      if (rail) {
        canvas.drawRRect(platformShape(rest.x, rest.w), _fill(line.hair));
      }
      final scale = platform.value;
      if (showPlatform && scale > 0) {
        canvas.drawRRect(
          platformShape(rest.x, rest.w * scale),
          _fill(line.brand),
        );
      }
    }

    // The end stop, as Home's buffer stop.
    final stopX = f.stop?.x ?? g.stopX;
    if (stopOpacity > 0) {
      canvas.save();
      canvas.translate(stopX, centre);
      canvas.scale(1, stopScaleY);
      canvas.translate(-stopX, -centre);
      final stop = Rect.fromLTWH(stopX - 2.5, 0, 5, PlatformPainter.rowHeight);
      final halo = dark ? 3.0 : 2.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(stop.inflate(halo), const Radius.circular(4)),
        _fill(_faded(ground, stopOpacity)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(stop, const Radius.circular(2)),
        _fill(_faded(Color.lerp(line.track, ink, t)!, stopOpacity)),
      );
      canvas.restore();
    }

    // "Here", on the start: nothing spent yet.
    final ring = f.ring;
    if (ring != null && ringOpacity > 0) {
      final c = Offset(ring.x, centre);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(ringScale);
      canvas.translate(-c.dx, -c.dy);
      canvas.drawCircle(c, 12, _fill(_faded(ground, ringOpacity)));
      canvas.drawCircle(
        c,
        10,
        _fill(_faded(Color.lerp(line.hair, line.brand, t)!, ringOpacity)),
      );
      canvas.drawCircle(
        c,
        5,
        _fill(_faded(Color.lerp(ground, ink, t)!, ringOpacity)),
      );
      canvas.restore();
    }

    final b = f.bracket;
    if (b != null && bracketReveal > 0) {
      const top = PlatformPainter.rowHeight + PlatformPainter.bracketGap;
      const tall = PlatformPainter.bracketHeight;
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(b.x, top, b.w * bracketReveal.clamp(0.0, 1.0), tall),
      );
      final paint = _fill(Color.lerp(line.hair, ink, t)!);
      canvas.drawRect(
        Rect.fromLTRB(b.x, top + tall - 2, b.x + b.w, top + tall),
        paint,
      );
      for (final x in [b.x, b.x + b.w - 3]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, top, 3, tall),
            const Radius.circular(1),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DayBarPainter old) =>
      old.platform != platform ||
      old.colour != colour ||
      old.line != line ||
      old.ground != ground ||
      old.ink != ink ||
      old.dark != dark ||
      old.rail != rail ||
      old.showPlatform != showPlatform ||
      old.ringOpacity != ringOpacity ||
      old.ringScale != ringScale ||
      old.stopOpacity != stopOpacity ||
      old.stopScaleY != stopScaleY ||
      old.bracketReveal != bracketReveal;
}
