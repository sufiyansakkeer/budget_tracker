import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../currency/currency_formatter.dart';

/// A thin tick drawn across an [AppTrack], e.g. "today" on a budget period
/// or the day free money runs out.
@immutable
class TrackMarker {
  /// 0–1 along the track.
  final double position;
  final Color color;

  const TrackMarker({required this.position, required this.color});
}

/// A rounded progress track with an animated fill and optional [markers].
///
/// It never picks a colour from a ratio (an 80%-used threshold): the caller
/// passes the colour of the status the bar shows, so a bar can never
/// disagree with the chip beside it. The fill moves from its previous
/// value over [AppMotion.move] by scale alone, and its colour changes at
/// once (spec §5: transform and opacity only); instant under reduced
/// motion. It fills from the start edge, so
/// in a right-to-left layout it fills, and places markers, from the right.
class AppTrack extends StatelessWidget {
  /// 0–1; values outside are clamped.
  final double value;
  final Color color;
  final Color? trackColor;
  final double height;
  final List<TrackMarker> markers;

  /// Spoken as "label, value", e.g. "Spent today, 66%"; money in either
  /// keeps its currency ([CurrencyFormatter.forSpeech]).
  final String? semanticLabel;
  final String? semanticValue;

  const AppTrack({
    super.key,
    required this.value,
    required this.color,
    this.trackColor,
    this.height = AppSizes.progressSm,
    this.markers = const [],
    this.semanticLabel,
    this.semanticValue,
  });

  /// How far a marker extends above and below the track.
  static const double _markerOverhang = 4;
  static const double _markerWidth = 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clamped = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    final overhang = markers.isEmpty ? 0.0 : _markerOverhang;
    final track = trackColor ?? theme.colorScheme.surfaceContainerHighest;
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;

    return Semantics(
      label: semanticLabel == null
          ? null
          : CurrencyFormatter.forSpeech(semanticLabel!),
      value: CurrencyFormatter.forSpeech(
        semanticValue ?? '${(clamped * 100).round()}%',
      ),
      child: ExcludeSemantics(
        child: SizedBox(
          height: height + overhang * 2,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    top: overhang,
                    height: height,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: track,
                        borderRadius: AppSpacing.borderRadiusFull,
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    top: overhang,
                    height: height,
                    child: _TrackFill(
                      value: clamped,
                      color: color,
                      width: width,
                      reduced: AppMotion.isReduced(context),
                    ),
                  ),
                  for (final m in markers)
                    Positioned.directional(
                      textDirection: direction,
                      start:
                          (width * m.position.clamp(0.0, 1.0) -
                                  _markerWidth / 2)
                              .clamp(0.0, width - _markerWidth),
                      top: 0,
                      width: _markerWidth,
                      height: height + overhang * 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: m.color,
                          borderRadius: AppSpacing.borderRadiusFull,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The fill, laid out once per value change at the wider of the old and
/// new widths, then scaled from the start edge between them, so a frame
/// costs a transform, not a layout. At rest the scale is 1 and the fill is
/// exactly its value's width.
class _TrackFill extends StatefulWidget {
  final double value;
  final Color color;
  final double width;
  final bool reduced;

  const _TrackFill({
    required this.value,
    required this.color,
    required this.width,
    required this.reduced,
  });

  @override
  State<_TrackFill> createState() => _TrackFillState();
}

class _TrackFillState extends State<_TrackFill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late double _from = widget.value;
  late double _to = widget.value;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: AppMotion.move, value: 1);
  }

  double get _now =>
      _from + (_to - _from) * AppMotion.lineInOut.transform(_c.value);

  @override
  void didUpdateWidget(covariant _TrackFill old) {
    super.didUpdateWidget(old);
    if (widget.value == _to) return;
    // Retarget from wherever the fill is now, so a change mid-move
    // continues instead of jumping.
    _from = _now;
    _to = widget.value;
    if (widget.reduced) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final widest = _from > _to ? _from : _to;
    if (widest <= 0) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: widget.width * widest,
        height: double.infinity,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => Transform(
            alignment: AlignmentDirectional.centerStart.resolve(
              Directionality.maybeOf(context) ?? TextDirection.ltr,
            ),
            transform: Matrix4.diagonal3Values(_now / widest, 1, 1),
            child: child,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: AppSpacing.borderRadiusFull,
            ),
          ),
        ),
      ),
    );
  }
}
