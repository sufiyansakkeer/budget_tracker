import 'package:equatable/equatable.dart';

import '../../domain/entities/app_settings.dart';
import '../../../../core/domain/services/database_integrity_service.dart';

enum SettingsStatus { initial, loading, loaded, error }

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
  ];
}
