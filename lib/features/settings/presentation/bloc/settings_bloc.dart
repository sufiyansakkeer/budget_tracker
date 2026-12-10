import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasource/backup_record.dart';
import '../../domain/entities/import_report.dart';
import '../../domain/entities/settings_failure.dart';
import '../../domain/services/biometric_service.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../../domain/usecases/backup_data_usecase.dart';
import '../../domain/usecases/export_data_usecase.dart';
import '../../domain/usecases/import_data_usecase.dart';
import '../../domain/usecases/load_settings_usecase.dart';
import '../../domain/usecases/reset_budget_usecase.dart';
import '../../domain/usecases/restore_data_usecase.dart';
import '../../domain/usecases/schedule_notifications_usecase.dart';
import '../../domain/usecases/update_biometric_usecase.dart';
import '../../domain/usecases/update_currency_usecase.dart';
import '../../domain/usecases/update_notification_settings_usecase.dart';
import 'settings_event.dart';
import 'settings_state.dart';
import '../../../../core/domain/services/database_integrity_service.dart';
import '../../../../core/errors/user_facing_error.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/platform/system_ui_session.dart';

/// BLoC responsible for loading/saving app settings and managing data
/// operations (export, import, backup, restore, reset).
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final LoadSettingsUseCase loadSettingsUseCase;
  final UpdateCurrencyUseCase updateCurrencyUseCase;
  final UpdateNotificationSettingsUseCase updateNotificationSettingsUseCase;
  final UpdateBiometricUseCase updateBiometricUseCase;
  final BiometricService biometricService;
  final ExportDataUseCase exportDataUseCase;
  final ImportDataUseCase importDataUseCase;
  final BackupDataUseCase backupDataUseCase;
  final RestoreDataUseCase restoreDataUseCase;
  final ResetBudgetUseCase resetBudgetUseCase;
  final ScheduleNotificationsUseCase scheduleNotificationsUseCase;

  /// Optional so lightweight tests can omit it; Settings offers the check
  /// only when it is available.
  final DatabaseIntegrityService? integrityService;

  /// Told when the app lock is turned on or off, so the lock takes effect at
  /// once rather than at the next restart.
  final void Function(bool enabled)? onLockPreferenceChanged;

  /// Told after a restore replaced the settings, so the parts of the app
  /// that keep their own copy (theme, currency, app lock) re-read them.
  final void Function()? onSettingsRestored;

  /// Keeps when a backup last reached the user; optional so lightweight
  /// tests can omit it.
  final BackupRecord? backupRecord;

  SettingsBloc({
    required this.loadSettingsUseCase,
    required this.updateCurrencyUseCase,
    required this.updateNotificationSettingsUseCase,
    required this.updateBiometricUseCase,
    required this.biometricService,
    required this.exportDataUseCase,
    required this.importDataUseCase,
    required this.backupDataUseCase,
    required this.restoreDataUseCase,
    required this.resetBudgetUseCase,
    required this.scheduleNotificationsUseCase,
    this.integrityService,
    this.onLockPreferenceChanged,
    this.onSettingsRestored,
    this.backupRecord,
  }) : super(const SettingsState()) {
    on<SettingsLoadEvent>(_onLoadSettings);
    on<SettingsUpdateCurrencyEvent>(_onUpdateCurrency);
    on<SettingsUpdateNotificationsEvent>(_onUpdateNotifications);
    on<SettingsUpdateBiometricEvent>(_onUpdateBiometric);
    on<SettingsExportEvent>(_onExport);
    on<SettingsImportEvent>(_onImport);
    on<SettingsBackupEvent>(_onBackup);
    on<SettingsRestoreEvent>(_onRestore);
    on<SettingsResetBudgetEvent>(_onResetBudget);
    on<SettingsResetMonthEvent>(_onResetMonth);
    on<SettingsClearMessageEvent>(_onClearMessage);
    on<SettingsCheckIntegrityEvent>(_onCheckIntegrity);
  }

  Future<void> _onCheckIntegrity(
    SettingsCheckIntegrityEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final service = integrityService;
    if (service == null) {
      emit(state.copyWith(errorMessage: 'Database check is unavailable.'));
      return;
    }
    emit(
      state.copyWith(
        isBusy: true,
        clearError: true,
        clearInfo: true,
        clearIntegrityResult: true,
      ),
    );
    try {
      final result = await service.runFullCheck();
      emit(state.copyWith(isBusy: false, integrityResult: result));
    } catch (e) {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: userFacingError(
            '$e',
            forPeople: false,
            fallback: "Couldn't check the database. Try again.",
          ),
        ),
      );
    }
  }

  Future<void> _onLoadSettings(
    SettingsLoadEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(
      state.copyWith(
        status: SettingsStatus.loading,
        clearError: true,
        clearInfo: true,
      ),
    );
    final result = await loadSettingsUseCase();
    switch (result) {
      case SettingsSuccess(:final data):
        emit(
          state.copyWith(
            status: SettingsStatus.loaded,
            settings: data,
            clearError: true,
            lastBackupAt: backupRecord?.lastBackupAt,
          ),
        );
        // Asynchronously check biometric availability so the Settings UI can
        // show a friendly "not available / not enrolled" message.
        await _checkBiometricAvailability(emit);
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            status: SettingsStatus.error,
            errorMessage: _shown(
              failure,
              "Couldn't load your settings. Try again.",
            ),
          ),
        );
    }
  }

  /// Refreshes the friendly biometric availability message shown in the UI.
  Future<void> _checkBiometricAvailability(Emitter<SettingsState> emit) async {
    // The lock also accepts the screen lock, so a PIN-only phone needs
    // nothing more.
    final availability = await biometricService.getAvailability();
    if (!availability.canAuthenticate) {
      emit(state.copyWith(biometricMessage: noScreenLockMessage));
    } else {
      emit(state.copyWith(clearBiometricMessage: true));
    }
  }

  /// Why the app lock can't be turned on: the phone has no screen lock.
  static const noScreenLockMessage =
      'Set up a screen lock or fingerprint on your phone first.';

  Future<void> _onUpdateCurrency(
    SettingsUpdateCurrencyEvent event,
    Emitter<SettingsState> emit,
  ) async {
    // A preference save, not a data operation: [SettingsState.isBusy] is
    // left alone so the Data group stays usable.
    final result = await updateCurrencyUseCase(event.code, event.symbol);
    switch (result) {
      case SettingsSuccess():
        emit(
          state.copyWith(
            settings: state.settings.copyWith(
              currencyCode: event.code,
              currencySymbol: event.symbol,
            ),
            clearError: true,
          ),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            errorMessage: _shown(
              failure,
              "Couldn't save the currency. Try again.",
              forPeople: const {SettingsErrorType.invalidData},
            ),
          ),
        );
    }
  }

  Future<void> _onUpdateNotifications(
    SettingsUpdateNotificationsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    // A preference save: the Data group's busy state is not touched.
    // Persist notification settings.
    final persistResult = await updateNotificationSettingsUseCase(
      event.settings,
    );
    if (persistResult case SettingsError(:final failure)) {
      emit(
        state.copyWith(
          errorMessage: _shown(
            failure,
            "Couldn't save your notification settings. Try again.",
          ),
        ),
      );
      return;
    }

    // Reschedule notifications.
    final updatedSettings = state.settings.copyWith(
      notifications: event.settings,
    );
    final scheduleResult = await scheduleNotificationsUseCase(updatedSettings);
    if (scheduleResult case SettingsError(:final failure)) {
      // The change is already stored, so show it: keeping the old value
      // made the switch flip back on the next load.
      emit(
        state.copyWith(
          settings: updatedSettings,
          errorMessage: _shown(
            failure,
            "Settings saved, but reminders couldn't be scheduled. Check that "
            'Monivo may send notifications in your device settings.',
          ),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        settings: updatedSettings,
        clearError: true,
        infoMessage: 'Notifications updated.',
      ),
    );
  }

  Future<void> _onUpdateBiometric(
    SettingsUpdateBiometricEvent event,
    Emitter<SettingsState> emit,
  ) async {
    // Prevent rapid/duplicate toggles while an authentication is in flight.
    if (state.isBiometricBusy) return;

    emit(state.copyWith(isBiometricBusy: true, clearBiometricMessage: true));

    // 1. The lock accepts biometrics or the device's screen lock, so any
    //    one of them is enough (a PIN-only phone was refused before).
    final availability = await biometricService.getAvailability();
    if (!availability.canAuthenticate) {
      emit(
        state.copyWith(
          isBiometricBusy: false,
          biometricMessage: noScreenLockMessage,
        ),
      );
      return;
    }

    // 2. Authenticate before enabling OR disabling the security feature.
    debugPrint(
      '[Biometric] Toggle requested: ${event.enabled ? "enable" : "disable"}',
    );
    // The prompt takes the foreground on some phones; it must not lock the
    // app in the middle of the toggle.
    final authenticated = await SystemUiSession.run(
      () => biometricService.authenticate(
        reason: event.enabled
            ? 'Confirm to enable biometric lock'
            : 'Confirm to disable biometric lock',
      ),
    );
    if (!authenticated) {
      // Cancelled or failed — keep the toggle unchanged. Surface the failure
      // so the user knows authentication did not succeed.
      debugPrint('[Biometric] Authentication not successful; toggle unchanged');
      emit(
        state.copyWith(
          isBiometricBusy: false,
          biometricMessage: event.enabled
              ? 'Not confirmed, so the app lock is still off.'
              : 'Not confirmed, so the app lock is still on.',
        ),
      );
      return;
    }

    // 3. Persist the preference only after a successful authentication.
    final result = await updateBiometricUseCase(event.enabled);
    switch (result) {
      case SettingsSuccess():
        onLockPreferenceChanged?.call(event.enabled);
        emit(
          state.copyWith(
            settings: state.settings.copyWith(biometricEnabled: event.enabled),
            isBiometricBusy: false,
            clearError: true,
          ),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBiometricBusy: false,
            errorMessage: _shown(
              failure,
              "Couldn't save the app lock setting. Try again.",
            ),
          ),
        );
    }
  }

  Future<void> _onExport(
    SettingsExportEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final result = await exportDataUseCase(
      csv: event.csv,
      shareOrigin: event.shareOrigin,
    );
    switch (result) {
      case SettingsSuccess():
        emit(
          state.copyWith(
            isBusy: false,
            infoMessage: event.csv
                ? 'Spreadsheet exported.'
                : 'Data file exported.',
          ),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: _shown(
              failure,
              "Couldn't export your data. Try again.",
            ),
          ),
        );
    }
  }

  Future<void> _onImport(
    SettingsImportEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final result = await importDataUseCase(event.path, json: event.json);
    switch (result) {
      case SettingsSuccess(:final data):
        // Budgets, expenses, bills and Pay later tabs were written: tabs
        // stay mounted, so tell them (dashboard, widget, morning
        // notification, bills, Pay later) to re-read. The bills and Pay
        // later buses also re-schedule their reminders. Settings are not
        // in the file, so nothing else re-reads.
        RefreshBuses.budgets.notifyChanged();
        RefreshBuses.expenses.notifyChanged();
        RefreshBuses.bills.notifyChanged();
        RefreshBuses.payLater.notifyChanged();
        emit(state.copyWith(isBusy: false, infoMessage: importMessage(data)));
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: failure.type == SettingsErrorType.invalidData
                ? _shown(
                    failure,
                    "This file couldn't be imported. Use a CSV with date, "
                    'amount and category columns, or a JSON file exported '
                    'from Monivo.',
                  )
                : _shown(failure, "Couldn't import the file. Try again."),
          ),
        );
    }
  }

  /// What an import did, in one or two sentences: what was added or
  /// updated, then what was skipped and why. A re-import that adds nothing
  /// says so instead of reporting success.
  @visibleForTesting
  static String importMessage(ImportReport report) {
    String count(int n, String one, [String? many]) =>
        '$n ${n == 1 ? one : (many ?? '${one}s')}';

    String done;
    if (report.imported > 0 && report.updated > 0) {
      done =
          'Imported ${count(report.imported, 'new expense')} and updated '
          '${report.updated}.';
    } else if (report.imported > 0) {
      done = 'Imported ${count(report.imported, 'expense')}.';
    } else if (report.updated > 0) {
      done = 'Updated ${count(report.updated, 'expense')}. Nothing new to add.';
    } else if (report.skipped > 0) {
      done = 'Nothing new to import.';
    } else {
      done = 'Import complete. The file had no expenses.';
    }
    final outside = report.outsidePeriod;
    if (outside > 0) {
      done +=
          ' $outside ${outside == 1 ? 'is' : 'are'} dated outside your '
          'budgets, so no budget counts ${outside == 1 ? 'it' : 'them'}.';
    }

    final reasons = [
      if (report.duplicates > 0) '${report.duplicates} already on this device',
      if (report.unreadable > 0) "${report.unreadable} couldn't be read",
      if (report.otherCurrency > 0)
        '${report.otherCurrency} in a currency none of your budgets use',
    ];
    if (reasons.isEmpty) return done;
    final skipped = reasons.length == 1
        ? reasons.single
        : '${reasons.sublist(0, reasons.length - 1).join(', ')} and '
              '${reasons.last}';
    return '$done Skipped ${count(report.skipped, 'row')}: $skipped.';
  }

  Future<void> _onBackup(
    SettingsBackupEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final result = await backupDataUseCase(
      destination: event.destination,
      shareOrigin: event.shareOrigin,
    );
    switch (result) {
      case SettingsSuccess(:final data):
        // Recorded and said only once the file reached the user: a backup
        // left in the app's own storage could never be restored.
        final reached =
            data == FileDeliveryOutcome.saved ||
            data == FileDeliveryOutcome.shared;
        final at = reached ? await backupRecord?.markNow() : null;
        emit(
          state.copyWith(
            isBusy: false,
            lastBackupAt: at,
            infoMessage: switch (data) {
              FileDeliveryOutcome.saved =>
                'Backup saved. Restore can open it from where you saved it.',
              FileDeliveryOutcome.shared => 'Backup shared.',
              FileDeliveryOutcome.handedOff =>
                'Backup sent to the share sheet. Check it arrived where you '
                    'sent it.',
              FileDeliveryOutcome.cancelled =>
                'Backup not saved. Nothing was kept on this device.',
            },
          ),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: _shown(
              failure,
              "Couldn't create the backup. Try again.",
            ),
          ),
        );
    }
  }

  Future<void> _onRestore(
    SettingsRestoreEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final result = await restoreDataUseCase(event.path);
    switch (result) {
      case SettingsSuccess(:final data):
        // Every table was replaced: tabs stay mounted, so tell them to
        // re-read (dashboard, budgets, expenses, bills, Pay later, widget).
        // The Pay later bus also re-schedules the tab reminders.
        RefreshBuses.budgets.notifyChanged();
        RefreshBuses.expenses.notifyChanged();
        RefreshBuses.bills.notifyChanged();
        RefreshBuses.payLater.notifyChanged();
        debugPrint('[settings] $data');
        // The settings came from the backup too. Re-read them and schedule
        // the reminders they describe (with reminders off, scheduling
        // cancels the old ones); the theme, currency and lock re-read theirs.
        final reloaded = await loadSettingsUseCase();
        if (reloaded case SettingsSuccess(data: final settings)) {
          emit(state.copyWith(settings: settings));
          await scheduleNotificationsUseCase(settings);
        }
        onSettingsRestored?.call();
        emit(state.copyWith(isBusy: false, infoMessage: 'Backup restored.'));
      case SettingsError(:final failure):
        // A file that fails validation is rejected before anything is
        // written.
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: restoreErrorMessage(failure),
          ),
        );
    }
  }

  /// Why a backup was refused or couldn't be restored, for people. Also
  /// used when the file is refused before the confirmation.
  static String restoreErrorMessage(SettingsFailure failure) =>
      switch (failure.type) {
        // An export picked by mistake: say which action to use.
        SettingsErrorType.wrongFileKind => failure.message,
        SettingsErrorType.invalidData => userFacingError(
          failure.message,
          forPeople: false,
          fallback:
              "This file isn't a Monivo backup, or it is damaged. "
              'Nothing was changed.',
        ),
        _ => userFacingError(
          failure.message,
          forPeople: false,
          fallback: "Couldn't restore the backup. Try again.",
        ),
      };

  Future<void> _onResetBudget(
    SettingsResetBudgetEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final result = await resetBudgetUseCase.resetBudgetAmount(event.amount);
    switch (result) {
      case SettingsSuccess():
        // The active budget's amount changed (or a budget was created), so
        // its safe-to-spend did too.
        RefreshBuses.budgets.notifyChanged();
        emit(
          state.copyWith(isBusy: false, infoMessage: 'Budget amount updated.'),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: _shown(
              failure,
              "Couldn't change the budget amount. Try again.",
              forPeople: const {SettingsErrorType.invalidData},
            ),
          ),
        );
    }
  }

  Future<void> _onResetMonth(
    SettingsResetMonthEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final result = await resetBudgetUseCase.resetCurrentMonth();
    switch (result) {
      case SettingsSuccess():
        // A new active budget, and its unpaid bills re-linked to it.
        RefreshBuses.budgets.notifyChanged();
        RefreshBuses.bills.notifyChanged();
        emit(
          state.copyWith(
            isBusy: false,
            infoMessage: 'New budget period started.',
          ),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: _shown(
              failure,
              "Couldn't start a new budget period. Try again.",
              forPeople: const {SettingsErrorType.invalidData},
            ),
          ),
        );
    }
  }

  void _onClearMessage(
    SettingsClearMessageEvent event,
    Emitter<SettingsState> emit,
  ) {
    emit(
      state.copyWith(
        clearError: true,
        clearInfo: true,
        clearIntegrityResult: true,
      ),
    );
  }

  /// [failure]'s own message when its type is in [forPeople] (validation
  /// written for people), otherwise [fallback]; see [userFacingError].
  String _shown(
    SettingsFailure failure,
    String fallback, {
    Set<SettingsErrorType> forPeople = const {},
  }) => userFacingError(
    failure.message,
    forPeople: forPeople.contains(failure.type),
    fallback: fallback,
  );
}
