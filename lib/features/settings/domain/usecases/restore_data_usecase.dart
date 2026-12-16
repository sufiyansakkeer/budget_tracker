import 'package:flutter/foundation.dart';

import '../entities/settings_failure.dart';
import '../services/backup_service.dart';

/// What a finished restore left on this phone.
class RestoredData {
  /// The backup that was restored.
  final BackupMetadata backup;

  /// This phone's records counted again after the write; null when the
  /// count couldn't be read (the restore itself still happened).
  final BackupSummary? phone;

  const RestoredData({required this.backup, this.phone});
}

/// Restores the database from a backup file.
class RestoreDataUseCase {
  final BackupService backupService;

  RestoreDataUseCase({required this.backupService});

  Future<SettingsResult<String>> call(String path) => _guard(() async {
    final metadata = await backupService.restore(path);
    return 'Restored backup from ${metadata.createdAt.toIso8601String()} '
        '(schema v${metadata.schemaVersion}).';
  });

  /// [call], saying each [RestoreStage] as it starts, then counting what
  /// this phone holds once the backup is written.
  Future<SettingsResult<RestoredData>> restoreInStages(
    String path, {
    required void Function(RestoreStage stage) onStage,
  }) => _guard(() async {
    final metadata = await backupService.restore(path, onStage: onStage);
    BackupSummary? phone;
    try {
      phone = await backupService.phoneSummary();
    } catch (e) {
      debugPrint('[error] Counting the restored records: $e');
    }
    return RestoredData(backup: metadata, phone: phone);
  });

  /// What the backup at [path] holds beside what this phone holds, without
  /// restoring it, so the confirmation can compare them. Fails as [call]
  /// would, before anything is asked.
  Future<SettingsResult<RestorePreview>> preview(String path) =>
      _guard(() => backupService.preview(path));

  Future<SettingsResult<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return SettingsSuccess(await run());
    } on NewerBackupException catch (e) {
      return SettingsError(
        SettingsFailure(
          type: SettingsErrorType.unsupportedSchema,
          message: e.message,
        ),
      );
    } on WrongFileKindException catch (e) {
      return SettingsError(
        SettingsFailure(
          type: SettingsErrorType.wrongFileKind,
          message: e.message,
        ),
      );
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
          type: SettingsErrorType.restoreFailure,
          message: 'Failed to restore backup: ${e.toString()}',
        ),
      );
    }
  }
}
