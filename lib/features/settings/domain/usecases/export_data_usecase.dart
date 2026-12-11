import 'dart:ui' show Rect;

import '../../../../core/files/file_delivery_service.dart';
import '../entities/settings_failure.dart';
import '../services/export_service.dart';

/// Exports application data (CSV or JSON) and opens the share sheet. The
/// result is what the share sheet did with the file, reported as it is.
class ExportDataUseCase {
  final ExportService exportService;

  ExportDataUseCase({required this.exportService});

  /// [shareOrigin] anchors the share sheet (see [ExportService]).
  Future<SettingsResult<FileDeliveryOutcome>> call({
    bool csv = true,
    Rect? shareOrigin,
  }) async {
    try {
      final result = csv
          ? await exportService.exportCsv(shareOrigin: shareOrigin)
          : await exportService.exportJson(shareOrigin: shareOrigin);
      return SettingsSuccess(result.outcome);
    } catch (e) {
      return SettingsError(
        SettingsFailure(
          type: SettingsErrorType.exportFailure,
          message: 'Failed to export data: ${e.toString()}',
        ),
      );
    }
  }
}
