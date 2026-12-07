import 'package:flutter/widgets.dart';

import '../constants/app_motion.dart';

/// Shows or swaps a part of a form with opacity only (spec §5: transform
/// and opacity, never size).
///
/// The space is reserved first: an arriving part takes its full height at
/// once and fades in over it; a leaving part fades out in its own space,
/// which closes when the fade ends. Nothing below slides with a growing
/// height. Give each state of [child] its own [Key] (or a different widget
/// type) so a change is seen as a swap; an update to the same child just
/// rebuilds in place.
///
/// Under reduced motion the parts swap at once.
class AppFadeSwap extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  const AppFadeSwap({
    super.key,
    required this.child,
    this.duration = AppMotion.crossFade,
    this.alignment = Alignment.topCenter,
  });

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isReduced(context) || duration == Duration.zero) {
      return child;
    }
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppMotion.lineOut,
      switchOutCurve: AppMotion.lineIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      // Passthrough: each part gets the width it would have had alone.
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        fit: StackFit.passthrough,
        children: [...previous, ?current],
      ),
      child: child,
    );
  }
}
