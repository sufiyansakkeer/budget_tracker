import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../currency/currency_formatter.dart';
import '../theme/line_tokens.dart';
import 'pressable.dart';
import '../../l10n/l10n.dart';

/// The app's one primary action, and every form's and sheet's Save
/// (UX-110). Wraps a [FilledButton]; the icon, when there is one, comes
/// before the label.
///
/// Presses in slightly when tapped. While [isLoading] the label fades out
/// and a spinner takes its place *without changing the button's size*, the
/// button keeps its primary colour so the action still looks intentional,
/// and it ignores taps so a double tap can't fire the action twice. After a
/// save, [isDone] shows a check mark and [doneLabel] the same way, until the
/// screen closes; the mark lands as the + button's does. Only a button with
/// nothing to do ([onPressed] null) greys out. Disabled buttons never run
/// the press animation.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isExpanded;

  /// Saved: a check mark and [doneLabel], still primary and inert.
  final bool isDone;
  final String? doneLabel;

  /// The key of the [FilledButton] itself, for finders that read it.
  final Key? buttonKey;

  /// How far the button shrinks while pressed
  /// ([AppMotion.buttonPressedScale], spec §5).
  final double pressedScale;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isExpanded = true,
    this.isDone = false,
    this.doneLabel,
    this.buttonKey,
    this.pressedScale = AppMotion.buttonPressedScale,
  });

  @override
  Widget build(BuildContext context) {
    final busy = isLoading || isDone;
    final enabled = onPressed != null && !busy;
    final duration = AppMotion.respectReducedMotion(context, AppMotion.fast);
    final shownIcon = isDone ? Icons.check_circle_rounded : icon;

    final button = FilledButton(
      key: buttonKey,
      onPressed: busy ? null : onPressed,
      style: busy
          ? FilledButton.styleFrom(
              // Busy keeps the action fill (spec §1.1 `action`).
              disabledBackgroundColor: context.line.action,
              disabledForegroundColor: context.line.onBrand,
            )
          : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedOpacity(
            opacity: isLoading ? 0 : 1,
            duration: duration,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (shownIcon != null) ...[
                  isDone
                      ? _LandingTick(
                          child: Icon(shownIcon, size: AppSizes.iconMd),
                        )
                      : Icon(shownIcon, size: AppSizes.iconMd),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    isDone ? doneLabel ?? L10n.current.coreSaved : label,
                    semanticsLabel: CurrencyFormatter.speechLabel(
                      isDone ? doneLabel ?? L10n.current.coreSaved : label,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: duration,
            switchInCurve: AppMotion.lineOut,
            switchOutCurve: AppMotion.lineIn,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: isLoading
                ? SizedBox(
                    key: const ValueKey('loading'),
                    width: AppSizes.iconMd,
                    height: AppSizes.iconMd,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.line.onBrand,
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('idle')),
          ),
        ],
      ),
    );

    final pressable = Pressable(
      enabled: enabled,
      pressedScale: pressedScale,
      child: button,
    );
    if (isExpanded) {
      return SizedBox(width: double.infinity, child: pressable);
    }
    return pressable;
  }
}

/// The done mark: it scales 0.6 → 1 and fades in over 160 ms on
/// [AppMotion.lineOut] as it appears (as the + button's tick), in its full
/// space from the start. Reduced motion: there at once.
class _LandingTick extends StatefulWidget {
  final Widget child;

  const _LandingTick({required this.child});

  @override
  State<_LandingTick> createState() => _LandingTickState();
}

class _LandingTickState extends State<_LandingTick>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade,
  );
  late final CurvedAnimation _in = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineOut,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.6,
    end: 1,
  ).animate(_in);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReduced(context)) {
      _c.value = 1;
    } else if (_c.isDismissed) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _in,
    child: ScaleTransition(scale: _scale, child: widget.child),
  );
}
