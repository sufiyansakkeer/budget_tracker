import 'package:flutter/material.dart';

import '../../../../core/feedback/app_haptics.dart';
import 'settings_tile.dart';

/// A labelled settings switch: a reminder type, or Vibration.
class NotificationToggle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData icon;

  const NotificationToggle({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon = Icons.notifications_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: SettingsIcon(icon),
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      value: value,
      onChanged: (v) {
        AppHaptics.toggle(v);
        onChanged(v);
      },
    );
  }
}
