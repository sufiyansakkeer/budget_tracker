import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../dashboard/presentation/line/line_direction.dart';

/// The outlined piece's name, written on the bar (the spec): "this
/// expense" (or "this payment") just above the dashed piece, its start
/// edge on the piece's start edge, with a 2 dp rule that runs down to the
/// bar, so the piece names itself and needs no key line under the map.
///
/// [startX] is the piece's start in the line's left-to-right geometry, read
/// at paint time, so the label rides the piece as it moves and stretches
/// (each tick of [animation] repaints it; no build per frame). It stays
/// inside the row: near the end it stops where the words still fit. The
/// row keeps its height while there is no piece ([visible] false), so the
/// form doesn't jump on the first digit; the words fade in and out (160 ms;
/// at once with reduced motion). Hidden from screen readers: the map's own
/// label already says what the expense does.
class DraftPieceLabel extends StatelessWidget {
  final String text;

  /// The row's width, the same as the bar's.
  final double width;

  /// The piece's start, from the left in left-to-right geometry.
  final double Function() startX;

  /// Ticks while the bar moves; null for a bar that doesn't.
  final Listenable? animation;

  final bool visible;

  const DraftPieceLabel({
    super.key,
    required this.text,
    required this.width,
    required this.startX,
    this.animation,
    this.visible = true,
  });

  /// The rule's width and the gap between it and the words.
  static const double _rule = 2;
  static const double _gap = 4;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final direction = Directionality.of(context);
    final style = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 12.5,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: ink,
    );
    final measure = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: direction,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final labelWidth = measure.width + _rule + _gap;
    measure.dispose();
    double start() =>
        startX().clamp(0.0, math.max(0.0, width - labelWidth)).toDouble();

    final label = Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: _rule + _gap),
          child: Text(text, style: style, maxLines: 1, softWrap: false),
        ),
        // Runs from the words down to the bar's top edge.
        PositionedDirectional(
          start: 0,
          top: 3,
          bottom: -4,
          width: _rule,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ],
    );

    final reduced = AppMotion.isReduced(context);
    return ExcludeSemantics(
      child: AnimatedOpacity(
        key: const Key('draftPieceLabel'),
        opacity: visible ? 1 : 0,
        duration: reduced ? Duration.zero : AppMotion.crossFade,
        curve: visible ? AppMotion.lineOut : AppMotion.lineIn,
        child: PaintShift(
          animation: animation ?? const AlwaysStoppedAnimation<double>(1),
          offset: (_) => Offset(directionalDx(start(), direction), 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: label,
          ),
        ),
      ),
    );
  }
}
