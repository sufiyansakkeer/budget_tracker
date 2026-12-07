import 'package:flutter/material.dart';

import '../../../../core/biometric/biometric_gate_screen.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/constants/app_motion.dart';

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

  const BiometricTile({
    super.key,
    required this.enabled,
    this.isBusy = false,
    this.message,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The description stays; a status or failure is a line of its own,
    // announced when it appears.
    final note = isBusy ? 'Authenticating...' : message;

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('App lock', style: theme.textTheme.titleSmall),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Said as it works: a quick trip away inside the grace period
          // doesn't lock.
          Text(
            'Fingerprint, face or screen lock. Locks after '
            '${BiometricGateScreen.lockGracePeriod.inSeconds} seconds away.',
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  note,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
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
                width: AppSizes.avatarSm,
                height: AppSizes.avatarSm,
                child: Center(
                  child: SizedBox(
                    width: AppSizes.iconMd,
                    height: AppSizes.iconMd,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            : IconTile(
                key: const ValueKey('idle'),
                icon: Icons.fingerprint,
                color: theme.colorScheme.onSurfaceVariant,
                size: AppSizes.avatarSm,
              ),
      ),
      value: enabled,
      onChanged: isBusy ? null : onChanged,
    );
  }
}
