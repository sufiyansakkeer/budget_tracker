import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/settings/domain/entities/app_settings.dart';
import 'package:monivo/features/settings/domain/entities/settings_failure.dart';
import 'package:monivo/features/settings/domain/services/backup_service.dart';
import 'package:monivo/features/settings/domain/usecases/restore_data_usecase.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_event.dart';

import 'settings_bloc_test.mocks.dart';

class _NoBackupService extends Fake implements BackupService {}

/// Says every stage, then answers [result].
class _StagedRestore extends RestoreDataUseCase {
  final SettingsResult<RestoredData> result;

  _StagedRestore(this.result) : super(backupService: _NoBackupService());

  @override
  Future<SettingsResult<RestoredData>> restoreInStages(
    String path, {
    required void Function(RestoreStage stage) onStage,
  }) async {
    onStage(RestoreStage.reading);
    if (result is SettingsError) return result;
    onStage(RestoreStage.replacing);
    onStage(RestoreStage.figures);
    return result;
  }
}

/// A restore run from its sheet: the stages and the result go to the
/// sheet, and no snackbar repeats its ending.
void main() {
  provideDummy<SettingsResult<void>>(const SettingsSuccess(null));
  provideDummy<SettingsResult<AppSettings>>(
    const SettingsSuccess(AppSettings()),
  );

  SettingsBloc build(RestoreDataUseCase restore) {
    final load = MockLoadSettingsUseCase();
    when(
      load.call(),
    ).thenAnswer((_) async => const SettingsSuccess(AppSettings()));
    final schedule = MockScheduleNotificationsUseCase();
    when(
      schedule.call(any),
    ).thenAnswer((_) async => const SettingsSuccess(null));
    return SettingsBloc(
      loadSettingsUseCase: load,
      updateCurrencyUseCase: MockUpdateCurrencyUseCase(),
      updateNotificationSettingsUseCase:
          MockUpdateNotificationSettingsUseCase(),
      updateBiometricUseCase: MockUpdateBiometricUseCase(),
      biometricService: MockBiometricService(),
      exportDataUseCase: MockExportDataUseCase(),
      importDataUseCase: MockImportDataUseCase(),
      backupDataUseCase: MockBackupDataUseCase(),
      restoreDataUseCase: restore,
      resetBudgetUseCase: MockResetBudgetUseCase(),
      scheduleNotificationsUseCase: schedule,
    );
  }

  test(
    'a restore with a reply says its stages and answers, no message',
    () async {
      final written = SettingsSuccess(
        RestoredData(
          backup: BackupMetadata(
            createdAt: DateTime(2026, 12, 9, 13, 30),
            appVersion: '1.0.5',
            schemaVersion: 10,
          ),
          phone: const BackupSummary(
            createdAt: null,
            budgets: 4,
            expenses: 214,
            bills: 5,
          ),
        ),
      );
      var budgetsRead = 0;
      final sub = RefreshBuses.budgets.changes.listen((_) => budgetsRead++);
      addTearDown(sub.cancel);
      final bloc = build(_StagedRestore(written));
      addTearDown(bloc.close);
      final heard = <RestoreStage>[];
      final reply = Completer<SettingsResult<RestoredData>>();

      bloc.add(
        SettingsRestoreEvent('/backup.json', onStage: heard.add, reply: reply),
      );
      final result = await reply.future;

      expect(result, same(written));
      expect(heard, RestoreStage.values);
      expect(budgetsRead, 1);
      expect(bloc.state.isBusy, isFalse);
      expect(bloc.state.infoMessage, isNull);
    },
  );

  test('a failed restore with a reply answers the error, no message', () async {
    final bloc = build(
      _StagedRestore(
        const SettingsError(
          SettingsFailure(type: SettingsErrorType.invalidData, message: 'x'),
        ),
      ),
    );
    addTearDown(bloc.close);
    final reply = Completer<SettingsResult<RestoredData>>();

    bloc.add(SettingsRestoreEvent('/backup.json', reply: reply));
    final result = await reply.future;

    expect(result, isA<SettingsError<RestoredData>>());
    expect(bloc.state.isBusy, isFalse);
    expect(bloc.state.errorMessage, isNull);
  });
}
