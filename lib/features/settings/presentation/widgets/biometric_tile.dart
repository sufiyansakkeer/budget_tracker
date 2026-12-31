import 'package:flutter/material.dart';

import '../../../../core/biometric/biometric_gate_screen.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/platform/phone_settings.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/line_outline_button.dart';
import 'settings_tile.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../l10n/l10n.dart';

/// The App lock switch: the device's fingerprint, face or screen lock.
///
/// This widget is a pure view driven by the BLoC. It does NOT perform
/// authentication or availability checks itself — it only reflects the state
/// provided from the outside and dispatches a change request upward.
class BiometricTile extends StatelessWidget {
  final bool enabled;
  final bool isBusy;
  final String? message;
  final ValueChanged<bool> onChanged;

  /// The phone has no screen lock: the description says so, the switch
  /// rests, and this opens the phone's settings to set one up.
  final VoidCallback? onSetUpLock;

  const BiometricTile({
    super.key,
    required this.enabled,
    this.isBusy = false,
    this.message,
    required this.onChanged,
    this.onSetUpLock,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A failure, or the way out when there is no screen lock, is a line of
    // its own under the description, announced when it appears.
    final noLock = onSetUpLock != null && !enabled;
    final l10n = context.l10n;
    final note = noLock
        ? PhoneSettings.screenLockHint
        : isBusy
        ? null
        : message;
    final ink = TextStyle(color: theme.colorScheme.onSurface);

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.settingsAppLock, style: theme.textTheme.titleSmall),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Said as it works: a quick trip away inside the grace period
          // doesn't lock. "Authenticating…" takes its place while the phone
          // asks; the description stays laid out under it, so nothing moves.
          Stack(
            children: [
              ExcludeSemantics(
                excluding: isBusy,
                child: AnimatedOpacity(
                  opacity: isBusy ? 0 : 1,
                  duration: AppMotion.respectReducedMotion(
                    context,
                    AppMotion.crossFade,
                  ),
                  curve: isBusy
                      ? const Interval(0, 0.4)
                      : const Interval(0.4, 1),
                  child: Text(
                    noLock
                        ? l10n.settingsAppLockNoLock
                        : l10n.settingsAppLockSub(
                            BiometricGateScreen.lockGracePeriod.inSeconds,
                          ),
                  ),
                ),
              ),
              AppFadeSwap(
                alignment: AlignmentDirectional.topStart,
                child: isBusy
                    ? Semantics(
                        key: const ValueKey('authenticating'),
                        liveRegion: true,
                        child: Text(l10n.settingsAuthenticating, style: ink),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          AppAnimatedSize(
            duration: AppMotion.standard,
            alignment: AlignmentDirectional.topStart,
            child: AppFadeSwap(
              alignment: AlignmentDirectional.topStart,
              child: note == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(note),
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(note, style: ink),
                      ),
                    ),
            ),
          ),
          if (noLock)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: LineOutlineButton(
                key: const Key('setUpScreenLock'),
                label: PhoneSettings.screenLockLabel,
                onPressed: onSetUpLock,
              ),
            ),
        ],
      ),
      secondary: AnimatedSwitcher(
        duration: AppMotion.respectReducedMotion(context, AppMotion.fast),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: isBusy
            ? const SizedBox(
                key: ValueKey('busy'),
                width: SettingsIcon.width,
                height: SettingsIcon.width,
                child: Center(
                  child: SizedBox(
                    width: AppSizes.iconMd,
                    height: AppSizes.iconMd,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            : const SettingsIcon(Icons.fingerprint, key: ValueKey('idle')),
      ),
      value: enabled,
      onChanged: isBusy || noLock
          ? null
          : (v) {
              AppHaptics.toggle(v);
              onChanged(v);
            },
    );
  }
}
