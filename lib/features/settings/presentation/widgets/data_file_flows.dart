import 'package:flutter/widgets.dart';

import '../../../../core/files/file_delivery_service.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import 'backup_destination_sheet.dart';
import 'data_format_sheet.dart';

/// The Back up and Export flows, shared by Settings and Plan's Tools tab so
/// both ask the same questions and send the same events.
abstract final class DataFileFlows {
  /// Asks where the backup goes, then backs up. [context] is the tapped
  /// row's: the share sheet points at it on iPad.
  static Future<void> backUp(BuildContext context, SettingsBloc bloc) async {
    final destination = await BackupDestinationSheet.show(context);
    if (destination == null) return;
    bloc.add(
      SettingsBackupEvent(
        destination,
        shareOrigin: destination == FileDestination.share && context.mounted
            ? FileDeliveryService.originOf(context)
            : null,
      ),
    );
  }

  /// Asks for a format, then exports. [context] is the tapped row's: the
  /// share sheet points at it on iPad.
  static Future<void> export(BuildContext context, SettingsBloc bloc) async {
    final format = await DataFormatSheet.showExport(context);
    if (format == null) return;
    _export(
      bloc,
      format,
      context.mounted ? FileDeliveryService.originOf(context) : null,
    );
  }

  /// Exports in a [format] already picked (Settings' Back up or export
  /// sheet). [context] is the tapped row's: the share sheet points at it
  /// on iPad.
  static void exportAs(
    BuildContext context,
    SettingsBloc bloc,
    DataFormat format,
  ) => _export(
    bloc,
    format,
    context.mounted ? FileDeliveryService.originOf(context) : null,
  );

  static void _export(SettingsBloc bloc, DataFormat format, Rect? origin) =>
      bloc.add(
        SettingsExportEvent(csv: format == DataFormat.csv, shareOrigin: origin),
      );
}
