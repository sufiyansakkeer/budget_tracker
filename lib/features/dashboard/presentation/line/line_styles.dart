import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';

/// The type on Home's line (spec §1.3, §2.3, §2.4, §2.10).
class LineStyles {
  final TextStyle thenTitle;
  final TextStyle sub;
  final TextStyle label;
  final TextStyle endTitle;
  final TextStyle date;
  final TextStyle bracketFigure;
  final TextStyle bracketWords;
  final TextStyle overFigure;
  final TextStyle overWords;
  final TextStyle listDate;
  final TextStyle listText;
  final Color ink;
  final Color muted;
  final Color ground;

  const LineStyles._({
    required this.thenTitle,
    required this.sub,
    required this.label,
    required this.endTitle,
    required this.date,
    required this.bracketFigure,
    required this.bracketWords,
    required this.overFigure,
    required this.overWords,
    required this.listDate,
    required this.listText,
    required this.ink,
    required this.muted,
    required this.ground,
  });

  /// Home's map (spec §3.1): the words start under the bracket's start,
  /// so the figure in them is the over figure's size (22), in ink.
  LineStyles get forMap => LineStyles._(
    thenTitle: thenTitle,
    sub: sub,
    label: label,
    endTitle: endTitle,
    date: date,
    bracketFigure: overFigure.copyWith(color: ink),
    bracketWords: bracketWords,
    overFigure: overFigure,
    overWords: overWords,
    listDate: listDate,
    listText: listText,
    ink: ink,
    muted: muted,
    ground: ground,
  );

  factory LineStyles.of(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final label = type.lineLabel.copyWith(color: ink, height: 1.25);
    final bold = AppTypography.figureAt(label, weight: FontWeight.w700);
    final words = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      height: 1.2,
      color: ink,
    );
    return LineStyles._(
      thenTitle: bold,
      sub: type.lineSub.copyWith(color: muted, height: 1.25),
      label: label,
      endTitle: AppTypography.figureAt(bold, size: 13),
      date: bold.copyWith(height: 1.3),
      bracketFigure: type.bracketFigure.copyWith(
        color: ink,
        letterSpacing: -0.52,
      ),
      bracketWords: words,
      overFigure: type.figureMini.copyWith(color: context.line.over),
      overWords: words.copyWith(fontSize: 15),
      listDate: bold.copyWith(height: 1.35),
      listText: type.lineSub.copyWith(
        color: muted,
        height: 1.35,
        fontWeight: FontWeight.w400,
        fontVariations: AppTypography.axes(weight: 400, size: 13),
      ),
      ink: ink,
      muted: muted,
      ground: theme.scaffoldBackgroundColor,
    );
  }
}

/// Measures text the way a [Text] widget lays it out.
class LineMeasure {
  final TextScaler scaler;
  final TextDirection direction;

  /// The ambient text style a [Text] merges its own style into.
  final TextStyle base;

  const LineMeasure(this.scaler, this.direction, this.base);

  /// [style] as a [Text] widget would draw it.
  TextStyle resolve(TextStyle style) => base.merge(style);

  Size text(String s, TextStyle style, {double maxWidth = double.infinity}) {
    final painter = TextPainter(
      text: TextSpan(text: s, style: resolve(style)),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth);
    final size = painter.size;
    painter.dispose();
    return size;
  }

  /// Two lines stacked: a title over a sub-label.
  Size pair(String a, TextStyle sa, String? b, TextStyle sb) {
    final top = text(a, sa);
    final bottom = b == null ? Size.zero : text(b, sb);
    return Size(math.max(top.width, bottom.width), top.height + bottom.height);
  }
}

/// [children] read in the order given, each its own semantics node: the
/// reading order matches the visual order even where geometry alone would
/// interleave neighbours (spec §6). Spacers are left as they are.
List<Widget> inReadingOrder(List<Widget> children) {
  var i = 0;
  return [
    for (final child in children)
      if (child is SizedBox && child.child == null)
        child
      else
        Semantics(
          container: true,
          explicitChildNodes: true,
          sortKey: OrdinalSortKey((i++).toDouble()),
          child: child,
        ),
  ];
}
