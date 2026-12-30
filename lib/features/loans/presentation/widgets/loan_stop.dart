import 'package:flutter/material.dart';

/// One stop on a loan's line: its [mark] on a 4 dp line at the start, its
/// words beside it. [before] and [after] colour the line on each side of
/// the mark; null at the line's ends.
class LoanStop extends StatelessWidget {
  final Widget mark;
  final Color? before;
  final Color? after;
  final Widget child;

  /// From the stop's top to the mark's.
  final double markTop;

  const LoanStop({
    super.key,
    required this.mark,
    required this.before,
    required this.after,
    required this.child,
    this.markTop = 14,
  });

  static const double markSize = 24;

  /// The line's thickness, and the clear space around a mark.
  static const double thickness = 4;
  static const double gap = 4;

  /// Where the words start.
  static const double indent = 40;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _LinePainter(
      before: before,
      after: after,
      markTop: markTop,
      rtl: Directionality.of(context) == TextDirection.rtl,
    ),
    child: Stack(
      children: [
        PositionedDirectional(
          start: 0,
          top: markTop,
          child: ExcludeSemantics(child: mark),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: indent),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ],
    ),
  );
}

class _LinePainter extends CustomPainter {
  final Color? before;
  final Color? after;
  final double markTop;
  final bool rtl;

  const _LinePainter({
    required this.before,
    required this.after,
    required this.markTop,
    required this.rtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const half = LoanStop.thickness / 2;
    const middle = LoanStop.markSize / 2;
    final x = rtl ? size.width - middle : middle;
    void piece(double top, double bottom, Color? color) {
      if (color == null || bottom <= top) return;
      canvas.drawRect(
        Rect.fromLTRB(x - half, top, x + half, bottom),
        Paint()..color = color,
      );
    }

    piece(0, markTop - LoanStop.gap, before);
    piece(markTop + LoanStop.markSize + LoanStop.gap, size.height, after);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.before != before ||
      old.after != after ||
      old.markTop != markTop ||
      old.rtl != rtl;
}
