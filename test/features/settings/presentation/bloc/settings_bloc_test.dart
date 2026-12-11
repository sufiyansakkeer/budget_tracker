import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/settings/data/datasource/backup_record.dart';
import 'package:monivo/features/settings/domain/entities/app_settings.dart';
import 'package:monivo/features/settings/domain/entities/csv_import_preview.dart';
import 'package:monivo/features/settings/domain/entities/import_report.dart';
import 'package:monivo/features/settings/domain/entities/settings_failure.dart';
import 'package:monivo/features/settings/domain/services/biometric_service.dart';
import 'package:monivo/features/settings/domain/services/import_today_figures.dart';
import 'package:monivo/core/files/file_delivery_service.dart';
import 'package:monivo/features/settings/domain/usecases/backup_data_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/export_data_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/import_data_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/load_settings_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/reset_budget_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/restore_data_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/schedule_notifications_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/update_biometric_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/update_currency_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/update_notification_settings_usecase.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_event.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_state.dart';
import 'package:flutter/services.dart' show Rect;
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

@GenerateMocks([
  LoadSettingsUseCase,
  UpdateCurrencyUseCase,
  UpdateNotificationSettingsUseCase,
  UpdateBiometricUseCase,
  BiometricService,
  ExportDataUseCase,
  ImportDataUseCase,
  BackupDataUseCase,
  RestoreDataUseCase,
  ResetBudgetUseCase,
  ScheduleNotificationsUseCase,
])
import 'settings_bloc_test.mocks.dart';

