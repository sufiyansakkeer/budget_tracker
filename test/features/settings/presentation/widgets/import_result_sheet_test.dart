import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/settings/domain/entities/import_report.dart';
import 'package:monivo/features/settings/domain/services/import_today_figures.dart';
import 'package:monivo/features/settings/presentation/widgets/import_result_sheet.dart';

/// A data file's import ended on a 4 s notice that read as a failure and
/// counted expenses only. It now ends on a sheet that says what came in,
/// where it went, what it did to today, and offers Undo when it can.
void main() {
  final now = DateTime(2026, 12, 11, 10);

  ImportedGroup into(String id, String name, List<int> days, double total) =>
      ImportedGroup(
        budgetId: id,
        budgetName: name,
        currency: 'INR',
        dates: [for (final d in days) DateTime(2026, 12, d)],
        total: total,
      );

  TodayFigure figure(double daily, double left) => TodayFigure(
    budgetId: 'dec',
    budgetName: 'December',
    currency: 'INR',
    daily: daily,
    leftToday: left,
  );

  Future<bool? Function()> show(
    WidgetTester tester,
    ImportReport report, {
    String fileName = 'monivo_export_2026-12-08.json',
    TodayFigure? before,
    TodayFigure? after,
  }) async {
    bool? undo;
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(720, 2400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => undo = await ImportResultSheet.show(
                context,
                report: report,
                fileName: fileName,
                todayBefore: before,
                todayAfter: after,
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
    return () => undo;
  }

  group('the title says the result', () {
    test('a file of expenses', () {
      expect(
        ImportResultSheet.title(const ImportReport(imported: 14)),
        '14 expenses imported',
      );
    });

    test('a file of other kinds, counted by kind', () {
      expect(
        ImportResultSheet.title(
          const ImportReport(
            duplicates: 41,
            budgets: ImportedKind(added: ['Goa trip'], updated: ['Personal']),
            bills: ImportedKind(added: ['Gym', 'Internet']),
            payLaterTabs: ImportedKind(added: ['Office canteen']),
            categories: ImportedKind(added: ['Pets']),
          ),
        ),
        '1 budget, 2 bills and 1 tab added',
      );
    });

    test('updates only', () {
      expect(
        ImportResultSheet.title(
          const ImportReport(budgets: ImportedKind(updated: ['Personal'])),
        ),
        '1 budget updated',
      );
    });

    test('truly nothing', () {
      expect(
        ImportResultSheet.title(const ImportReport(duplicates: 41)),
        ImportResultSheet.nothingNew,
      );
      expect(
        ImportResultSheet.isNothing(const ImportReport(duplicates: 41)),
        isTrue,
      );
    });
  });

  test('a spreadsheet notice gives the count and total', () {
    expect(
      ImportResultSheet.csvNotice(
        ImportReport(
          imported: 12,
          groups: [
            into('dec', 'December', [2, 8], 2140),
          ],
        ),
      ),
      '12 expenses ₹2,140 imported',
    );
  });

  testWidgets('a file of expenses: a row per budget, today, and Undo', (
    tester,
  ) async {
    final undo = await show(
      tester,
      ImportReport(
        imported: 14,
        duplicates: 41,
        addedExpenseIds: List.generate(14, (i) => 'e$i'),
        undoable: true,
        groups: [
          into('dec', 'December', [2, 3, 4, 5, 6, 7, 8], 2140),
          into('personal', 'Personal', [4, 5], 450),
        ],
      ),
      before: figure(868.18, 568.18),
      after: figure(770.90, 470.90),
    );

    expect(find.text('14 expenses imported'), findsOneWidget);
    expect(find.text('From monivo_export_2026-12-08.json'), findsOneWidget);
    expect(find.text('7 in December'), findsOneWidget);
    expect(find.text('Wed 2 to Tue 8 Dec, ₹2,140'), findsOneWidget);
    expect(find.text('Today’s Safe Spending ₹868.18 → ₹770.90'), findsOne);
    expect(
      find.text(
        'The 7 are dated before today, so it changed at once. ₹470.90 is '
        'left today.',
      ),
      findsOneWidget,
    );
    expect(find.text('2 in Personal'), findsOneWidget);
    expect(find.text('Fri 4 and Sat 5 Dec, ₹450'), findsOneWidget);
    expect(find.text('41 already in Monivo'), findsOneWidget);
    // Today's row follows the budget it moved.
    expect(
      tester.getTopLeft(find.text('7 in December')).dy,
      lessThan(
        tester
            .getTopLeft(find.text('Today’s Safe Spending ₹868.18 → ₹770.90'))
            .dy,
      ),
    );

    await tester.tap(find.byKey(const Key('importResultUndo')));
    await tester.pumpAndSettle();
    expect(undo(), isTrue);
  });

  testWidgets('a file that updated records: a row per kind, no Undo', (
    tester,
  ) async {
    final undo = await show(
      tester,
      const ImportReport(
        duplicates: 41,
        budgets: ImportedKind(added: ['Goa trip'], updated: ['Personal']),
        bills: ImportedKind(added: ['Gym', 'Internet']),
        payLaterTabs: ImportedKind(added: ['Office canteen']),
        categories: ImportedKind(added: ['Pets']),
        setAside: [
          ImportedSetAside(
            bill: 'Internet',
            amount: 1100,
            currency: 'INR',
            budget: 'December',
          ),
        ],
      ),
      fileName: 'monivo_export.json',
      before: figure(868.18, 568.18),
      after: figure(818.18, 518.18),
    );

    expect(
      find.text(
        'From monivo_export.json. Where both had a copy, the newer one was '
        'kept.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('1 added, Goa trip. 1 updated to a newer copy, Personal.'),
      findsOneWidget,
    );
    expect(
      find.text(
        '2 added, Gym and Internet. Internet ₹1,100 is set aside from '
        'December.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Internet is now set aside, so it changed at once. ₹518.18 is left '
        'today.',
      ),
      findsOneWidget,
    );
    expect(find.text('1 added, Office canteen.'), findsOneWidget);
    expect(find.text('41 already in Monivo, none new.'), findsOneWidget);
    expect(
      find.text('Replaced by the file’s list. 1 added, Pets.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('importResultUndo')), findsNothing);

    await tester.tap(find.byKey(const Key('importResultDone')));
    await tester.pumpAndSettle();
    expect(undo(), isFalse);
  });
}
