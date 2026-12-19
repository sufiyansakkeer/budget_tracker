import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../l10n/l10n.dart';

/// The two file formats an export can be made in.
enum DataFormat { csv, json }

/// A sheet offering the file formats for an export, each
/// explained in a sentence or two, that returns the one picked.
class DataFormatSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final Map<DataFormat, ({String title, String detail})> options;

  const DataFormatSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.options,
  });

  /// Asks which format to export in.
  static Future<DataFormat?> showExport(BuildContext context) =>
      AppBottomSheet.show<DataFormat>(
        context: context,
        builder: (context) {
          final l10n = context.l10n;
          return DataFormatSheet(
            title: l10n.exportTitle,
            subtitle: l10n.exportSubtitle,
            options: {
              DataFormat.csv: (
                title: l10n.exportCsvTitle,
                detail: l10n.exportCsvDetail,
              ),
              DataFormat.json: (
                title: l10n.exportJsonTitle,
                detail: l10n.exportJsonDetail,
              ),
            },
          );
        },
      );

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
          AppSheetHeader(title: title, subtitle: subtitle),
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
                for (final MapEntry(key: format, value: option)
                    in options.entries)
                  AppListRow(
                    key: Key('dataFormat_${format.name}'),
                    leading: IconTile(
                      icon: format == DataFormat.csv
                          ? Icons.table_chart_outlined
                          : Icons.data_object_rounded,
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
                    onTap: () => Navigator.of(context).pop(format),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