void main() {
  // Mockito needs dummy values for the sealed SettingsResult family so the
  // generated mocks can construct their default return values.
  provideDummy<SettingsResult<void>>(const SettingsSuccess(null));
  provideDummy<SettingsResult<AppSettings>>(
    const SettingsSuccess(AppSettings()),
  );

  group('SettingsBloc - Biometric Lock', () {
    late MockLoadSettingsUseCase loadSettingsUseCase;
    late MockUpdateBiometricUseCase updateBiometricUseCase;
    late MockBiometricService biometricService;

    SettingsBloc buildBloc({void Function(bool)? onLockPreferenceChanged}) {
      return SettingsBloc(
        onLockPreferenceChanged: onLockPreferenceChanged,
        loadSettingsUseCase: loadSettingsUseCase,
        updateCurrencyUseCase: MockUpdateCurrencyUseCase(),
        updateNotificationSettingsUseCase:
            MockUpdateNotificationSettingsUseCase(),
        updateBiometricUseCase: updateBiometricUseCase,
        biometricService: biometricService,
        exportDataUseCase: MockExportDataUseCase(),
        importDataUseCase: MockImportDataUseCase(),
        backupDataUseCase: MockBackupDataUseCase(),
        restoreDataUseCase: MockRestoreDataUseCase(),
        resetBudgetUseCase: MockResetBudgetUseCase(),
        scheduleNotificationsUseCase: MockScheduleNotificationsUseCase(),
      );
    }

    setUp(() {
      loadSettingsUseCase = MockLoadSettingsUseCase();
      updateBiometricUseCase = MockUpdateBiometricUseCase();
      biometricService = MockBiometricService();

      // Default: device supports biometrics and has one enrolled type.
      when(biometricService.getAvailability()).thenAnswer(
        (_) async => const BiometricAvailability(
          isDeviceSupported: true,
          canCheckBiometrics: true,
          availableTypes: [BiometricType.face],
        ),
      );
      when(
        biometricService.authenticate(
          reason: anyNamed('reason'),
          useErrorDialogs: anyNamed('useErrorDialogs'),
        ),
      ).thenAnswer((_) async => true);
    });

    test('enable: authenticates, persists true, emits enabled state', () async {
      when(
        updateBiometricUseCase.call(true),
      ).thenAnswer((_) async => const SettingsSuccess(null));

      final bloc = buildBloc();
      bloc.add(const SettingsUpdateBiometricEvent(true));
      await Future<void>.delayed(Duration.zero);

      verify(
        biometricService.authenticate(
          reason: 'Confirm to enable biometric lock',
          useErrorDialogs: anyNamed('useErrorDialogs'),
        ),
      ).called(1);
      verify(updateBiometricUseCase.call(true)).called(1);
      expect(bloc.state.settings.biometricEnabled, true);
      expect(bloc.state.isBiometricBusy, false);

      await bloc.close();
    });

    test(
      'enable with cancelled auth keeps toggle OFF and does not persist',
      () async {
        when(
          biometricService.authenticate(
            reason: anyNamed('reason'),
            useErrorDialogs: anyNamed('useErrorDialogs'),
          ),
        ).thenAnswer((_) async => false);

        final bloc = buildBloc();
        bloc.add(const SettingsUpdateBiometricEvent(true));
        await Future<void>.delayed(Duration.zero);

        verify(
          biometricService.authenticate(
            reason: anyNamed('reason'),
            useErrorDialogs: anyNamed('useErrorDialogs'),
          ),
        ).called(1);
        verifyNever(updateBiometricUseCase.call(true));
        expect(bloc.state.settings.biometricEnabled, false);
        expect(bloc.state.isBiometricBusy, false);

        await bloc.close();
      },
    );

    test(
      'enable on unsupported device shows message and keeps toggle OFF',
      () async {
        when(biometricService.getAvailability()).thenAnswer(
          (_) async => const BiometricAvailability(isDeviceSupported: false),
        );

        final bloc = buildBloc();
        bloc.add(const SettingsUpdateBiometricEvent(true));
        await Future<void>.delayed(Duration.zero);

        verifyNever(
          biometricService.authenticate(
            reason: anyNamed('reason'),
            useErrorDialogs: anyNamed('useErrorDialogs'),
          ),
        );
        verifyNever(updateBiometricUseCase.call(true));
        expect(bloc.state.settings.biometricEnabled, false);
        expect(bloc.state.biometricMessage, contains('screen lock'));
        expect(bloc.state.isBiometricBusy, false);

        await bloc.close();
      },
    );

    test(
      'UX-012: a screen lock without biometrics can enable the lock (the '
      'prompt accepts the PIN), and the lock bloc is told at once (UX-011)',
      () async {
        when(biometricService.getAvailability()).thenAnswer(
          (_) async => const BiometricAvailability(
            isDeviceSupported: true,
            canCheckBiometrics: true,
            availableTypes: [],
          ),
        );
        when(
          updateBiometricUseCase.call(true),
        ).thenAnswer((_) async => const SettingsSuccess(null));
        final told = <bool>[];

        final bloc = buildBloc(onLockPreferenceChanged: told.add);
        bloc.add(const SettingsUpdateBiometricEvent(true));
        await Future<void>.delayed(Duration.zero);

        verify(updateBiometricUseCase.call(true)).called(1);
        expect(bloc.state.settings.biometricEnabled, true);
        expect(told, [true]);

        await bloc.close();
      },
    );

    test('a screen lock without biometrics is enough, so loading Settings asks '
        'for no fingerprint', () async {
      when(biometricService.getAvailability()).thenAnswer(
        (_) async => const BiometricAvailability(
          isDeviceSupported: true,
          canCheckBiometrics: true,
          availableTypes: [],
        ),
      );
      when(
        loadSettingsUseCase(),
      ).thenAnswer((_) async => const SettingsSuccess(AppSettings()));

      final bloc = buildBloc();
      bloc.add(SettingsLoadEvent());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, SettingsStatus.loaded);
      expect(bloc.state.biometricMessage, isNull);

      await bloc.close();
    });

    test('a phone with no screen lock is told to set one up on load', () async {
      when(biometricService.getAvailability()).thenAnswer(
        (_) async => const BiometricAvailability(isDeviceSupported: false),
      );
      when(
        loadSettingsUseCase(),
      ).thenAnswer((_) async => const SettingsSuccess(AppSettings()));

      final bloc = buildBloc();
      bloc.add(SettingsLoadEvent());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.biometricMessage, contains('screen lock'));

      await bloc.close();
    });

    test('UX-011: a failed save never tells the lock bloc', () async {
      when(updateBiometricUseCase.call(true)).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(type: SettingsErrorType.saveFailure, message: 'x'),
        ),
      );
      final told = <bool>[];

      final bloc = buildBloc(onLockPreferenceChanged: told.add);
      bloc.add(const SettingsUpdateBiometricEvent(true));
      await Future<void>.delayed(Duration.zero);

      expect(told, isEmpty);
      await bloc.close();
    });

    test(
      'disable: authenticates, persists false, emits disabled state',
      () async {
        when(loadSettingsUseCase()).thenAnswer(
          (_) async =>
              const SettingsSuccess(AppSettings(biometricEnabled: true)),
        );
        when(
          updateBiometricUseCase.call(false),
        ).thenAnswer((_) async => const SettingsSuccess(null));

        final bloc = buildBloc();
        bloc.add(const SettingsLoadEvent());
        bloc.add(const SettingsUpdateBiometricEvent(false));
        await Future<void>.delayed(Duration.zero);

        verify(
          biometricService.authenticate(
            reason: 'Confirm to disable biometric lock',
            useErrorDialogs: anyNamed('useErrorDialogs'),
          ),
        ).called(1);
        verify(updateBiometricUseCase.call(false)).called(1);
        expect(bloc.state.settings.biometricEnabled, false);
        expect(bloc.state.isBiometricBusy, false);

        await bloc.close();
      },
    );

    test('disable with cancelled auth keeps toggle ON', () async {
      when(loadSettingsUseCase()).thenAnswer(
        (_) async => const SettingsSuccess(AppSettings(biometricEnabled: true)),
      );
      when(
        biometricService.authenticate(
          reason: anyNamed('reason'),
          useErrorDialogs: anyNamed('useErrorDialogs'),
        ),
      ).thenAnswer((_) async => false);

      final bloc = buildBloc();
      bloc.add(const SettingsLoadEvent());
      bloc.add(const SettingsUpdateBiometricEvent(false));
      await Future<void>.delayed(Duration.zero);

      verifyNever(updateBiometricUseCase.call(false));
      expect(bloc.state.settings.biometricEnabled, true);
      expect(bloc.state.isBiometricBusy, false);

      await bloc.close();
    });

    test('persistence: load emits enabled state when saved true', () async {
      when(loadSettingsUseCase()).thenAnswer(
        (_) async => const SettingsSuccess(AppSettings(biometricEnabled: true)),
      );

      final bloc = buildBloc();
      bloc.add(const SettingsLoadEvent());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.settings.biometricEnabled, true);
      expect(bloc.state.status == SettingsStatus.loaded, true);

      await bloc.close();
    });

    test('save failure surfaces friendly error and keeps toggle OFF', () async {
      when(updateBiometricUseCase.call(true)).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.saveFailure,
            message: 'save failed',
          ),
        ),
      );

      final bloc = buildBloc();
      bloc.add(const SettingsUpdateBiometricEvent(true));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.settings.biometricEnabled, false);
      // The raw failure text stays out of sight; the message says what
      // didn't happen.
      expect(
        bloc.state.errorMessage,
        "Couldn't save the app lock setting. Try again.",
      );
      expect(bloc.state.isBiometricBusy, false);

      await bloc.close();
    });
  });

  group('SettingsBloc - Restore', () {
    late MockRestoreDataUseCase restoreDataUseCase;

    setUp(() {
      provideDummy<SettingsResult<String>>(const SettingsSuccess(''));
      restoreDataUseCase = MockRestoreDataUseCase();
    });

    SettingsBloc buildBloc() {
      // A restore re-reads the settings and reschedules the reminders.
      final loadSettings = MockLoadSettingsUseCase();
      when(
        loadSettings.call(),
      ).thenAnswer((_) async => const SettingsSuccess(AppSettings()));
      final schedule = MockScheduleNotificationsUseCase();
      when(
        schedule.call(any),
      ).thenAnswer((_) async => const SettingsSuccess(null));
      return SettingsBloc(
        loadSettingsUseCase: loadSettings,
        updateCurrencyUseCase: MockUpdateCurrencyUseCase(),
        updateNotificationSettingsUseCase:
            MockUpdateNotificationSettingsUseCase(),
        updateBiometricUseCase: MockUpdateBiometricUseCase(),
        biometricService: MockBiometricService(),
        exportDataUseCase: MockExportDataUseCase(),
        importDataUseCase: MockImportDataUseCase(),
        backupDataUseCase: MockBackupDataUseCase(),
        restoreDataUseCase: restoreDataUseCase,
        resetBudgetUseCase: MockResetBudgetUseCase(),
        scheduleNotificationsUseCase: schedule,
      );
    }

    /// Counts notifications on every bus a mounted tab listens to.
    Map<String, int> listenToBuses() {
      final counts = <String, int>{};
      for (final bus in [
        RefreshBuses.budgets,
        RefreshBuses.expenses,
        RefreshBuses.bills,
      ]) {
        counts[bus.name] = 0;
        final sub = bus.changes.listen(
          (_) => counts[bus.name] = counts[bus.name]! + 1,
        );
        addTearDown(sub.cancel);
      }
      return counts;
    }

    test('a successful restore tells every tab to re-read', () async {
      when(
        restoreDataUseCase.call('/backup.json'),
      ).thenAnswer((_) async => const SettingsSuccess('Restored.'));
      final counts = listenToBuses();

      final bloc = buildBloc();
      bloc.add(const SettingsRestoreEvent('/backup.json'));
      await bloc.stream.firstWhere((s) => s.infoMessage != null);

      expect(bloc.state.infoMessage, 'Backup restored.');
      expect(counts, {'budgets': 1, 'expenses': 1, 'bills': 1});
      await bloc.close();
    });

    test('a successful restore tells pay later screens to re-read', () async {
      // The backup replaced every tab, payment and allocation; the Pay later
      // bus also makes the tab reminders re-schedule.
      when(
        restoreDataUseCase.call('/backup.json'),
      ).thenAnswer((_) async => const SettingsSuccess('Restored.'));
      var payLaterChanges = 0;
      final sub = RefreshBuses.payLater.changes.listen(
        (_) => payLaterChanges++,
      );
      addTearDown(sub.cancel);

      final bloc = buildBloc();
      bloc.add(const SettingsRestoreEvent('/backup.json'));
      await bloc.stream.firstWhere((s) => s.infoMessage != null);

      expect(payLaterChanges, 1);
      await bloc.close();
    });

    test('a failed restore tells pay later screens nothing', () async {
      when(restoreDataUseCase.call('/backup.json')).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.restoreFailure,
            message: 'Failed to restore backup: disk full',
          ),
        ),
      );
      var payLaterChanges = 0;
      final sub = RefreshBuses.payLater.changes.listen(
        (_) => payLaterChanges++,
      );
      addTearDown(sub.cancel);

      final bloc = buildBloc();
      bloc.add(const SettingsRestoreEvent('/backup.json'));
      await bloc.stream.firstWhere((s) => s.errorMessage != null);

      expect(payLaterChanges, 0);
      await bloc.close();
    });

    test('a restore brings its settings back into use at once', () async {
      // Review B4: the backup replaced the settings table, but the theme,
      // currency, lock and reminders kept the old values until a restart.
      const restored = AppSettings(currencyCode: 'OMR');
      final loadSettings = MockLoadSettingsUseCase();
      final schedule = MockScheduleNotificationsUseCase();
      var resynced = 0;
      when(
        restoreDataUseCase.call('/backup.json'),
      ).thenAnswer((_) async => const SettingsSuccess('Restored.'));
      when(
        loadSettings.call(),
      ).thenAnswer((_) async => const SettingsSuccess(restored));
      when(
        schedule.call(any),
      ).thenAnswer((_) async => const SettingsSuccess(null));
      final bloc = SettingsBloc(
        loadSettingsUseCase: loadSettings,
        updateCurrencyUseCase: MockUpdateCurrencyUseCase(),
        updateNotificationSettingsUseCase:
            MockUpdateNotificationSettingsUseCase(),
        updateBiometricUseCase: MockUpdateBiometricUseCase(),
        biometricService: MockBiometricService(),
        exportDataUseCase: MockExportDataUseCase(),
        importDataUseCase: MockImportDataUseCase(),
        backupDataUseCase: MockBackupDataUseCase(),
        restoreDataUseCase: restoreDataUseCase,
        resetBudgetUseCase: MockResetBudgetUseCase(),
        scheduleNotificationsUseCase: schedule,
        onSettingsRestored: () => resynced++,
      );
      addTearDown(bloc.close);

      bloc.add(const SettingsRestoreEvent('/backup.json'));
      await bloc.stream.firstWhere((s) => s.infoMessage != null);

      expect(bloc.state.settings.currencyCode, 'OMR');
      verify(schedule.call(restored)).called(1);
      expect(resynced, 1);
    });

    test('a failed restore notifies nothing', () async {
      when(restoreDataUseCase.call('/backup.json')).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.restoreFailure,
            message: 'Bad',
          ),
        ),
      );
      final counts = listenToBuses();

      final bloc = buildBloc();
      bloc.add(const SettingsRestoreEvent('/backup.json'));
      await Future<void>.delayed(Duration.zero);

      expect(
        bloc.state.errorMessage,
        "Couldn't restore the backup. Try again.",
      );
      expect(counts, {'budgets': 0, 'expenses': 0, 'bills': 0});
      await bloc.close();
    });
  });
  group('SettingsBloc - Import and change amount (review: no buses fired)', () {
    late MockImportDataUseCase importDataUseCase;
    late MockResetBudgetUseCase resetBudgetUseCase;
    late MockBackupDataUseCase backupDataUseCase;
    late MockRestoreDataUseCase restoreDataUseCase;

    setUp(() {
      provideDummy<SettingsResult<String>>(const SettingsSuccess(''));
      provideDummy<SettingsResult<int>>(const SettingsSuccess(0));
      provideDummy<SettingsResult<ImportReport>>(
        const SettingsSuccess(ImportReport()),
      );
      provideDummy<SettingsResult<FileDeliveryOutcome>>(
        const SettingsSuccess(FileDeliveryOutcome.cancelled),
      );
      provideDummy<SettingsResult<void>>(const SettingsSuccess(null));
      importDataUseCase = MockImportDataUseCase();
      resetBudgetUseCase = MockResetBudgetUseCase();
      backupDataUseCase = MockBackupDataUseCase();
      restoreDataUseCase = MockRestoreDataUseCase();
    });

    SettingsBloc buildBloc({
      BackupRecord? backupRecord,
      ImportTodayFigures? todayFigures,
    }) {
      return SettingsBloc(
        todayFigures: todayFigures,
        loadSettingsUseCase: MockLoadSettingsUseCase(),
        updateCurrencyUseCase: MockUpdateCurrencyUseCase(),
        updateNotificationSettingsUseCase:
            MockUpdateNotificationSettingsUseCase(),
        updateBiometricUseCase: MockUpdateBiometricUseCase(),
        biometricService: MockBiometricService(),
        exportDataUseCase: MockExportDataUseCase(),
        importDataUseCase: importDataUseCase,
        backupDataUseCase: backupDataUseCase,
        restoreDataUseCase: restoreDataUseCase,
        resetBudgetUseCase: resetBudgetUseCase,
        scheduleNotificationsUseCase: MockScheduleNotificationsUseCase(),
        backupRecord: backupRecord,
      );
    }

    Map<String, int> listenToBuses() {
      final counts = <String, int>{};
      for (final bus in [
        RefreshBuses.budgets,
        RefreshBuses.expenses,
        RefreshBuses.bills,
      ]) {
        counts[bus.name] = 0;
        final sub = bus.changes.listen(
          (_) => counts[bus.name] = counts[bus.name]! + 1,
        );
        addTearDown(sub.cancel);
      }
      return counts;
    }

    test('changing the budget amount tells budget listeners', () async {
      when(
        resetBudgetUseCase.resetBudgetAmount(20000),
      ).thenAnswer((_) async => const SettingsSuccess('b1'));
      final counts = listenToBuses();

      final bloc = buildBloc();
      bloc.add(const SettingsResetBudgetEvent(20000));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.infoMessage, 'Budget amount updated.');
      expect(counts, {'budgets': 1, 'expenses': 0, 'bills': 0});
      await bloc.close();
    });

    test('a rejected amount notifies nothing', () async {
      when(resetBudgetUseCase.resetBudgetAmount(0)).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.invalidData,
            message: 'Budget amount must be greater than zero.',
          ),
        ),
      );
      final counts = listenToBuses();

      final bloc = buildBloc();
      bloc.add(const SettingsResetBudgetEvent(0));
      await Future<void>.delayed(Duration.zero);

      expect(counts, {'budgets': 0, 'expenses': 0, 'bills': 0});
      await bloc.close();
    });

    test('a successful import tells every tab to re-read', () async {
      when(importDataUseCase.call('/data.json', json: true)).thenAnswer(
        (_) async => const SettingsSuccess(ImportReport(imported: 12)),
      );
      final counts = listenToBuses();
      // A data file carries Pay later tabs too; the bus also makes the tab
      // reminders re-schedule.
      var payLaterChanges = 0;
      final sub = RefreshBuses.payLater.changes.listen(
        (_) => payLaterChanges++,
      );
      addTearDown(sub.cancel);

      final bloc = buildBloc();
      bloc.add(const SettingsImportEvent(path: '/data.json', json: true));
      await bloc.stream.firstWhere((s) => s.importOutcome != null);

      // A JSON import ends on its result, read by the result sheet.
      expect(bloc.state.importOutcome?.report.imported, 12);
      expect(bloc.state.importOutcome?.json, isTrue);
      expect(bloc.state.importOutcome?.fileName, 'data.json');
      expect(counts, {'budgets': 1, 'expenses': 1, 'bills': 1});
      expect(payLaterChanges, 1);
      await bloc.close();
    });

    test('a previewed spreadsheet writes into the chosen budget', () async {
      final preview = CsvImportPreview(
        path: '/data.csv',
        rows: const [],
        skipped: const {},
        budgets: const [],
      );
      when(
        importDataUseCase.importPreview(preview, targetBudgetId: 'b2'),
      ).thenAnswer(
        (_) async => const SettingsSuccess(
          ImportReport(imported: 12, addedExpenseIds: ['e1'], undoable: true),
        ),
      );

      final bloc = buildBloc();
      bloc.add(
        SettingsImportEvent(
          path: '/data.csv',
          preview: preview,
          targetBudgetId: 'b2',
        ),
      );
      await bloc.stream.firstWhere((s) => s.importOutcome != null);

      verify(
        importDataUseCase.importPreview(preview, targetBudgetId: 'b2'),
      ).called(1);
      verifyNever(importDataUseCase.call(any, json: anyNamed('json')));
      expect(bloc.state.importOutcome?.json, isFalse);
      expect(bloc.state.importOutcome?.report.addedExpenseIds, ['e1']);
      expect(bloc.state.infoMessage, isNull);
      await bloc.close();
    });

    test('a data file reads today before and after it is written', () async {
      const before = TodayFigure(
        budgetId: 'b1',
        budgetName: 'December',
        currency: 'INR',
        daily: 868.18,
        leftToday: 568.18,
      );
      const after = TodayFigure(
        budgetId: 'b1',
        budgetName: 'December',
        currency: 'INR',
        daily: 770.90,
        leftToday: 470.90,
      );
      var written = false;
      when(importDataUseCase.call('/data.json', json: true)).thenAnswer((
        _,
      ) async {
        written = true;
        return const SettingsSuccess(ImportReport(imported: 12));
      });

      final bloc = buildBloc(
        todayFigures: ImportTodayFigures(
          active: () async => written ? after : before,
          withExpenses: (_, _) async => null,
        ),
      );
      bloc.add(const SettingsImportEvent(path: '/data.json', json: true));
      await bloc.stream.firstWhere((s) => s.importOutcome != null);

      expect(bloc.state.importOutcome?.todayBefore, before);
      expect(bloc.state.importOutcome?.todayAfter, after);
      await bloc.close();
    });

    test('Undo takes the imported expenses back out', () async {
      when(
        importDataUseCase.undo(['e1', 'e2']),
      ).thenAnswer((_) async => const SettingsSuccess(null));
      final counts = listenToBuses();

      final bloc = buildBloc();
      bloc.add(const SettingsUndoImportEvent(['e1', 'e2']));
      await bloc.stream.firstWhere((s) => s.infoMessage != null);

      verify(importDataUseCase.undo(['e1', 'e2'])).called(1);
      expect(
        bloc.state.infoMessage,
        'Import undone. 2 expenses taken back out.',
      );
      expect(counts, {'budgets': 1, 'expenses': 1, 'bills': 1});
      await bloc.close();
    });

    test('an import that fails says so, and ends on no outcome', () async {
      when(importDataUseCase.call('/data.json', json: true)).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(type: SettingsErrorType.invalidData, message: 'x'),
        ),
      );

      final bloc = buildBloc();
      bloc.add(const SettingsImportEvent(path: '/data.json', json: true));
      await bloc.stream.firstWhere((s) => s.errorMessage != null);

      expect(bloc.state.errorMessage, startsWith("This file couldn't be"));
      expect(bloc.state.importOutcome, isNull);
      await bloc.close();
    });

    group('an export is reported from what happened to the file', () {
      for (final (outcome, csv, message) in [
        (FileDeliveryOutcome.saved, true, 'Spreadsheet saved.'),
        (FileDeliveryOutcome.shared, true, 'Spreadsheet shared.'),
        (
          FileDeliveryOutcome.cancelled,
          true,
          'Spreadsheet not sent. Nothing was kept on this phone.',
        ),
        (
          FileDeliveryOutcome.handedOff,
          true,
          'Spreadsheet sent to the share sheet. Check it arrived where you '
              'sent it.',
        ),
        (FileDeliveryOutcome.saved, false, 'Data file saved.'),
      ]) {
        test('$outcome ${csv ? 'spreadsheet' : 'data file'}', () {
          expect(SettingsBloc.exportMessage(outcome, csv: csv), message);
        });
      }
    });

    group('UX-002: a backup is reported only once it reached the user', () {
      for (final (outcome, message) in [
        (
          FileDeliveryOutcome.saved,
          'Backup saved. Restore can open it from where you saved it.',
        ),
        (FileDeliveryOutcome.shared, 'Backup shared.'),
        (
          FileDeliveryOutcome.cancelled,
          'Backup not saved. Nothing was kept on this phone.',
        ),
      ]) {
        test('$outcome', () async {
          when(
            backupDataUseCase.call(destination: FileDestination.device),
          ).thenAnswer((_) async => SettingsSuccess(outcome));

          final bloc = buildBloc();
          bloc.add(const SettingsBackupEvent(FileDestination.device));
          await Future<void>.delayed(Duration.zero);

          expect(bloc.state.infoMessage, message);
          expect(bloc.state.isBusy, isFalse);
          await bloc.close();
        });
      }
    });

    group('the last backup, for the Tools tab', () {
      final at = DateTime(2026, 12, 3, 18, 30);

      for (final (outcome, recorded) in [
        (FileDeliveryOutcome.saved, true),
        (FileDeliveryOutcome.shared, true),
        (FileDeliveryOutcome.handedOff, false),
        (FileDeliveryOutcome.cancelled, false),
      ]) {
        test('$outcome ${recorded ? 'is' : 'is not'} recorded', () async {
          SharedPreferences.setMockInitialValues({});
          final record = BackupRecord(
            await SharedPreferences.getInstance(),
            clock: () => at,
          );
          when(
            backupDataUseCase.call(destination: FileDestination.device),
          ).thenAnswer((_) async => SettingsSuccess(outcome));

          final bloc = buildBloc(backupRecord: record);
          bloc.add(const SettingsBackupEvent(FileDestination.device));
          await Future<void>.delayed(Duration.zero);
          await Future<void>.delayed(Duration.zero);

          expect(bloc.state.lastBackupAt, recorded ? at : isNull);
          expect(record.lastBackupAt, recorded ? at : isNull);
          await bloc.close();
        });
      }
    });

    test(
      'UX-019: a shared backup passes its anchor to the share sheet',
      () async {
        const origin = Rect.fromLTWH(16, 500, 328, 72);
        when(
          backupDataUseCase.call(
            destination: FileDestination.share,
            shareOrigin: origin,
          ),
        ).thenAnswer(
          (_) async => const SettingsSuccess(FileDeliveryOutcome.shared),
        );

        final bloc = buildBloc();
        bloc.add(
          const SettingsBackupEvent(FileDestination.share, shareOrigin: origin),
        );
        await Future<void>.delayed(Duration.zero);

        expect(bloc.state.infoMessage, 'Backup shared.');
        await bloc.close();
      },
    );

    test('UX-003: an export picked for Restore says to use Import', () async {
      when(restoreDataUseCase.call('/export.json')).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.wrongFileKind,
            message: 'This is a Monivo export, not a backup.',
          ),
        ),
      );

      final bloc = buildBloc();
      bloc.add(const SettingsRestoreEvent('/export.json'));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.errorMessage, 'This is a Monivo export, not a backup.');
      await bloc.close();
    });

    test('an unreadable file explains what can be imported', () async {
      when(importDataUseCase.call('/data.json', json: true)).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.invalidData,
            message: 'Corrupted JSON file: FormatException: Unexpected end',
          ),
        ),
      );

      final bloc = buildBloc();
      bloc.add(const SettingsImportEvent(path: '/data.json', json: true));
      await Future<void>.delayed(Duration.zero);

      expect(
        bloc.state.errorMessage,
        startsWith("This file couldn't be imported."),
      );
      expect(bloc.state.errorMessage, isNot(contains('FormatException')));
      await bloc.close();
    });

    test('a failed import notifies nothing', () async {
      when(importDataUseCase.call('/data.json', json: true)).thenAnswer(
        (_) async => const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.importFailure,
            message: 'Bad',
          ),
        ),
      );
      final counts = listenToBuses();

      final bloc = buildBloc();
      bloc.add(const SettingsImportEvent(path: '/data.json', json: true));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.errorMessage, "Couldn't import the file. Try again.");
      expect(counts, {'budgets': 0, 'expenses': 0, 'bills': 0});
      await bloc.close();
    });
  });
}
