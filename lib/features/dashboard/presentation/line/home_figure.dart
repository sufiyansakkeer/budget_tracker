import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';

/// A figure set as Home sets today's ("₹800.03 a day"): the symbol at half
/// size and raised, the whole units large, the paise small and muted, then
/// the word. For a figure that isn't today's answer ([later]: a budget that
/// hasn't started) the digits are muted too. Drawn only; the caller says it
/// (the figure sits inside a button or beside a spoken line).
class HomeFigure extends StatelessWidget {
  /// The formatted amount, "₹800.03".
  final String figure;

  /// "today", "a day".
  final String word;

  /// Not today's answer: muted digits.
  final bool later;

  /// The digits' size before text scaling (Home's is 48).
  final double size;

  /// Puts [word] on a line of its own when the two don't fit on one,
  /// instead of shrinking the digits: for longer words than "today".
  final bool wraps;

  const HomeFigure({
    super.key,
    required this.figure,
    required this.word,
    this.later = false,
    this.size = 48,
    this.wraps = false,
  });

  /// The prefix, whole part, fraction (with its point) and suffix.
  static (String, String, String, String) parts(String figure) {
    final first = figure.indexOf(RegExp(r'\d'));
    final last = figure.lastIndexOf(RegExp(r'\d'));
    if (first < 0) return ('', figure, '', '');
    final prefix = figure.substring(0, first).trim();
    final number = figure.substring(first, last + 1);
    final suffix = figure.substring(last + 1).trim();
    final dot = number.lastIndexOf('.');
    return dot < 0
        ? (prefix, number, '', suffix)
        : (prefix, number.substring(0, dot), number.substring(dot), suffix);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = later ? muted : theme.colorScheme.onSurface;
    final scaler = MediaQuery.textScalerOf(context);
    final px = math.min(scaler.scale(size), size * 76 / 48);
    final base = AppTypography.figureAt(type.figure, size: px).copyWith(
      color: ink,
      letterSpacing: px * (theme.brightness == Brightness.dark ? -0.02 : -0.03),
    );
    final cur = AppTypography.figureAt(
      type.figure,
      size: px * 0.5,
      weight: FontWeight.w700,
    ).copyWith(color: ink, letterSpacing: 0);
    final paise = AppTypography.figureAt(
      type.figure,
      size: px * 0.42,
      weight: FontWeight.w700,
    ).copyWith(color: muted, letterSpacing: -0.01 * px * 0.42);
    final (prefix, whole, fraction, suffix) = parts(figure);
    final digits = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            if (prefix.isNotEmpty)
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Transform.translate(
                  offset: Offset(0, -px * 0.27),
                  child: Padding(
                    padding: EdgeInsets.only(right: px * 0.03),
                    child: Text(
                      prefix,
                      style: cur,
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                ),
              ),
            TextSpan(text: whole, style: base),
            if (fraction.isNotEmpty) TextSpan(text: fraction, style: paise),
            if (suffix.isNotEmpty) TextSpan(text: ' $suffix', style: paise),
          ],
        ),
        // An amount reads left to right in every language: the
        // sign stays before the digits.
        textDirection: TextDirection.ltr,
        softWrap: false,
        maxLines: 1,
        textScaler: TextScaler.noScaling,
      ),
    );
    final words = Text(word, style: LineType.word.copyWith(color: muted));
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(child: digits),
        const SizedBox(width: 8),
        words,
      ],
    );
    if (!wraps) return ExcludeSemantics(child: row);
    double width(String text, TextStyle style, TextScaler scaler) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final needs =
        width(figure, base, TextScaler.noScaling) +
        8 +
        width(
          word,
          DefaultTextStyle.of(context).style.merge(words.style),
          scaler,
        );
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) => needs <= box.maxWidth
            ? row
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [digits, words],
              ),
      ),
    );
  }
}
