import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/settings/domain/entities/settings_failure.dart';
import 'package:monivo/features/settings/domain/services/backup_service.dart';
import 'package:monivo/features/settings/presentation/widgets/restore_backup_flow.dart';
import 'package:monivo/features/settings/presentation/widgets/restore_backup_sheet.dart';
import 'package:monivo/features/settings/presentation/widgets/restore_refused_dialog.dart';
import 'package:monivo/core/files/file_delivery_service.dart';
import 'package:monivo/core/theme/app_theme.dart';

/// UX-041: the Restore question said nothing about the picked file. Now
/// it sets the backup beside this phone, says what a restore would lose,
/// and offers a backup first.
void main() {
  final now = DateTime(2026, 12, 11, 10);
  final backupMade = DateTime(2026, 10, 3, 14, 30);

  RestorePreview previewOf({
    int lostExpenses = 181,
    DateTime? phoneLastWrite,
  }) => RestorePreview(
    backup: BackupSummary(
      createdAt: backupMade,
      budgets: 2,
      expenses: 231,
      bills: 1,
      payLaterTabs: 0,
      newestExpense: DateTime(2026, 10, 3),
    ),
    phone: BackupSummary(
      createdAt: null,
      budgets: 5,
      expenses: 412,
      bills: 2,
      payLaterTabs: 2,
      newestExpense: now,
    ),
    lostExpenses: lostExpenses,
    lostBills: lostExpenses == 0 ? 0 : 1,
    lostPayLaterTabs: lostExpenses == 0 ? 0 : 2,
    lostBudgets: lostExpenses == 0 ? 0 : 3,
    phoneLastWrite: phoneLastWrite ?? DateTime(2026, 12, 10, 20),
  );

  Future<String? Function()> Function() start(
    WidgetTester tester, {
    required SettingsResult<RestorePreview> preview,
    RestoreBackUp? backUp,
    DateTime? lastBackupAt,
  }) {
    String? path;
    return () async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  path = await RestoreBackupFlow.pickAndConfirm(
                    context,
                    pickFile: () async => '/picked.json',
                    preview: (_) async => preview,
                    backUp: backUp,
                    lastBackupAt: lastBackupAt,
                    clock: () => now,
                  );
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      return () => path;
    };
  }

  testWidgets('the picker offers every file, whatever type the phone gave '
      'it', (tester) async {
    final picker = _RecordingFilePicker();
    FilePicker.platform = picker;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => RestoreBackupFlow.pickAndConfirm(
              context,
              preview: (_) async => SettingsSuccess(previewOf()),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    expect(picker.type, FileType.any);
    expect(picker.extensions, isNull);
  });

  testWidgets('the sheet sets the backup beside this phone', (tester) async {
    await start(tester, preview: SettingsSuccess(previewOf()))();

    expect(find.text(RestoreBackupSheet.title), findsOneWidget);
    expect(find.text(RestoreBackupSheet.replaces), findsOneWidget);
    expect(
      find.bySemanticsLabel('Budgets: 5 on this phone, 2 in the backup'),
      findsOneWidget,
    );
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('an older backup cautions, with Back up first filled', (
    tester,
  ) async {
    var backedUp = 0;
    await start(
      tester,
      preview: SettingsSuccess(previewOf()),
      backUp: (_) async {
        backedUp++;
        return const SettingsSuccess(FileDeliveryOutcome.cancelled);
      },
    )();

    expect(
      find.text('Everything added after Sat 3 Oct would be lost'),
      findsOneWidget,
    );
    expect(
      find.text('181 expenses, 1 bill, 2 Pay later tabs and 3 budgets.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('restoreBackUpFirst')), findsOneWidget);
    expect(find.byKey(const Key('restoreConfirm')), findsNothing);

    // A cancelled share says so in the caution, and nothing restores.
    await tester.tap(find.byKey(const Key('restoreBackUpFirst')));
    await tester.pumpAndSettle();
    expect(backedUp, 1);
    expect(find.text(RestoreBackupSheet.notSaved), findsOneWidget);
    expect(find.byKey(const Key('restoreBackUpFirst')), findsOneWidget);
  });

  testWidgets('once backed up, Restore is the ink button beside Cancel', (
    tester,
  ) async {
    final run = start(
      tester,
      preview: SettingsSuccess(previewOf()),
      backUp: (_) async => const SettingsSuccess(FileDeliveryOutcome.shared),
    );
    final path = await run();
    await tester.tap(find.byKey(const Key('restoreBackUpFirst')));
    await tester.pumpAndSettle();

    expect(find.text('Backup shared.'), findsOneWidget);
    expect(find.byKey(const Key('restoreBackUpFirst')), findsNothing);
    expect(find.byKey(const Key('restoreCaution')), findsNothing);
    final cancel = tester.widget<TextButton>(
      find.byKey(const Key('restoreCancel')),
    );
    expect(cancel.focusNode?.hasFocus, isTrue);

    await tester.tap(find.byKey(const Key('restoreConfirm')));
    await tester.pumpAndSettle();
    expect(path(), '/picked.json');
  });

  testWidgets('Restore without a backup restores the picked file', (
    tester,
  ) async {
    String? path;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  path = await RestoreBackupFlow.pickAndConfirm(
                    context,
                    pickFile: () async => '/picked.json',
                    preview: (_) async => SettingsSuccess(previewOf()),
                    backUp: (_) async => null,
                    clock: () => now,
                  ),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('restoreWithoutBackup')));
    await tester.pumpAndSettle();
    expect(path, '/picked.json');
  });

  testWidgets('a backup made after the newest change has no caution', (
    tester,
  ) async {
    await start(
      tester,
      preview: SettingsSuccess(previewOf()),
      backUp: (_) async => null,
      lastBackupAt: DateTime(2026, 12, 11, 9),
    )();

    expect(find.byKey(const Key('restoreCaution')), findsNothing);
    expect(find.byKey(const Key('restoreBackUpFirst')), findsNothing);
    expect(find.byKey(const Key('restoreConfirm')), findsOneWidget);
  });

  testWidgets('cancelling restores nothing', (tester) async {
    String? path = 'unset';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  path = await RestoreBackupFlow.pickAndConfirm(
                    context,
                    pickFile: () async => '/picked.json',
                    preview: (_) async =>
                        SettingsSuccess(previewOf(lostExpenses: 0)),
                    clock: () => now,
                  ),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('restoreCancel')));
    await tester.pumpAndSettle();
    expect(path, isNull);
  });

  group('U-28: a refused file waits in a dialog', () {
    testWidgets('a newer backup names both versions and offers Update', (
      tester,
    ) async {
      const failure = SettingsFailure(
        type: SettingsErrorType.unsupportedSchema,
        message:
            'It was made with Monivo 1.1.0. This phone has 1.0.5. Update '
            'Monivo, then restore it.',
      );
      var updates = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => RestoreRefusedDialog.show(
                  context,
                  failure,
                  onUpdate: () => updates++,
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(find.text(RestoreRefusedDialog.newerTitle), findsOneWidget);
      expect(find.text(failure.message), findsOneWidget);
      expect(find.text(RestoreRefusedDialog.nothingChanged), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);

      // It waits: no timer takes it away.
      await tester.pump(const Duration(seconds: 10));
      expect(find.byKey(const Key('restoreRefused')), findsOneWidget);

      await tester.tap(find.byKey(const Key('restoreUpdateMonivo')));
      await tester.pumpAndSettle();
      expect(updates, 1);
      expect(find.byKey(const Key('restoreRefused')), findsNothing);
    });

    testWidgets('a damaged file is refused before the question', (
      tester,
    ) async {
      final run = start(
        tester,
        preview: const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.invalidData,
            message: 'Backup validation failed',
          ),
        ),
      );
      await run();

      expect(find.text(RestoreBackupSheet.title), findsNothing);
      expect(find.text('This file can’t be restored'), findsOneWidget);
      expect(find.text(RestoreRefusedDialog.nothingChanged), findsOneWidget);
      expect(find.byKey(const Key('restoreUpdateMonivo')), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('restoreRefused')), findsNothing);
    });

    testWidgets('an export keeps its own words', (tester) async {
      await start(
        tester,
        preview: const SettingsError(
          SettingsFailure(
            type: SettingsErrorType.wrongFileKind,
            message:
                'This is a Monivo export, not a backup. Use Import data '
                'for it. Nothing was changed.',
          ),
        ),
      )();

      expect(find.text('This is an export, not a backup'), findsOneWidget);
      expect(
        find.text(
          'This is a Monivo export, not a backup. Use Import data for it.',
        ),
        findsOneWidget,
      );
      expect(find.text(RestoreRefusedDialog.nothingChanged), findsOneWidget);
    });
  });

  group('UX-109: the restore holds the app until it ends', () {
    Future<Completer<void>> start(WidgetTester tester) async {
      final done = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  RestoreBackupFlow.showProgressUntil(context, done.future),
              child: const Text('restore'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('restore'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return done;
    }

    final dialog = find.byKey(const Key('restoreProgressDialog'));

    testWidgets('Back and the barrier leave it up; the end closes it', (
      tester,
    ) async {
      final done = await start(tester);
      expect(dialog, findsOneWidget);
      expect(
        find.text('Restoring your backup… Keep Monivo open.'),
        findsOneWidget,
      );

      await tester.tapAt(const Offset(5, 5));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 400));
      expect(dialog, findsOneWidget);
      expect(find.text('restore').hitTestable(), findsNothing);

      done.complete();
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.text('restore').hitTestable(), findsOneWidget);
    });

    testWidgets('a failed wait still closes it', (tester) async {
      final done = await start(tester);
      done.completeError(StateError('No element'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
    });
  });
}

/// Records what it was asked for and picks nothing.
class _RecordingFilePicker extends FilePicker {
  FileType? type;
  List<String>? extensions;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    this.type = type;
    extensions = allowedExtensions;
    return null;
  }
}
