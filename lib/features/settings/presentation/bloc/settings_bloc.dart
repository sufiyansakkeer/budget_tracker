import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasource/backup_record.dart';
import '../../domain/entities/settings_failure.dart';
import '../../domain/services/biometric_service.dart';
import '../../domain/services/import_today_figures.dart';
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

  /// Today's figures, for what an import does to today; optional so
  /// lightweight tests can omit it.
  final ImportTodayFigures? todayFigures;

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
    this.todayFigures,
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
    on<SettingsRecheckLockEvent>(_onRecheckLock);
    on<SettingsUndoImportEvent>(_onUndoImport);
  }

  Future<void> _onCheckIntegrity(
    SettingsCheckIntegrityEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final service = integrityService;
    if (service == null) {
      emit(state.copyWith(errorMessage: 'The records check is unavailable.'));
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
            fallback: "Couldn't check your records. Try again.",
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
  /// The screens put the door to the phone's settings under it.
  static const noScreenLockMessage =
      'Fingerprint, face or screen lock. This phone has none set up yet.';

  /// Reads again whether the phone has a screen lock: back from its
  /// settings, App lock gets its switch back.
  Future<void> _onRecheckLock(
    SettingsRecheckLockEvent event,
    Emitter<SettingsState> emit,
  ) => _checkBiometricAvailability(emit);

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
      case SettingsSuccess(:final data):
        emit(
          state.copyWith(
            isBusy: false,
            infoMessage: exportMessage(data, csv: event.csv),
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

  /// What the share sheet did with an export, in Back up's words: a closed
  /// share sheet is never called an export.
  @visibleForTesting
  static String exportMessage(
    FileDeliveryOutcome outcome, {
    required bool csv,
  }) {
    final kind = csv ? 'Spreadsheet' : 'Data file';
    return switch (outcome) {
      FileDeliveryOutcome.saved => '$kind saved.',
      FileDeliveryOutcome.shared => '$kind shared.',
      FileDeliveryOutcome.handedOff =>
        '$kind sent to the share sheet. Check it arrived where you sent it.',
      FileDeliveryOutcome.cancelled =>
        '$kind not sent. Nothing was kept on this phone.',
    };
  }

  Future<void> _onImport(
    SettingsImportEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final preview = event.preview;
    // A data file isn't previewed: its result sheet says what it did to
    // today, read before and after.
    final before = event.json ? await _readToday() : null;
    final result = preview == null
        ? await importDataUseCase(event.path, json: event.json)
        : await importDataUseCase.importPreview(
            preview,
            targetBudgetId: event.targetBudgetId,
          );
    switch (result) {
      case SettingsSuccess(:final data):
        // Budgets, expenses, bills and Pay later tabs were written: tabs
        // stay mounted, so tell them (dashboard, widget, morning
        // notification, bills, Pay later) to re-read. The bills and Pay
        // later buses also re-schedule their reminders. Settings are not
        // in the file, so nothing else re-reads.
        _notifyImported();
        final after = event.json ? await _readToday() : null;
        emit(
          state.copyWith(
            isBusy: false,
            importOutcome: ImportOutcome(
              report: data,
              json: event.json,
              fileName: event.path.split(RegExp(r'[/\\]')).last,
              todayBefore: before,
              todayAfter: after,
            ),
          ),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: importErrorMessage(failure),
          ),
        );
    }
  }

  Future<void> _onUndoImport(
    SettingsUndoImportEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    final result = await importDataUseCase.undo(event.expenseIds);
    switch (result) {
      case SettingsSuccess():
        _notifyImported();
        final n = event.expenseIds.length;
        emit(
          state.copyWith(
            isBusy: false,
            infoMessage:
                'Import undone. ${n == 1 ? '1 expense' : '$n expenses'} '
                'taken back out.',
          ),
        );
      case SettingsError(:final failure):
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: _shown(
              failure,
              "Couldn't undo the import. Try again.",
            ),
          ),
        );
    }
  }

  /// What an import, or the read before its preview, says when it fails.
  String importErrorMessage(SettingsFailure failure) =>
      failure.type == SettingsErrorType.invalidData
      ? _shown(
          failure,
          "This file couldn't be imported. Use a CSV with date, "
          'amount and category columns, or a JSON file exported '
          'from Monivo.',
        )
      : _shown(failure, "Couldn't import the file. Try again.");

  /// Tells the mounted tabs an import or its Undo changed their data.
  static void _notifyImported() {
    RefreshBuses.budgets.notifyChanged();
    RefreshBuses.expenses.notifyChanged();
    RefreshBuses.bills.notifyChanged();
    RefreshBuses.payLater.notifyChanged();
  }

  /// The active budget's figures for today, or null.
  Future<TodayFigure?> _readToday() async {
    try {
      return await todayFigures?.active();
    } catch (e) {
      debugPrint('[error] Reading today for an import: $e');
      return null;
    }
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
    final reply = event.reply;
    switch (result) {
      case SettingsSuccess(:final data):
        // Recorded and said only once the file reached the user: a backup
        // left in the app's own storage could never be restored.
        final reached =
            data == FileDeliveryOutcome.saved ||
            data == FileDeliveryOutcome.shared;
        final at = reached ? await backupRecord?.markNow() : null;
        if (reply != null) {
          emit(state.copyWith(isBusy: false, lastBackupAt: at));
          reply.complete(result);
          return;
        }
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
                'Backup not saved. Nothing was kept on this phone.',
            },
          ),
        );
      case SettingsError(:final failure):
        if (reply != null) {
          debugPrint('[error] ${failure.message}');
          emit(state.copyWith(isBusy: false));
          reply.complete(result);
          return;
        }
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
    final reply = event.reply;
    if (reply != null) {
      // The restore's sheet shows its stages and its ending: no message.
      final result = await restoreDataUseCase.restoreInStages(
        event.path,
        onStage: event.onStage ?? (_) {},
      );
      try {
        if (result is SettingsSuccess<RestoredData>) {
          await _afterRestore(emit);
        }
      } catch (e) {
        // The data is written; the sheet must still hear how it ended.
        debugPrint('[error] Finishing a restore: $e');
      } finally {
        emit(state.copyWith(isBusy: false));
        reply.complete(result);
      }
      return;
    }
    final result = await restoreDataUseCase(event.path);
    switch (result) {
      case SettingsSuccess(:final data):
        debugPrint('[settings] $data');
        await _afterRestore(emit);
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

  /// After every table was replaced: tabs stay mounted, so they're told to
  /// re-read (dashboard, budgets, expenses, bills, Pay later, widget); the
  /// Pay later bus also re-schedules the tab reminders. The settings came
  /// from the backup too: they're re-read and the reminders they describe
  /// scheduled (with reminders off, scheduling cancels the old ones); the
  /// theme, currency and lock re-read theirs.
  Future<void> _afterRestore(Emitter<SettingsState> emit) async {
    RefreshBuses.budgets.notifyChanged();
    RefreshBuses.expenses.notifyChanged();
    RefreshBuses.bills.notifyChanged();
    RefreshBuses.payLater.notifyChanged();
    final reloaded = await loadSettingsUseCase();
    if (reloaded case SettingsSuccess(data: final settings)) {
      emit(state.copyWith(settings: settings));
      await scheduleNotificationsUseCase(settings);
    }
    onSettingsRestored?.call();
  }

  /// Why a backup was refused or couldn't be restored, for people. Also
  /// used when the file is refused before the confirmation.
  static String restoreErrorMessage(SettingsFailure failure) =>
      switch (failure.type) {
        // An export picked by mistake: say which action to use. A backup
        // from a newer Monivo: the app is out of date, not the file.
        SettingsErrorType.wrongFileKind ||
        SettingsErrorType.unsupportedSchema => failure.message,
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
        clearImportOutcome: true,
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
