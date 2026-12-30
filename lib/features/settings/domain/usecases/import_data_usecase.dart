import '../entities/csv_import_preview.dart';
import '../entities/import_report.dart';
import '../entities/settings_failure.dart';
import '../services/import_service.dart';

/// Imports data from a CSV or JSON file and reports what it added,
/// updated and skipped.
class ImportDataUseCase {
  final ImportService importService;

  ImportDataUseCase({required this.importService});

  Future<SettingsResult<ImportReport>> call(
    String path, {
    required bool json,
  }) => _guard(
    () => json ? importService.importJson(path) : importService.importCsv(path),
  );

  /// Whether the picked file is a data file rather than a spreadsheet. A
  /// file that can't be read is not: [previewCsv] then says why.
  Future<bool> isDataFile(String path) async {
    try {
      return await importService.isDataFile(path);
    } catch (_) {
      return false;
    }
  }

  /// Reads and checks a spreadsheet without writing anything, for the
  /// preview.
  Future<SettingsResult<CsvImportPreview>> previewCsv(String path) =>
      _guard(() => importService.previewCsv(path));

  /// Writes a previewed spreadsheet, the rows that name no budget going
  /// into [targetBudgetId].
  Future<SettingsResult<ImportReport>> importPreview(
    CsvImportPreview preview, {
    String? targetBudgetId,
  }) => _guard(
    () => importService.importPreview(preview, targetBudgetId: targetBudgetId),
  );

  /// Takes an import's expenses back out.
  Future<SettingsResult<void>> undo(List<String> expenseIds) =>
      _guard(() => importService.undoImport(expenseIds));

  Future<SettingsResult<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return SettingsSuccess(await run());
    } on FormatException catch (e) {
      return SettingsError(
        SettingsFailure(
          type: SettingsErrorType.invalidData,
          message: e.message,
        ),
      );
    } catch (e) {
      return SettingsError(
        SettingsFailure(
          type: SettingsErrorType.importFailure,
          message: 'Failed to import data: ${e.toString()}',
        ),
      );
    }
  }
}
