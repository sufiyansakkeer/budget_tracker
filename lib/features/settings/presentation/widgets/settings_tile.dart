import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';

/// One settings row: a leading icon tile, a title, an optional [state]
/// line, optional supporting text, an optional current [value] and a
/// trailing widget (a chevron for rows that open a screen or a sheet).
///
/// Above 1.3× text the [value] moves under the words, so a long title
/// never has to share its line with it.
///
/// Every row in Settings has this anatomy. A destructive row (Restore)
/// takes the error colour for its icon and title.
class SettingsTile extends StatelessWidget {
  final IconData? icon;

  /// Replaces the icon tile, at the same size (the palette swatch).
  final Widget? leading;
  final String title;

  /// A line about where things stand ("Last backed up Thu 3 Dec"), in the
  /// text colour, above [subtitle].
  final String? state;
  final String? subtitle;

  /// The current choice, muted, before [trailing]: "₹ INR", "8:00 AM".
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Tints the icon and the title with the error colour.
  final bool destructive;

  /// When false the row is muted and cannot be tapped.
  final bool enabled;

  const SettingsTile({
    super.key,
    this.icon,
    this.leading,
    required this.title,
    this.state,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.enabled = true,
  }) : assert(icon != null || leading != null);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = !enabled
        ? scheme.onSurfaceVariant
        : destructive
        ? scheme.error
        // Blueprint: settings tiles are neutral (secondary ink at 15%).
        : scheme.onSurfaceVariant;
    final value = this.value;
    final valueUnder =
        value != null && MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final trailing = value == null || valueUnder
        ? this.trailing
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A long value gives way to the title, never the other way.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.32,
                ),
                child: Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
              if (this.trailing != null) ...[
                const SizedBox(width: AppSpacing.xs),
                this.trailing!,
              ],
            ],
          );
    return ListTile(
      enabled: enabled,
      onTap: onTap,
      leading:
          leading ??
          IconTile(icon: icon!, color: accent, size: AppSizes.avatarSm),
      title: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: destructive && enabled ? scheme.error : null,
        ),
      ),
      subtitle: state == null && subtitle == null && !valueUnder
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (state != null)
                  Text(
                    state!,
                    style: TextStyle(color: enabled ? scheme.onSurface : null),
                  ),
                if (subtitle != null) Text(subtitle!),
                if (valueUnder) Text(value),
              ],
            ),
      trailing: trailing,
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: AppSpacing.sm,
      shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusSm),
    );
  }
}
