import 'dart:async';
import 'dart:ui' show Rect;

import 'package:equatable/equatable.dart';

import '../../domain/entities/csv_import_preview.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/entities/settings_failure.dart';
import '../../domain/services/backup_service.dart';
import '../../domain/usecases/restore_data_usecase.dart';
import '../../../../core/files/file_delivery_service.dart';

/// Base class for all settings events.
abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the persisted settings into the state.
class SettingsLoadEvent extends SettingsEvent {
  const SettingsLoadEvent();
}

/// Updates the application currency.
class SettingsUpdateCurrencyEvent extends SettingsEvent {
  final String code;
  final String symbol;

  const SettingsUpdateCurrencyEvent({required this.code, required this.symbol});

  @override
  List<Object?> get props => [code, symbol];
}

/// Persists and reschedules notification preferences.
class SettingsUpdateNotificationsEvent extends SettingsEvent {
  final NotificationSettings settings;

  const SettingsUpdateNotificationsEvent(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// Toggles the biometric lock.
class SettingsUpdateBiometricEvent extends SettingsEvent {
  final bool enabled;

  const SettingsUpdateBiometricEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// Exports data (CSV by default, JSON otherwise).
class SettingsExportEvent extends SettingsEvent {
  final bool csv;

  /// The Export row's rect, where the share sheet points from on iPad.
  /// Not part of the event's identity.
  final Rect? shareOrigin;

  const SettingsExportEvent({this.csv = true, this.shareOrigin});

  @override
  List<Object?> get props => [csv];
}

/// Imports data from a file: a data file (JSON) as it is, a spreadsheet
/// from its [preview], the rows that name no budget going into
/// [targetBudgetId].
class SettingsImportEvent extends SettingsEvent {
  final String path;
  final bool json;
  final CsvImportPreview? preview;
  final String? targetBudgetId;

  const SettingsImportEvent({
    required this.path,
    this.json = false,
    this.preview,
    this.targetBudgetId,
  });

  @override
  List<Object?> get props => [path, json, preview, targetBudgetId];
}

/// Takes the expenses an import added back out.
class SettingsUndoImportEvent extends SettingsEvent {
  final List<String> expenseIds;

  const SettingsUndoImportEvent(this.expenseIds);

  @override
  List<Object?> get props => [expenseIds];
}

/// Creates a backup and saves it to the device or shares it.
class SettingsBackupEvent extends SettingsEvent {
  final FileDestination destination;

  /// The Back up row's rect, where the share sheet points from on iPad.
  /// Not part of the event's identity.
  final Rect? shareOrigin;

  /// When given, the outcome is told here instead of in a notice: the
  /// screen that asked (Restore's "Back up this phone first") says it in
  /// place. Not part of the event's identity.
  final Completer<SettingsResult<FileDeliveryOutcome>>? reply;

  const SettingsBackupEvent(this.destination, {this.shareOrigin, this.reply});

  @override
  List<Object?> get props => [destination];
}

/// Restores from a local backup.
class SettingsRestoreEvent extends SettingsEvent {
  final String path;

  /// Hears each stage of the restore as it starts.
  final void Function(RestoreStage stage)? onStage;

  /// When given, the restore's result goes here and no message is shown:
  /// the sheet the restore ran from says how it ended.
  final Completer<SettingsResult<RestoredData>>? reply;

  const SettingsRestoreEvent(this.path, {this.onStage, this.reply});

  @override
  List<Object?> get props => [path];
}

/// Resets the current month's budget amount.
class SettingsResetBudgetEvent extends SettingsEvent {
  final double amount;

  const SettingsResetBudgetEvent(this.amount);

  @override
  List<Object?> get props => [amount];
}

/// Resets the current month (archives and starts a new month).
class SettingsResetMonthEvent extends SettingsEvent {
  const SettingsResetMonthEvent();
}

/// Clears any transient message shown by the UI.
class SettingsClearMessageEvent extends SettingsEvent {
  const SettingsClearMessageEvent();
}

/// Runs the database integrity check and reports the result.
class SettingsCheckIntegrityEvent extends SettingsEvent {
  const SettingsCheckIntegrityEvent();
}

/// Reads again whether the phone has a screen lock (back from its
/// settings).
class SettingsRecheckLockEvent extends SettingsEvent {
  const SettingsRecheckLockEvent();
}
