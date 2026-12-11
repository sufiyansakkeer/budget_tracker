import 'dart:ui' show Brightness;

import 'package:flutter/widgets.dart';

import 'splash_timeline.dart';
import 'splash_wheel.dart';

/// The launch frame's mark on its own: the 160 logical-pixel disc with
/// today's share out, as the native launch screen and the splash's still
/// frame draw it, without the launch page behind it.
///
/// Its colours follow [brightness] (the screen it sits on), using the
/// launch colours for that brightness. Decorative: it adds no semantics.
class SplashMark extends StatelessWidget {
  final Brightness brightness;

  const SplashMark({super.key, required this.brightness});

  /// The mark's side, the launch frame's disc.
  static const double size = SplashWheel.disc;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size.square(size),
        painter: SplashPainter(
          frame: const SplashFrame.still(),
          colors: SplashColors.of(brightness),
          page: false,
        ),
      ),
    );
  }
}
