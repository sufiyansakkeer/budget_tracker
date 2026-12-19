import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../l10n/l10n.dart';

/// What Settings' Import or restore sheet offers. Settings acts on the
/// choice once the sheet has closed, so the next step (a file picker) never
/// opens on top of it.
enum DataChoice { import, restore }

/// The sheet of data coming in ([showIn]): import, or restore. Each row
/// acts at once and returns its [DataChoice].
class DataChoiceSheet extends StatelessWidget {
  final String title;
  final List<DataChoiceOption> options;

  const DataChoiceSheet({
    super.key,
    required this.title,
    required this.options,
  });

  /// Import data, or restore a backup (last, in red).
  static const inOptions = [
    DataChoiceOption(
      choice: DataChoice.import,
      key: Key('settingsSheetImport'),
      icon: Icons.download_rounded,
    ),
    DataChoiceOption(
      choice: DataChoice.restore,
      key: Key('settingsSheetRestore'),
      icon: Icons.settings_backup_restore_rounded,
    ),
  ];

  static Future<DataChoice?> showIn(BuildContext context) =>
      AppBottomSheet.show<DataChoice>(
        context: context,
        builder: (_) => DataChoiceSheet(
          title: context.l10n.settingsImportOrRestore,
          options: inOptions,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(title: title),
          Padding(
            // Lined up with the sheet's title; the sheet is the surface.
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: AppGroupedList(
              dividerIndent: AppSizes.avatarSm + AppSpacing.md,
              children: [
                for (final option in options)
                  AppListRow(
                    key: option.key,
                    leading: IconTile(
                      icon: option.icon,
                      color: scheme.onSurfaceVariant,
                      size: AppSizes.avatarSm,
                    ),
                    title: option.title,
                    subtitleWidget: Text(option.detail, style: muted),
                    semanticLabel: '${option.title}. ${option.detail}',
                    trailing: Icon(
                      Icons.chevron_right,
                      color: scheme.onSurfaceVariant,
                    ),
                    onTap: () => Navigator.of(context).pop(option.choice),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of a [DataChoiceSheet].
class DataChoiceOption {
  final DataChoice choice;
  final Key key;
  final IconData icon;

  const DataChoiceOption({
    required this.choice,
    required this.key,
    required this.icon,
  });

  /// The row's title and the sentence under it, in the app's language.
  String get title => switch (choice) {
    DataChoice.import => L10n.current.settingsImportData,
    DataChoice.restore => L10n.current.restoreFromBackup,
  };

  String get detail => switch (choice) {
    DataChoice.import => L10n.current.settingsImportDataDetail,
    DataChoice.restore => L10n.current.restoreFromBackupDetail,
  };
}
