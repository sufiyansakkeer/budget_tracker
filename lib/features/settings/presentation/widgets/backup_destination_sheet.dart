import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../../../../l10n/l10n.dart';

/// Asks where a new backup goes: saved to a folder on this device, or
/// shared to another app. Returns the choice, or null when dismissed.
///
/// A backup has to leave the app to be any use: the app's own storage is
/// invisible to the system file picker Restore opens, and an uninstall
/// removes it.
class BackupDestinationSheet extends StatelessWidget {
  const BackupDestinationSheet({super.key});

  static Future<FileDestination?> show(BuildContext context) =>
      AppBottomSheet.show<FileDestination>(
        context: context,
        builder: (_) => const BackupDestinationSheet(),
      );

  static List<
    ({FileDestination destination, IconData icon, String title, String detail})
  >
  get _options => [
    (
      destination: FileDestination.device,
      icon: Icons.save_alt_rounded,
      title: L10n.current.backupToDevice,
      detail: L10n.current.backupToDeviceDetail,
    ),
    (
      destination: FileDestination.share,
      icon: Icons.ios_share_rounded,
      title: L10n.current.backupShare,
      detail: L10n.current.backupShareDetail,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: context.l10n.settingsBackUp,
            subtitle: context.l10n.backupSheetSubtitle,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: AppGroupedList(
              dividerIndent: AppSizes.avatarSm + AppSpacing.md,
              children: [
                for (final option in _options)
                  AppListRow(
                    key: Key('backupTo_${option.destination.name}'),
                    leading: IconTile(
                      icon: option.icon,
                      color: theme.colorScheme.primary,
                      size: AppSizes.avatarSm,
                    ),
                    title: option.title,
                    subtitleWidget: Text(option.detail, style: muted),
                    semanticLabel: '${option.title}. ${option.detail}',
                    trailing: Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    onTap: () => Navigator.of(context).pop(option.destination),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
