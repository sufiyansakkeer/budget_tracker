import 'package:equatable/equatable.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/entities/import_report.dart';
import '../../domain/services/import_today_figures.dart';
import '../../../../core/domain/services/database_integrity_service.dart';

enum SettingsStatus { initial, loading, loaded, error }

/// What an import did, for the screen to say once: a data file's result
/// sheet, or a spreadsheet's notice with Undo.
class ImportOutcome extends Equatable {
  final ImportReport report;

  /// A data file (JSON); else a previewed spreadsheet.
  final bool json;

  /// The file's name, as the result sheet says where it came from.
  final String fileName;

  /// The active budget's figures before and after a data file's import,
  /// when it runs today.
  final TodayFigure? todayBefore;
  final TodayFigure? todayAfter;

  const ImportOutcome({
    required this.report,
    required this.json,
    required this.fileName,
    this.todayBefore,
    this.todayAfter,
  });

  @override
  List<Object?> get props => [report, json, fileName, todayBefore, todayAfter];
}

/// Holds the current settings and status.
class SettingsState extends Equatable {
  final SettingsStatus status;
  final AppSettings settings;
  final String? errorMessage;
  final String? infoMessage;

  /// A data operation is running (export, import, back up, restore, a new
  /// period, the database check). Preference saves never set it.
  final bool isBusy;

  /// True while a biometric authentication / availability check is running.
  final bool isBiometricBusy;

  /// Why the app lock can't be turned on, shown as the lock tile's subtitle
  /// (e.g. "Set up a screen lock or fingerprint on your phone first.").
  final String? biometricMessage;

  /// Outcome of the latest "Check database" run, shown once then cleared.
  final IntegrityCheckResult? integrityResult;

  /// When a backup last reached the user; null if never.
  final DateTime? lastBackupAt;

  /// The latest import's result, shown once then cleared.
  final ImportOutcome? importOutcome;

  const SettingsState({
    this.status = SettingsStatus.initial,
    this.settings = const AppSettings(),
    this.errorMessage,
    this.infoMessage,
    this.isBusy = false,
    this.isBiometricBusy = false,
    this.biometricMessage,
    this.integrityResult,
    this.lastBackupAt,
    this.importOutcome,
  });

  SettingsState copyWith({
    SettingsStatus? status,
    AppSettings? settings,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    bool? isBusy,
    bool? isBiometricBusy,
    String? biometricMessage,
    bool clearBiometricMessage = false,
    IntegrityCheckResult? integrityResult,
    bool clearIntegrityResult = false,
    DateTime? lastBackupAt,
    ImportOutcome? importOutcome,
    bool clearImportOutcome = false,
  }) {
    return SettingsState(
      status: status ?? this.status,
      settings: settings ?? this.settings,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      isBusy: isBusy ?? this.isBusy,
      isBiometricBusy: isBiometricBusy ?? this.isBiometricBusy,
      biometricMessage: clearBiometricMessage
          ? null
          : (biometricMessage ?? this.biometricMessage),
      integrityResult: clearIntegrityResult
          ? null
          : (integrityResult ?? this.integrityResult),
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      importOutcome: clearImportOutcome
          ? null
          : (importOutcome ?? this.importOutcome),
    );
  }

  @override
  List<Object?> get props => [
    status,
    settings,
    errorMessage,
    infoMessage,
    isBusy,
    isBiometricBusy,
    biometricMessage,
    integrityResult,
    lastBackupAt,
    importOutcome,
  ];
}
