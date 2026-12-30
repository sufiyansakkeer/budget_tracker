import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/platform/system_ui_session.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/settings_failure.dart';
import '../../domain/services/backup_service.dart';
import '../../domain/usecases/restore_data_usecase.dart';
import 'restore_backup_sheet.dart';
import 'restore_refused_dialog.dart';
import '../../../../l10n/l10n.dart';

/// Restore's first half, shared by Settings, Home and onboarding's
/// Welcome: pick a backup, set it beside what this phone holds, and ask
/// before anything is replaced.
abstract final class RestoreBackupFlow {
  /// The picked backup's path once the person chose Restore, or null. A
  /// file that isn't a usable backup is refused before the question, in a
  /// dialog that waits ([RestoreRefusedDialog]).
  ///
  /// [backUp] offers "Back up this phone first" when the restore would lose
  /// something; [lastBackupAt] is when a backup of this phone last reached
  /// the person, so a recent one leaves the caution out.
  static Future<String?> pickAndConfirm(
    BuildContext context, {
    required Future<SettingsResult<RestorePreview>> Function(String path)
    preview,
    RestoreBackUp? backUp,
    DateTime? lastBackupAt,
    @visibleForTesting Future<String?> Function()? pickFile,
    @visibleForTesting DateTime Function() clock = DateTime.now,
  }) async {
    final path = await (pickFile ?? _pickBackup)();
    if (path == null || !context.mounted) return null;
    final result = await preview(path);
    if (!context.mounted) return null;
    switch (result) {
      case SettingsError(:final failure):
        await RestoreRefusedDialog.show(context, failure);
        return null;
      case SettingsSuccess(data: final comparison):
        final confirmed = await RestoreBackupSheet.show(
          context,
          preview: comparison,
          backUp: backUp,
          lastBackupAt: lastBackupAt,
          clock: clock,
        );
        return confirmed ? path : null;
    }
  }

  /// The whole restore in one sheet: pick a backup, compare, and run
  /// [restore] in the sheet that asked, which shows its steps and ends
  /// there ([RestoreBackupSheet.run]). "Choose the file again" after a
  /// failure picks again. A file that isn't a usable backup is refused
  /// first, as in [pickAndConfirm].
  static Future<RestoreSheetOutcome> pickAndRestore(
    BuildContext context, {
    required Future<SettingsResult<RestorePreview>> Function(String path)
    preview,
    required Future<SettingsResult<RestoredData>> Function(
      String path,
      void Function(RestoreStage stage) onStage,
    )
    restore,
    RestoreBackUp? backUp,
    DateTime? lastBackupAt,
    @visibleForTesting Future<String?> Function()? pickFile,
    @visibleForTesting DateTime Function() clock = DateTime.now,
  }) async {
    while (true) {
      final path = await (pickFile ?? _pickBackup)();
      if (path == null || !context.mounted) {
        return RestoreSheetOutcome.cancelled;
      }
      final result = await preview(path);
      if (!context.mounted) return RestoreSheetOutcome.cancelled;
      switch (result) {
        case SettingsError(:final failure):
          await RestoreRefusedDialog.show(context, failure);
          return RestoreSheetOutcome.cancelled;
        case SettingsSuccess(data: final comparison):
          final outcome = await RestoreBackupSheet.run(
            context,
            preview: comparison,
            restore: (onStage) => restore(path, onStage),
            backUp: backUp,
            lastBackupAt: lastBackupAt,
            clock: clock,
          );
          if (outcome != RestoreSheetOutcome.chooseAgain) return outcome;
      }
    }
  }

  /// Restore's second half: a modal that holds the whole app until [done]
  /// completes, so nothing is edited while every table is replaced. Back
  /// and the barrier do nothing.
  static Future<void> showProgressUntil(
    BuildContext context,
    Future<Object?> done,
  ) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    var open = true;
    AppDialog.show<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _RestoringDialog(),
    ).whenComplete(() => open = false);
    try {
      await done;
    } catch (e) {
      // The bloc closed first: nothing more will arrive, so stop waiting.
      debugPrint('[error] Waiting for the restore to finish: $e');
    } finally {
      if (open && navigator.mounted) navigator.pop();
    }
  }

  static Future<String?> _pickBackup() async {
    // The picker takes the foreground; the session keeps the app lock from
    // treating it as leaving the app.
    //
    // Any file can be picked. Android filters by the type stored with the
    // file, not its name, and a backup sent from another phone is often
    // stored as text or as unknown data, so asking for JSON hides it. What
    // the file holds decides instead ([RestoreRefusedDialog]).
    final result = await SystemUiSession.run(
      () => FilePicker.platform.pickFiles(withData: false),
    );
    return result?.files.single.path;
  }
}

class _RestoringDialog extends StatelessWidget {
  const _RestoringDialog();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        key: const Key('restoreProgressDialog'),
        content: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              const SizedBox.square(
                dimension: AppSizes.iconMd,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(context.l10n.restoreProgress)),
            ],
          ),
        ),
      ),
    );
  }
}
