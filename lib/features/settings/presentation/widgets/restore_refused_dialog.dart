import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/build_flags.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/user_facing_error.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../app_update/presentation/bloc/app_update_bloc.dart';
import '../../../app_update/presentation/bloc/app_update_event.dart';
import '../../../app_update/presentation/bloc/app_update_state.dart';
import '../../../app_update/presentation/widgets/update_dialog_service.dart';
import '../../domain/entities/settings_failure.dart';
import '../../../../l10n/l10n.dart';

/// Why a picked file can't be restored, in a dialog that waits to be read.
///
/// A backup from a newer Monivo says the app is out of date, not the file,
/// and offers "Update Monivo" (ink) beside "Not now", which has the focus.
/// An export picked by mistake and a damaged file keep their own words.
abstract final class RestoreRefusedDialog {
  static String get nothingChanged => L10n.current.restoreNothingWasChanged;
  static String get newerTitle => L10n.current.restoreRefusedNewerTitle;

  /// [onUpdate] runs Update Monivo; by default the update check Settings
  /// already has.
  static Future<void> show(
    BuildContext context,
    SettingsFailure failure, {
    VoidCallback? onUpdate,
  }) {
    final l10n = L10n.current;
    final newer = failure.type == SettingsErrorType.unsupportedSchema;
    final (title, words) = switch (failure.type) {
      SettingsErrorType.unsupportedSchema => (newerTitle, failure.message),
      SettingsErrorType.wrongFileKind => (
        l10n.restoreRefusedExportTitle,
        _withoutNothingChanged(failure.message),
      ),
      SettingsErrorType.invalidData => (
        l10n.restoreRefusedDamagedTitle,
        l10n.restoreRefusedDamaged,
      ),
      _ => (
        l10n.restoreRefusedReadTitle,
        userFacingError(
          failure.message,
          forPeople: false,
          fallback: l10n.restoreRefusedTryLater,
        ),
      ),
    };
    final update =
        onUpdate ?? (BuildFlags.checksGitHubForUpdates ? _updateMonivo : null);
    return AppDialog.show<void>(
      context: context,
      builder: (dc) {
        final theme = Theme.of(dc);
        final ink = theme.colorScheme.onSurface;
        return AlertDialog(
          key: const Key('restoreRefused'),
          title: Text(title),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(words),
              const SizedBox(height: AppSpacing.sm),
              Text(
                nothingChanged,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(dc).pop(),
              child: Text(
                newer && update != null ? l10n.commonNotNow : l10n.commonOk,
              ),
            ),
            if (newer && update != null)
              FilledButton(
                key: const Key('restoreUpdateMonivo'),
                style: FilledButton.styleFrom(
                  backgroundColor: ink,
                  foregroundColor: theme.scaffoldBackgroundColor,
                ),
                onPressed: () {
                  Navigator.of(dc).pop();
                  update();
                },
                child: Text(l10n.restoreUpdateMonivo),
              ),
          ],
        );
      },
    );
  }

  /// The words before "Nothing was changed.", which the dialog says on its
  /// own line.
  static String _withoutNothingChanged(String message) {
    final trimmed = message.trim();
    return trimmed.endsWith(nothingChanged)
        ? trimmed.substring(0, trimmed.length - nothingChanged.length).trim()
        : trimmed;
  }

  /// The release page when an update is already known, else a check whose
  /// result the app shows as at launch.
  static void _updateMonivo() {
    if (!getIt.isRegistered<AppUpdateBloc>()) return;
    final bloc = getIt<AppUpdateBloc>();
    if (bloc.state case AppUpdateAvailable(:final result)) {
      UpdateDialogService.viewRelease(result);
    } else {
      bloc.add(const AppUpdateManualCheck());
    }
  }
}
