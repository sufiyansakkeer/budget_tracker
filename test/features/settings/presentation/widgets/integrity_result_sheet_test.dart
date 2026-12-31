import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/services/database_integrity_service.dart';
import 'package:monivo/core/files/file_delivery_service.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/settings/domain/entities/settings_failure.dart';
import 'package:monivo/features/settings/presentation/widgets/integrity_result_sheet.dart';
import 'package:monivo/features/settings/presentation/widgets/restore_backup_sheet.dart';

/// The records check named records by table and id, and gave no way to act
/// on them. It now names them as the app does, says what each break means,
/// and offers one fix each, with a backup first.
void main() {
  final taxi = IntegrityIssue(
    table: 'expenses',
    description: 'Expense references a missing budget',
    entityId: 'expense-1',
    problem: IntegrityProblem.expenseBudgetGone,
    name: 'Taxi',
    amount: 240,
    currency: 'INR',
    date: DateTime(2026, 10, 17),
  );
  const broadband = IntegrityIssue(
    table: 'bills',
    description: 'Bill references a missing budget',
    entityId: 'bill-1',
    problem: IntegrityProblem.billBudgetGone,
    name: 'Broadband',
    amount: 799,
    currency: 'INR',
  );

  Future<List<String>> showSheet(
    WidgetTester tester,
    List<IntegrityIssue> issues, {
    RestoreBackUp? backUp,
    MoveOrphanExpense? moveExpense,
  }) async {
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => IntegrityResultSheet.show(
                context,
                IntegrityCheckResult(
                  passed: issues.isEmpty,
                  issues: issues,
                  checkedAt: DateTime(2026, 11, 5, 9, 30),
                ),
                backUp: backUp,
                moveExpense: moveExpense,
                open: opened.add,
              ),
              child: const Text('Check'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('each record is named as the app names it, with what the '
      'break means', (tester) async {
    await showSheet(tester, [taxi, broadband]);

    expect(find.text(IntegrityResultSheet.title), findsOneWidget);
    expect(find.text('2 records need a look'), findsOneWidget);
    expect(
      find.text('Back up before you fix them, so nothing is lost.'),
      findsOneWidget,
    );
    expect(find.textContaining('Taxi ₹240, Sat 17 Oct'), findsOneWidget);
    expect(
      find.text('Its budget was deleted, so no budget counts it.'),
      findsOneWidget,
    );
    expect(find.text('Broadband ₹799, bill'), findsOneWidget);
    expect(
      find.text('Linked to a budget that was deleted, so it isn’t set aside.'),
      findsOneWidget,
    );
    // No table names or ids.
    expect(find.textContaining('expense-1'), findsNothing);
    expect(find.textContaining('references'), findsNothing);
  });

  testWidgets('Open bill goes to the bill', (tester) async {
    final opened = await showSheet(tester, [broadband]);

    await tester.tap(find.text('Open bill'));
    await tester.pumpAndSettle();

    expect(opened, ['/app/bills/bill-1']);
    expect(find.text(IntegrityResultSheet.title), findsNothing);
  });

  testWidgets('Move to a budget fixes the row in place', (tester) async {
    final moves = <String>[];
    await showSheet(
      tester,
      [taxi],
      moveExpense: (_, issue) async {
        moves.add(issue.entityId);
        return true;
      },
    );

    await tester.tap(find.text('Move to a budget'));
    await tester.pumpAndSettle();

    expect(moves, ['expense-1']);
    expect(find.text('Moved. A budget counts it now.'), findsOneWidget);
    expect(find.text('Move to a budget'), findsNothing);
  });

  group('a moved row changes in place', () {
    const moved = 'Moved. A budget counts it now.';
    const meaning = 'Its budget was deleted, so no budget counts it.';

    Future<void> move(WidgetTester tester) async {
      await showSheet(tester, [taxi], moveExpense: (_, _) async => true);
      await tester.tap(find.text('Move to a budget'));
      await tester.pump();
      await tester.pump();
    }

    double opacityOf(WidgetTester tester, Finder finder) => tester
        .widget<FadeTransition>(
          find
              .ancestor(of: finder, matching: find.byType(FadeTransition))
              .first,
        )
        .opacity
        .value;

    testWidgets('the line cross-fades as the button fades out', (tester) async {
      await move(tester);
      await tester.pump(const Duration(milliseconds: 16));
      final buttonHeight = tester
          .getSize(find.byKey(const Key('integrityFix_expense-1')))
          .height;
      await tester.pump(const Duration(milliseconds: 60));

      // Mid-fade: the old line leaving over the new one, the button fading
      // and out of reach.
      expect(find.text(meaning), findsOneWidget);
      expect(find.text(moved), findsOneWidget);
      final button = find.byKey(const Key('integrityFix_expense-1'));
      expect(button, findsOneWidget);
      final buttonOpacity = opacityOf(tester, button);
      expect(buttonOpacity, inExclusiveRange(0, 1));
      expect(opacityOf(tester, find.text(moved)), inExclusiveRange(0, 1));
      expect(
        tester.getSize(find.byType(AnimatedSize)).height,
        inExclusiveRange(0, buttonHeight),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(meaning), findsNothing);
      expect(find.text(moved), findsOneWidget);
      expect(button, findsNothing);
      expect(find.text('Move to a budget'), findsNothing);
    });

    testWidgets('with reduced motion it changes at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await move(tester);

      expect(find.text(meaning), findsNothing);
      expect(find.text(moved), findsOneWidget);
      expect(find.text('Move to a budget'), findsNothing);
      expect(find.byType(AnimatedSize), findsNothing);
    });
  });

  testWidgets('Back up now, then says it is backed up', (tester) async {
    var backups = 0;
    await showSheet(
      tester,
      [taxi],
      backUp: (_) async {
        backups++;
        return const SettingsSuccess(FileDeliveryOutcome.saved);
      },
    );

    await tester.tap(find.byKey(const Key('integrityBackUpNow')));
    await tester.pumpAndSettle();

    expect(backups, 1);
    expect(find.text('Backed up just now'), findsOneWidget);
    expect(find.byKey(const Key('integrityBackUpNow')), findsNothing);
  });

  testWidgets('the backup ends by fading to its line as the button fades '
      'out', (tester) async {
    await showSheet(tester, [
      taxi,
    ], backUp: (_) async => const SettingsSuccess(FileDeliveryOutcome.saved));
    await tester.tap(find.byKey(const Key('integrityBackUpNow')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final line = find.text('Backed up just now');
    final fade = tester.widget<FadeTransition>(
      find.ancestor(of: line, matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    expect(find.byKey(const Key('integrityBackUpNow')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(line, findsOneWidget);
    expect(find.byKey(const Key('integrityBackUpNow')), findsNothing);
  });

  testWidgets('a backup that went nowhere says nothing changed', (
    tester,
  ) async {
    await showSheet(
      tester,
      [taxi],
      backUp: (_) async => const SettingsSuccess(FileDeliveryOutcome.cancelled),
    );

    await tester.tap(find.byKey(const Key('integrityBackUpNow')));
    await tester.pumpAndSettle();

    expect(find.text('Backup not saved. Nothing has changed.'), findsOne);
    expect(find.byKey(const Key('integrityBackUpNow')), findsOneWidget);
  });

  testWidgets('a clean check says so', (tester) async {
    await showSheet(tester, const []);
    expect(find.text('Everything looks good'), findsOneWidget);
  });
}
