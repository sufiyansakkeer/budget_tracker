import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/change_motion.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/settings/domain/entities/settings_failure.dart';
import 'package:monivo/features/settings/domain/services/backup_service.dart';
import 'package:monivo/features/settings/domain/usecases/restore_data_usecase.dart';
import 'package:monivo/features/settings/presentation/widgets/restore_backup_flow.dart';
import 'package:monivo/features/settings/presentation/widgets/restore_backup_sheet.dart';

/// Finding 5: a restore ended with a hard pop and a snackbar while every
/// screen changed out of sight. Now it runs and ends in the sheet that
/// asked: the steps tick as each ends, the phone's counts turn muted while
/// they're replaced, then roll to the counted figures with a check each.
void main() {
  final now = DateTime(2026, 12, 9, 14, 5);
  final made = DateTime(2026, 12, 9, 13, 30);

  // The phone held a copy from Sun 22 Nov; the backup is from today.
  RestorePreview preview() => RestorePreview(
    backup: BackupSummary(
      createdAt: made,
      budgets: 4,
      expenses: 214,
      bills: 5,
      payLaterTabs: 3,
      newestExpense: DateTime(2026, 12, 9),
    ),
    phone: BackupSummary(
      createdAt: null,
      budgets: 3,
      expenses: 168,
      bills: 4,
      payLaterTabs: 2,
      newestExpense: DateTime(2026, 11, 22),
    ),
  );

  // Counted on the phone after the write.
  SettingsSuccess<RestoredData> written() => SettingsSuccess(
    RestoredData(
      backup: BackupMetadata(
        createdAt: made,
        appVersion: '1.0.5',
        schemaVersion: 10,
      ),
      phone: BackupSummary(
        createdAt: null,
        budgets: 4,
        expenses: 214,
        bills: 5,
        payLaterTabs: 3,
        newestExpense: DateTime(2026, 12, 9),
      ),
    ),
  );

  late Completer<SettingsResult<RestoredData>> reply;
  late void Function(RestoreStage stage) stage;
  RestoreSheetOutcome? outcome;

  Future<void> open(WidgetTester tester) async {
    reply = Completer();
    outcome = null;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                outcome = await RestoreBackupSheet.run(
                  context,
                  preview: preview(),
                  clock: () => now,
                  restore: (onStage) {
                    stage = onStage;
                    return reply.future;
                  },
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
  }

  /// How visible [f] is: every fade above it, multiplied; 0 when it
  /// isn't in the tree.
  double shown(WidgetTester tester, Finder f) {
    if (f.evaluate().isEmpty) return 0;
    return find
        .ancestor(of: f.first, matching: find.byType(FadeTransition))
        .evaluate()
        .map((e) => (e.widget as FadeTransition).opacity.value)
        .fold(1.0, (a, b) => a * b);
  }

  Future<void> pumpFor(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 20) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  final confirm = find.byKey(const Key('restoreConfirm'));
  final steps = find.byKey(const Key('restoreSteps'));
  final openToday = find.byKey(const Key('restoreOpenToday'));
  final compare = find.byKey(const Key('restoreCompare'));
  final tableChecks = find.descendant(
    of: compare,
    matching: find.byIcon(Icons.check_rounded),
  );
  Finder title(String text) => find.descendant(
    of: find.byKey(const Key('restoreSheet')),
    matching: find.text(text),
  );

  /// Restore tapped, the file read and the data being written, the steps
  /// on screen.
  Future<void> toWriting(WidgetTester tester) async {
    await tester.tap(confirm);
    await tester.pump();
    stage(RestoreStage.reading);
    await pumpFor(tester, 340);
    stage(RestoreStage.replacing);
    await pumpFor(tester, 220);
  }

  testWidgets('Restore answers on the tap; steps wait 300 ms; the sheet '
      'holds while it works', (tester) async {
    await open(tester);
    await tester.tap(confirm);
    await tester.pump();
    stage(RestoreStage.reading);
    await pumpFor(tester, 200);

    // The label says it at once; Cancel and Close have gone.
    expect(shown(tester, find.text(RestoreBackupSheet.restoring)), 1);
    expect(shown(tester, find.text('Restore')), 0);
    expect(find.byKey(const Key('restoreCancel')).hitTestable(), findsNothing);
    expect(find.byKey(const Key('sheetClose')).hitTestable(), findsNothing);
    expect(shown(tester, steps), 0, reason: 'a quick restore never flashes');

    await pumpFor(tester, 320);
    expect(shown(tester, steps), 1);

    // Back, the barrier and a swipe can't close it mid-write.
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(5, 5));
    await pumpFor(tester, 300);
    expect(find.byKey(const Key('restoreSheet')), findsOneWidget);

    // The write: the phone's heading says so and its counts turn muted.
    stage(RestoreStage.replacing);
    await pumpFor(tester, 200);
    expect(shown(tester, find.text(RestoreBackupSheet.replacingHead)), 1);
    final muted = Theme.of(
      tester.element(compare),
    ).colorScheme.onSurfaceVariant;
    expect(
      tester.widget<RollingText>(find.byType(RollingText).first).style.color,
      muted,
    );

    reply.complete(written());
    await pumpFor(tester, 1200);
    await tester.pumpAndSettle();
  });

  testWidgets('written: the counts turn over to the counted figures, each '
      'with a check, then Open Today', (tester) async {
    await open(tester);
    await toWriting(tester);
    stage(RestoreStage.figures);
    await pumpFor(tester, 100);
    reply.complete(written());
    await tester.pump();

    // The dwell: the last tick is seen before anything else moves.
    await pumpFor(tester, 160);
    expect(shown(tester, title(RestoreBackupSheet.title)), 1);
    expect(shown(tester, steps), 1);

    // Mid-way: the title has turned, the actions aren't there yet.
    await pumpFor(tester, 300);
    expect(find.text(RestoreBackupSheet.restoredTitle), findsOneWidget);
    expect(openToday.hitTestable(), findsNothing);
    // The counts are rolling digit by digit (the app's roll).
    expect(
      find.descendant(of: compare, matching: find.byType(PaintShift)),
      findsWidgets,
    );

    await pumpFor(tester, 700);
    await tester.pumpAndSettle();
    expect(shown(tester, title(RestoreBackupSheet.restoredTitle)), 1);
    expect(shown(tester, steps), 0);
    // Both columns read the same: the phone's, counted after the write.
    expect(
      find.descendant(of: compare, matching: find.text('214')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: compare, matching: find.text('168')),
      findsNothing,
    );
    expect(
      find.descendant(of: compare, matching: find.text('Today')),
      findsNWidgets(2),
    );
    expect(tableChecks, findsNWidgets(5));
    for (final e in tableChecks.evaluate()) {
      expect(shown(tester, find.byElementPredicate((x) => x == e)), 1);
    }
    expect(
      find.bySemanticsLabel(
        'Expenses: 214 on this phone, was 168. Same as the backup',
      ),
      findsOneWidget,
    );
    expect(shown(tester, find.byKey(const Key('restoreEndLine'))), 1);
    expect(
      find.textContaining('This phone now matches the backup from'),
      findsOneWidget,
    );
    expect(shown(tester, find.text(RestoreBackupSheet.appLockKept)), 1);

    await tester.tap(openToday.hitTestable());
    await tester.pumpAndSettle();
    expect(outcome, RestoreSheetOutcome.openToday);
  });

  testWidgets('a tap during the ending settles it at once', (tester) async {
    await open(tester);
    await toWriting(tester);
    reply.complete(written());
    await tester.pump();
    await pumpFor(tester, 360);
    expect(openToday.hitTestable(), findsNothing);

    await tester.tapAt(tester.getCenter(compare));
    await tester.pump();
    await tester.pump();
    expect(openToday.hitTestable(), findsOneWidget);
    expect(shown(tester, openToday), 1);
    expect(shown(tester, title(RestoreBackupSheet.restoredTitle)), 1);
    expect(
      find.descendant(of: compare, matching: find.text('214')),
      findsNWidgets(2),
    );
    for (final e in tableChecks.evaluate()) {
      expect(shown(tester, find.byElementPredicate((x) => x == e)), 1);
    }
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion: the steps still wait and tick, the dwell '
      'stays, then the ending is there at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester);

    await tester.tap(confirm);
    await tester.pump();
    stage(RestoreStage.reading);
    await pumpFor(tester, 200);
    expect(shown(tester, steps), 0);
    await pumpFor(tester, 120);
    expect(shown(tester, steps), 1, reason: 'shown at once, no fade');

    stage(RestoreStage.replacing);
    await tester.pump();
    reply.complete(written());
    await tester.pump();
    await pumpFor(tester, 120);
    // The dwell holds the last tick.
    expect(shown(tester, title(RestoreBackupSheet.title)), 1);
    expect(shown(tester, steps), 1);

    await pumpFor(tester, 100);
    expect(shown(tester, title(RestoreBackupSheet.restoredTitle)), 1);
    expect(find.text(RestoreBackupSheet.title), findsNothing);
    expect(shown(tester, steps), 0);
    expect(openToday.hitTestable(), findsOneWidget);
    expect(shown(tester, openToday), 1);
    expect(
      find.descendant(of: compare, matching: find.text('214')),
      findsNWidgets(2),
    );
    for (final e in tableChecks.evaluate()) {
      expect(shown(tester, find.byElementPredicate((x) => x == e)), 1);
    }
  });

  testWidgets('a quick restore never shows its steps', (tester) async {
    await open(tester);
    await tester.tap(confirm);
    await tester.pump();
    stage(RestoreStage.reading);
    stage(RestoreStage.replacing);
    stage(RestoreStage.figures);
    await pumpFor(tester, 60);
    reply.complete(written());
    for (var t = 0; t < 900; t += 20) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(shown(tester, steps), 0);
    }
    await tester.pumpAndSettle();
    expect(openToday.hitTestable(), findsOneWidget);
  });

  testWidgets('a failure keeps both columns and says once that nothing '
      'changed', (tester) async {
    await open(tester);
    await toWriting(tester);
    reply.complete(
      const SettingsError(
        SettingsFailure(
          type: SettingsErrorType.restoreFailure,
          message: 'Failed to restore backup: disk I/O error',
        ),
      ),
    );
    await tester.pump();
    await pumpFor(tester, 400);

    expect(shown(tester, title(RestoreBackupSheet.failedTitle)), 1);
    expect(
      find.text('This phone couldn’t write the backup’s data.'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Nothing on this phone changed. It still has 3 budgets, 168 '
        'expenses, 4 bills and 2 Pay later tabs.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    // The phone column is as it was, in ink, with no checks.
    expect(shown(tester, find.text(RestoreBackupSheet.replacingHead)), 0);
    expect(
      find.descendant(of: compare, matching: find.text('168')),
      findsOneWidget,
    );
    final ink = Theme.of(tester.element(compare)).colorScheme.onSurface;
    expect(
      tester.widget<RollingText>(find.byType(RollingText).first).style.color,
      ink,
    );
    for (final e in tableChecks.evaluate()) {
      expect(shown(tester, find.byElementPredicate((x) => x == e)), 0);
    }

    await tester.tap(find.byKey(const Key('restoreChooseAgain')));
    await tester.pumpAndSettle();
    expect(outcome, RestoreSheetOutcome.chooseAgain);
  });

  testWidgets('a file that can no longer be read says so', (tester) async {
    await open(tester);
    await tester.tap(confirm);
    await tester.pump();
    stage(RestoreStage.reading);
    reply.complete(
      const SettingsError(
        SettingsFailure(type: SettingsErrorType.invalidData, message: 'x'),
      ),
    );
    await tester.pump();
    await pumpFor(tester, 400);
    expect(find.textContaining('The file couldn’t be read.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('restoreFailedClose')));
    await tester.pumpAndSettle();
    expect(outcome, RestoreSheetOutcome.cancelled);
  });

  testWidgets('keys and focus traversal during the restore neither close '
      'the sheet nor reach hidden buttons', (tester) async {
    await open(tester);
    // Cancel has the focus before Restore is tapped.
    await tester.tap(confirm);
    await tester.pump();
    stage(RestoreStage.reading);
    await pumpFor(tester, 340);
    stage(RestoreStage.replacing);
    await tester.pump();

    final hidden = [
      'restoreCancel',
      'sheetClose',
      'restoreDone',
      'restoreOpenToday',
      'restoreBackUpFirst',
    ];
    bool focusInHidden() {
      final focused = FocusManager.instance.primaryFocus?.context;
      if (focused == null) return false;
      return hidden.any(
        (k) => find
            .ancestor(
              of: find.byElementPredicate((e) => e == focused),
              matching: find.byKey(Key(k)),
            )
            .evaluate()
            .isNotEmpty,
      );
    }

    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.tab,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.tab,
      LogicalKeyboardKey.select,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.escape,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump(const Duration(milliseconds: 50));
      expect(focusInHidden(), isFalse, reason: '$key');
    }
    await pumpFor(tester, 300);
    expect(find.byKey(const Key('restoreSheet')), findsOneWidget);
    expect(outcome, isNull);

    reply.complete(written());
    await pumpFor(tester, 1200);
    await tester.pumpAndSettle();
  });

  testWidgets('the ending builds the sheet only on its beats', (tester) async {
    await open(tester);
    await toWriting(tester);
    reply.complete(written());
    await tester.pump();
    final sheet = find.byKey(const Key('restoreSheet'));
    var builds = 0;
    Widget? last = tester.widget(sheet);
    for (var t = 0; t < 900; t += 8) {
      await tester.pump(const Duration(milliseconds: 8));
      final now = tester.widget(sheet);
      if (!identical(now, last)) builds++;
      last = now;
    }
    // The dwell's end, five rows, five checks (one shared with a row) and
    // the actions: 11 beats, not a build a frame.
    expect(builds, lessThanOrEqualTo(11));
    expect(builds, greaterThanOrEqualTo(5));
    await tester.pumpAndSettle();
  });

  testWidgets('Choose the file again picks again', (tester) async {
    var picks = 0;
    var restores = 0;
    RestoreSheetOutcome? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await RestoreBackupFlow.pickAndRestore(
                  context,
                  pickFile: () async => picks++ < 2 ? '/picked.json' : null,
                  preview: (_) async => SettingsSuccess(preview()),
                  restore: (path, onStage) async {
                    restores++;
                    onStage(RestoreStage.reading);
                    return const SettingsError(
                      SettingsFailure(
                        type: SettingsErrorType.invalidData,
                        message: 'x',
                      ),
                    );
                  },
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
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('restoreChooseAgain')));
    await tester.pumpAndSettle();
    // Picked again: the same question, for the new file.
    expect(picks, 2);
    expect(find.text(RestoreBackupSheet.title), findsOneWidget);
    await tester.tap(find.byKey(const Key('restoreCancel')));
    await tester.pumpAndSettle();
    expect(restores, 1);
    expect(result, RestoreSheetOutcome.cancelled);
  });
}
