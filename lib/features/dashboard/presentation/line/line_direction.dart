import 'package:flutter/widgets.dart';

/// Home's lines and bars run from the start of the reading direction, as
/// Material's LinearProgressIndicator does: left to right in English,
/// right to left in Arabic, where what is spent fills from the right.
///
/// The painters keep their left-to-right geometry and paint through
/// [paintInDirection], which mirrors the canvas for [TextDirection.rtl].
/// Text is never painted mirrored: a painter that draws words lays them
/// out unmirrored at [mirrorX] instead. Widgets placed over a line use
/// `PositionedDirectional` with the same left-to-right numbers as start.
void paintInDirection(
  Canvas canvas,
  Size size,
  TextDirection direction,
  VoidCallback paint,
) {
  if (direction == TextDirection.ltr) {
    paint();
    return;
  }
  canvas.save();
  canvas.translate(size.width, 0);
  canvas.scale(-1, 1);
  paint();
  canvas.restore();
}

/// [x] (measured from the left in left-to-right geometry) on a canvas
/// [width] wide, where it is drawn in [direction].
double mirrorX(double x, double width, TextDirection direction) =>
    direction == TextDirection.ltr ? x : width - x;

/// A horizontal shift of [dx] in left-to-right geometry, in [direction].
double directionalDx(double dx, TextDirection direction) =>
    direction == TextDirection.ltr ? dx : -dx;
