import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import 'line_copy.dart';
import 'line_geometry.dart';
import 'platform_painter.dart';

/// Over only (spec §2.9): today's overspend cut into one piece per later
/// day, drawn at the strip's magnification (×10 by default) of the
/// platform's money scale, then the one sentence that says what each later
/// day gives up and what tomorrow is. On the last day there is no strip,
/// only [LineCopy.overNote].
class ShareStrip extends StatelessWidget {
  final StripGeometry strip;
  final LineCopy copy;

  const ShareStrip({super.key, required this.strip, required this.copy});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final width = strip.pieces * SharePiecesPainter.drawn(strip.pieceWidth);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              Semantics(
                image: true,
                label: copy.stripLabel,
                child: SizedBox(
                  width: width,
                  height: 12,
                  child: CustomPaint(
                    painter: SharePiecesPainter(
                      pieces: strip.pieces,
                      pieceWidth: strip.pieceWidth,
                      color: line.over,
                      ground: theme.scaffoldBackgroundColor,
                    ),
                  ),
                ),
              ),
              if (copy.stripMagnify != null) ...[
                const SizedBox(width: 8),
                ExcludeSemantics(
                  child: Text(
                    copy.stripMagnify!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 34 * 14),
            child: Text(
              copy.stripSentence!,
              semanticsLabel: CurrencyFormatter.speechLabel(
                copy.stripSentence!,
              ),
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The ×10 strip's pieces (spec §2.9): [pieces] pieces of [pieceWidth],
/// each at least [PlatformPainter.minVisible] wide as drawn, with a 1 dp cut
/// between them and rounded outer ends.
class SharePiecesPainter extends CustomPainter {
  final int pieces;
  final double pieceWidth;
  final Color color;
  final Color ground;

  const SharePiecesPainter({
    required this.pieces,
    required this.pieceWidth,
    required this.color,
    required this.ground,
  });

  /// The drawn width of one piece.
  static double drawn(double pieceWidth) =>
      math.max(pieceWidth, PlatformPainter.minVisible);

  @override
  void paint(Canvas canvas, Size size) {
    final w = drawn(pieceWidth);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    for (var i = 0; i < pieces; i++) {
      final last = i == pieces - 1;
      final r = Rect.fromLTWH(i * w, 0, last ? w : w - 1, size.height);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: i == 0 ? const Radius.circular(3) : Radius.zero,
          bottomLeft: i == 0 ? const Radius.circular(3) : Radius.zero,
          topRight: last ? const Radius.circular(3) : Radius.zero,
          bottomRight: last ? const Radius.circular(3) : Radius.zero,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SharePiecesPainter old) =>
      old.pieces != pieces ||
      old.pieceWidth != pieceWidth ||
      old.color != color ||
      old.ground != ground;
}
