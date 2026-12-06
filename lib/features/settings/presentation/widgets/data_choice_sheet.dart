import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_list.dart';

/// What Settings' two data sheets offer. Settings acts on the choice once
/// the sheet has closed, so the next step (where to save, a file picker,
/// the share sheet) never opens on top of it.
enum DataChoice { backUp, exportCsv, exportJson, import, restore }

/// A sheet of data jobs split by direction: copies going out ([showOut])
/// or data coming in ([showIn]). Each row acts at once and returns its
/// [DataChoice].
class DataChoiceSheet extends StatelessWidget {
  final String title;
  final List<DataChoiceOption> options;

  const DataChoiceSheet({
    super.key,
    required this.title,
    required this.options,
  });

  /// Back up, or export the expenses as a spreadsheet or a data file.
  static const outOptions = [
    DataChoiceOption(
      choice: DataChoice.backUp,
      key: Key('settingsSheetBackUp'),
      icon: Icons.cloud_upload_outlined,
      title: 'Back up',
      detail:
          'Everything: budgets, expenses, bills and settings. Can be restored.',
    ),
    DataChoiceOption(
      choice: DataChoice.exportCsv,
      key: Key('settingsSheetExportCsv'),
      icon: Icons.table_chart_outlined,
      title: 'Export a spreadsheet (CSV)',
      detail: "Your expenses, for Excel or Google Sheets. Can't be restored.",
    ),
    DataChoiceOption(
      choice: DataChoice.exportJson,
      key: Key('settingsSheetExportJson'),
      icon: Icons.data_object_rounded,
      title: 'Export a data file (JSON)',
      detail: "Your expenses, for another app. Can't be restored.",
    ),
  ];

  /// Import expenses, or restore a backup (last, in red).
  static const inOptions = [
    DataChoiceOption(
      choice: DataChoice.import,
      key: Key('settingsSheetImport'),
      icon: Icons.download_rounded,
      title: 'Import expenses',
      detail:
          'From a spreadsheet (CSV) or data file (JSON). Adds to what is '
          'here.',
    ),
    DataChoiceOption(
      choice: DataChoice.restore,
      key: Key('settingsSheetRestore'),
      icon: Icons.settings_backup_restore_rounded,
      title: 'Restore from backup',
      detail: 'Replaces everything on this phone. You see what is in it first.',
      destructive: true,
    ),
  ];

  static Future<DataChoice?> showOut(BuildContext context) =>
      AppBottomSheet.show<DataChoice>(
        context: context,
        builder: (_) => const DataChoiceSheet(
          title: 'Back up or export',
          options: outOptions,
        ),
      );

  static Future<DataChoice?> showIn(BuildContext context) =>
      AppBottomSheet.show<DataChoice>(
        context: context,
        builder: (_) => const DataChoiceSheet(
          title: 'Import or restore',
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
          AppSheetHeader(
            title: title,
            trailing: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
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
                      color: option.destructive
                          ? scheme.error
                          : scheme.onSurfaceVariant,
                      size: AppSizes.avatarSm,
                    ),
                    title: option.title,
                    titleColor: option.destructive ? scheme.error : null,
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
  final String title;
  final String detail;

  /// Restore: red, because it replaces what is on the phone.
  final bool destructive;

  const DataChoiceOption({
    required this.choice,
    required this.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.destructive = false,
  });
}
