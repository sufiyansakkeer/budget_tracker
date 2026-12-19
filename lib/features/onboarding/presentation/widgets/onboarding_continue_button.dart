import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/l10n.dart';

/// Primary onboarding action: the app's [PrimaryButton], so it looks and
/// behaves like every other Save (primary while busy, with a spinner).
///
/// [blocked] (the spec, `design-artifacts/onboarding/HANDOVER.md` §2.0
/// and 5a): the screen can't go on yet, but the button stays tappable so
/// the tap can explain why. It takes the theme's disabled pair for filled
/// buttons (fill `onSurface` at 12 %, label `onSurface` at 50 %), has no
/// press scale, calls [onBlockedTap] instead of [onPressed], and says
/// [blockedReason] as its hint. It is never `onPressed: null`.
class OnboardingContinueButton extends StatelessWidget {
  /// The key of the [FilledButton] itself, for finders that read it.
  final Key? buttonKey;

  /// The words; "Continue" when null.
  final String? label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  /// Looks inactive but stays tappable; see the class comment.
  final bool blocked;

  /// Runs on a tap while [blocked]: show the reason and nudge the field.
  final VoidCallback? onBlockedTap;

  /// Why it is blocked, said as the button's hint while [blocked].
  final String? blockedReason;

  const OnboardingContinueButton({
    super.key,
    this.buttonKey,
    this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.blocked = false,
    this.onBlockedTap,
    this.blockedReason,
  });

  /// A tap while blocked: the reject haptic, then the reason.
  void _blockedTap() {
    AppHaptics.reject();
    onBlockedTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shownBlocked = blocked && !isLoading;
    var data = theme;
    if (shownBlocked) {
      final ink = theme.colorScheme.onSurface;
      final base = theme.filledButtonTheme.style ?? const ButtonStyle();
      // The theme's own disabled look, on a button that still takes taps.
      data = theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: base.copyWith(
            backgroundColor: WidgetStatePropertyAll(
              ink.withValues(alpha: 0.12),
            ),
            foregroundColor: WidgetStatePropertyAll(ink.withValues(alpha: 0.5)),
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ),
      );
    }
    // One tree shape blocked or not, so the button keeps its focus and
    // state when an amount makes it usable.
    return MergeSemantics(
      child: Semantics(
        hint: shownBlocked ? blockedReason : null,
        child: Theme(
          data: data,
          child: PrimaryButton(
            buttonKey: buttonKey,
            label: label ?? context.l10n.commonContinue,
            icon: icon,
            onPressed: shownBlocked ? _blockedTap : onPressed,
            isLoading: isLoading,
            pressedScale: shownBlocked ? 1 : AppMotion.buttonPressedScale,
          ),
        ),
      ),
    );
  }
}
