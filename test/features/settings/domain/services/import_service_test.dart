import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/core/database/default_categories.dart';
import 'package:monivo/features/expenses/data/models/expense_model.dart';
import 'package:monivo/features/settings/domain/entities/csv_import_preview.dart';
import 'package:monivo/features/settings/domain/entities/import_report.dart';
import 'package:monivo/features/settings/domain/services/export_service.dart';
import 'package:monivo/features/settings/domain/services/import_service.dart';

import '../../../../helpers/in_memory_database.dart';
import '../../../../helpers/pay_later_fixtures.dart';

void main() {
  late AppDatabase database;
  late ImportService importService;

  setUp(() async {
    database = await createInMemoryDatabase();
    importService = ImportService(
      database: database,
      reconcileTabs: reconcileTabsOn(database),
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('ImportService', () {
    group('isDataFile', () {
      Future<bool> read(String name, List<int> bytes) async {
        final dir = await Directory.systemTemp.createTemp('import_kind');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/$name');
        await file.writeAsBytes(bytes);
        return importService.isDataFile(file.path);
      }

      test('goes by what the file holds, not its name', () async {
        final json = utf8.encode('{"type": "monivo_export"}');
        final csv = utf8.encode('date,amount,category\n2024-01-10,5,food\n');
        const bom = [0xEF, 0xBB, 0xBF];

        expect(await read('export.json.txt', json), isTrue);
        expect(await read('export', json), isTrue);
        expect(
          await read('a.json', [...bom, ...utf8.encode('\n '), ...json]),
          isTrue,
        );
        expect(await read('expenses.json', csv), isFalse);
        expect(await read('expenses.csv', [...bom, ...csv]), isFalse);
        expect(await read('empty.json', const []), isFalse);
      });
    });

    group('importCsv', () {
      test('a photo is not a spreadsheet, and says so', () async {
        final file = File('${Directory.systemTemp.path}/import_photo.jpg');
        await file.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);

        await expectLater(
          importService.previewCsv(file.path),
          throwsA(isA<FormatException>()),
        );
      });

      test('imports valid CSV rows', () async {
        final file = File('${Directory.systemTemp.path}/import.csv');
        await file.writeAsString(
          'amount,categoryId,note,date,tags\n'
          '100.0,food,Lunch,2024-01-10,meal\n'
          '250.0,grocery,Weekly,2024-01-11,\n',
        );

        final report = await importService.importCsv(file.path);

        expect(report.imported, 2);
        final expenses = await (database.select(database.expenses)).get();
        expect(expenses.length, 2);
        expect(expenses.first.amount, 100.0);
        // No hasTime column: each keeps a time of day, as before.
        expect(expenses.every((e) => e.hasTime), isTrue);
      });

      test('skips invalid rows and keeps valid ones', () async {
        final file = File('${Directory.systemTemp.path}/import_partial.csv');
        await file.writeAsString(
          'amount,categoryId,note,date,tags\n'
          '100.0,food,Valid,2024-01-10,meal\n'
          'not-a-number,food,Invalid,2024-01-11,\n'
          '-5.0,food,Negative,2024-01-12,\n'
          '200.0,food,Valid2,2024-01-13,\n',
        );

        final report = await importService.importCsv(file.path);

        expect(report.imported, 2);
        // UX-008: the skipped rows are counted, not dropped silently.
        expect(report.unreadable, 2);
        final expenses = await (database.select(database.expenses)).get();
        expect(expenses.length, 2);
      });

      test('re-imports the file produced by ExportService', () async {
        // Seed one budget + expense, export, wipe expenses, import again.
        final now = DateTime(2024, 1, 10, 12, 30);
        await database
            .into(database.budgets)
            .insert(
              BudgetsCompanion.insert(
                id: 'budget-1',
                name: 'Personal',
                monthlyAmount: 50000,
                remainingAmount: 40000,
                currency: 'INR',
                startDate: DateTime(2024, 1, 1),
                endDate: DateTime(2024, 1, 31),
              ),
            );
        await database
            .into(database.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: 'exp-1',
                budgetId: 'budget-1',
                amount: 1250.5,
                categoryId: 'food',
                note: const Value('Lunch, with a comma'),
                date: DateTime(2024, 1, 10),
                time: Value(now),
                tags: const Value('work,team'),
              ),
            );
        // Given a date only: the export says so and the import keeps it.
        await database
            .into(database.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: 'exp-2',
                budgetId: 'budget-1',
                amount: 80,
                categoryId: 'food',
                date: DateTime(2024, 1, 11),
                time: Value(DateTime(2024, 1, 11)),
                hasTime: const Value(false),
              ),
            );
        final rows = await ExportService(database: database).collectCsvRows();
        final csv = const ListToCsvConverter().convert(rows);
        await (database.delete(database.expenses)).go();

        final file = File('${Directory.systemTemp.path}/round_trip.csv');
        await file.writeAsString(csv);
        final report = await importService.importCsv(file.path);

        expect(report.imported, 2);
        final both = await (database.select(database.expenses)).get();
        expect(both.singleWhere((e) => e.id == 'exp-2').hasTime, isFalse);
        final imported = [
          for (final e in both)
            if (e.id != 'exp-2') e,
        ];
        expect(imported.single.hasTime, isTrue);
        // The exported id is kept, so a later re-import recognises it.
        expect(imported.single.id, 'exp-1');
        expect(imported.single.amount, 1250.5);
        expect(imported.single.categoryId, 'food');
        expect(imported.single.budgetId, 'budget-1');
        expect(imported.single.note, 'Lunch, with a comma');
        // Comma-separated tags are stored as the JSON list the app reads;
        // kept as plain text they never showed in the app.
        expect(ExpenseModel.decodeTags(imported.single.tags), ['work', 'team']);
        expect(imported.single.date, DateTime(2024, 1, 10));
        expect(imported.single.time, now);
      });

      test(
        'matches columns by header name and maps unknown categories',
        () async {
          final file = File('${Directory.systemTemp.path}/import_headers.csv');
          await file.writeAsString(
            'Date,Note,Category,Amount\n'
            '2024-02-01,Groceries,grocery,45.5\n'
            '2024-02-02,Cinema,Entertainment,12\n'
            '2024-02-03,Mystery,no-such-category,7\n',
          );

          final report = await importService.importCsv(file.path);

          expect(report.imported, 3);
          final expenses = await (database.select(database.expenses)).get();
          final byNote = {for (final e in expenses) e.note: e};
          expect(byNote['Groceries']!.categoryId, 'grocery');
          expect(
            byNote['Cinema']!.categoryId,
            'entertainment',
            reason: 'matched by category name, case-insensitive',
          );
          expect(byNote['Mystery']!.categoryId, fallbackCategoryId);
        },
      );

      Future<void> seedBudget(String id, String currency) => database
          .into(database.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: id,
              name: 'Budget $id',
              monthlyAmount: 50000,
              remainingAmount: 50000,
              currency: currency,
              startDate: DateTime(2024, 1, 1),
              endDate: DateTime(2024, 1, 31),
            ),
          );

      test('UX-008: importing the same Monivo export twice adds nothing the '
          'second time, and says why', () async {
        await seedBudget('budget-1', 'INR');
        await database
            .into(database.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: 'exp-1',
                budgetId: 'budget-1',
                amount: 300,
                categoryId: 'food',
                date: DateTime(2024, 1, 10),
              ),
            );
        final rows = await ExportService(database: database).collectCsvRows();
        final file = File('${Directory.systemTemp.path}/twice.csv');
        await file.writeAsString(const ListToCsvConverter().convert(rows));

        final report = await importService.importCsv(file.path);

        expect(report, const ImportReport(duplicates: 1));
        final expenses = await (database.select(database.expenses)).get();
        expect(expenses, hasLength(1), reason: 'never doubled');
      });

      test('UX-008: the same id twice in one file is added once', () async {
        await seedBudget('budget-1', 'INR');
        final file = File('${Directory.systemTemp.path}/dupe_rows.csv');
        await file.writeAsString(
          'id,amount,categoryId,date,budgetId\n'
          'r1,100,food,2024-01-10,budget-1\n'
          'r1,100,food,2024-01-10,budget-1\n',
        );

        final report = await importService.importCsv(file.path);

        expect((report.imported, report.duplicates), (1, 1));
        expect(report.addedExpenseIds, ['r1']);
      });

      test('UX-008: a row whose currency differs from its budget is skipped, '
          'never moved into another currency', () async {
        await seedBudget('budget-1', 'INR');
        final file = File('${Directory.systemTemp.path}/currency.csv');
        await file.writeAsString(
          'amount,currency,categoryId,date,budgetId\n'
          '100,INR,food,2024-01-10,budget-1\n'
          '4.5,OMR,food,2024-01-11,budget-1\n',
        );

        final report = await importService.importCsv(file.path);

        expect((report.imported, report.otherCurrency), (1, 1));
        final expenses = await (database.select(database.expenses)).get();
        expect(expenses.single.amount, 100);
      });

      test(
        'UX-008: a row naming no budget goes to a budget in its currency',
        () async {
          await seedBudget('inr', 'INR');
          await seedBudget('omr', 'OMR');
          final file = File('${Directory.systemTemp.path}/orphan.csv');
          await file.writeAsString(
            'amount,currency,categoryId,date\n'
            '4.5,OMR,food,2024-01-11\n'
            '9,USD,food,2024-01-11\n',
          );

          final report = await importService.importCsv(file.path);

          expect((report.imported, report.otherCurrency), (1, 1));
          final expenses = await (database.select(database.expenses)).get();
          expect(expenses.single.budgetId, 'omr');
        },
      );

      test('UX-008: with no budget yet, rows in a second currency are '
          'skipped, not put in the budget made for the first', () async {
        final file = File('${Directory.systemTemp.path}/no_budgets.csv');
        await file.writeAsString(
          'amount,currency,categoryId,date\n'
          '4.5,OMR,food,2024-01-11\n'
          '100,INR,food,2024-01-12\n',
        );

        final report = await importService.importCsv(file.path);

        // SEC-08: the budget made for the import covers this month, so the
        // 2024 row is said to fall outside it.
        expect(
          (report.imported, report.otherCurrency, report.outsidePeriod),
          (1, 1, 1),
        );
        final budgets = await (database.select(database.budgets)).get();
        expect(budgets.single.currency, 'OMR');
      });

      test('with no budget yet, a row without a currency does not pull a '
          'later USD row into an INR budget', () async {
        final file = File('${Directory.systemTemp.path}/no_currency_first.csv');
        await file.writeAsString(
          'amount,currency,categoryId,date\n'
          '10,,food,2024-01-10\n'
          '9,USD,food,2024-01-11\n',
        );

        final report = await importService.importCsv(file.path);

        expect(report.imported, 2);
        final budget = await database.select(database.budgets).getSingle();
        expect(budget.currency, 'USD');
      });

      test('a budget an earlier import created and the user then deleted is '
          'not reused', () async {
        final first = File('${Directory.systemTemp.path}/first.csv');
        await first.writeAsString(
          'amount,categoryId,date\n'
          '100,food,2024-01-10\n',
        );
        await importService.importCsv(first.path);
        await database.delete(database.expenses).go();
        await database.delete(database.budgets).go();

        final second = File('${Directory.systemTemp.path}/second.csv');
        await second.writeAsString(
          'amount,categoryId,date\n'
          '200,food,2024-01-11\n',
        );
        final report = await importService.importCsv(second.path);

        expect(report.imported, 1);
        final expense = await database.select(database.expenses).getSingle();
        final budget = await database.select(database.budgets).getSingle();
        expect(expense.budgetId, budget.id);
      });

      test('when writing fails, the budget made for the import is not kept '
          'either', () async {
        await database.customStatement(
          'CREATE TRIGGER reject_expenses BEFORE INSERT ON expenses '
          "BEGIN SELECT RAISE(ABORT, 'write failed'); END",
        );
        final file = File('${Directory.systemTemp.path}/rolled_back.csv');
        await file.writeAsString(
          'amount,categoryId,date\n'
          '100,food,2024-01-10\n',
        );

        await expectLater(
          importService.importCsv(file.path),
          throwsA(isA<Exception>()),
        );
        expect(await database.select(database.budgets).get(), isEmpty);
      });

      test('rejects a missing file', () async {
        expect(
          () => importService.importCsv('/nonexistent/file.csv'),
          throwsFormatException,
        );
      });

      test('rejects an empty CSV', () async {
        final file = File('${Directory.systemTemp.path}/empty.csv');
        await file.writeAsString('amount,categoryId,note,date,tags\n');

        expect(() => importService.importCsv(file.path), throwsFormatException);
      });
    });

    group('the spreadsheet preview', () {
      Future<void> seed(String id, DateTime start, DateTime end) => database
          .into(database.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: id,
              name: id,
              monthlyAmount: 30000,
              remainingAmount: 30000,
              currency: 'INR',
              startDate: start,
              endDate: end,
            ),
          );

      Future<String> csv(String name, String body) async {
        final file = File('${Directory.systemTemp.path}/$name');
        await file.writeAsString(body);
        return file.path;
      }

      test('names every skipped row by its reason and row number', () async {
        await seed('December', DateTime(2026, 12, 1), DateTime(2026, 12, 31));
        await database
            .into(database.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: 'here',
                budgetId: 'December',
                amount: 50,
                categoryId: 'food',
                date: DateTime(2026, 12, 2),
              ),
            );
        final path = await csv(
          'reasons.csv',
          'id,amount,currency,categoryId,date\n'
              'a,100,INR,food,2026-12-02\n' // row 2
              'here,50,INR,food,2026-12-02\n' // row 3: already here
              'b,,INR,food,2026-12-03\n' // row 4: no amount
              'c,abc,INR,food,2026-12-03\n' // row 5: unreadable
              'd,9,USD,food,2026-12-04\n', // row 6: no USD budget
        );

        final preview = await importService.previewCsv(path);
        final plan = preview.plan();

        expect(preview.skipped[CsvSkip.alreadyHere], [3]);
        expect(preview.skipped[CsvSkip.noAmount], [4]);
        expect(preview.skipped[CsvSkip.unreadable], [5]);
        expect(
          [
            ...?preview.skipped[CsvSkip.otherCurrency],
            ...plan.otherCurrencyRows,
          ],
          [6],
        );
        expect(plan.count, 1);
        // Nothing is written by the preview.
        expect(await database.select(database.expenses).get(), hasLength(1));
      });

      test(
        'the default budget is the one whose dates cover the rows',
        () async {
          await seed('November', DateTime(2026, 11, 1), DateTime(2026, 11, 30));
          await seed('December', DateTime(2026, 12, 1), DateTime(2026, 12, 31));
          await seed(
            'Goa trip',
            DateTime(2026, 12, 20),
            DateTime(2026, 12, 27),
          );
          final path = await csv(
            'cover.csv',
            'amount,categoryId,date\n'
                '100,food,2026-12-02\n'
                '200,food,2026-12-08\n',
          );

          final preview = await importService.previewCsv(path);

          expect(preview.defaultTarget?.id, 'December');
          expect(preview.plan().outsideRows, isEmpty);
          // Choosing another budget says which rows fall outside it.
          expect(preview.plan('November').outsideRows, [2, 3]);
        },
      );

      test('the chosen budget gets the rows, and Undo takes out exactly '
          'them', () async {
        await seed('November', DateTime(2026, 11, 1), DateTime(2026, 11, 30));
        await seed('December', DateTime(2026, 12, 1), DateTime(2026, 12, 31));
        await database
            .into(database.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: 'mine',
                budgetId: 'December',
                amount: 75,
                categoryId: 'food',
                date: DateTime(2026, 12, 1),
              ),
            );
        final path = await csv(
          'chosen.csv',
          'amount,categoryId,date\n'
              '100,food,2026-12-02\n'
              '200,food,2026-12-08\n',
        );

        final preview = await importService.previewCsv(path);
        final report = await importService.importPreview(
          preview,
          targetBudgetId: 'November',
        );

        expect(report.imported, 2);
        expect(report.undoable, isTrue);
        expect(report.groups.single.budgetId, 'November');
        expect(report.groups.single.total, 300);
        expect(report.outsidePeriod, 2);
        final written = await database.select(database.expenses).get();
        expect(
          written.where((e) => e.id != 'mine').map((e) => e.budgetId),
          everyElement('November'),
        );

        await importService.undoImport(report.addedExpenseIds);

        final left = await database.select(database.expenses).get();
        expect(left.map((e) => e.id), ['mine']);
      });
    });

    group('importJson', () {
      test('imports a data-only JSON payload', () async {
        final payload = {
          'budgets': [
            {
              'id': 'budget-x',
              'name': 'Personal',
              'monthlyAmount': 5000,
              'remainingAmount': 4000,
              'currency': 'INR',
              'startDate': DateTime(2024, 1, 1).toIso8601String(),
              'endDate': DateTime(2024, 1, 31).toIso8601String(),
              'isArchived': false,
              'createdAt': DateTime(2024, 1, 1).toIso8601String(),
              'updatedAt': DateTime(2024, 1, 1).toIso8601String(),
            },
          ],
          'categories': [
            {
              'id': 'food',
              'name': 'Food',
              'icon': 'restaurant',
              'colorHex': '#FF0000',
              'isSystem': true,
            },
          ],
          'expenses': <Object?>[],
        };
        final file = File('${Directory.systemTemp.path}/data.json');
        await file.writeAsString(jsonEncode(payload));

        final report = await importService.importJson(file.path);

        // No expenses, but the budget it added and the category it
        // replaced are counted, and a file that changed them can't be
        // undone.
        expect(report.imported, 0);
        expect(report.budgets.added, ['Personal']);
        expect(report.categories.updated, ['Food']);
        expect(report.undoable, isFalse);
        final budgets = await (database.select(database.budgets)).get();
        expect(budgets.length, 1);
        expect(budgets.first.id, 'budget-x');

        final categories = await (database.select(database.categories)).get();
        // Defaults are seeded by the database; the imported 'food' row
        // replaces the seeded one instead of duplicating it.
        expect(categories.length, defaultCategoryRows.length);
        expect(
          categories.firstWhere((c) => c.id == 'food').colorHex,
          '#FF0000',
        );
      });

      group('schema v8 fields', () {
        late Directory tempDir;

        setUp(() async {
          tempDir = Directory.systemTemp.createTempSync('import_v8_');
          final day = DateTime(2026, 8, 20, 9);
          await database
              .into(database.budgets)
              .insert(
                BudgetsCompanion.insert(
                  id: 'b1',
                  name: 'Home',
                  monthlyAmount: 500,
                  remainingAmount: 300,
                  currency: 'OMR',
                  startDate: DateTime(2026, 8, 1),
                  endDate: DateTime(2026, 8, 31),
                  reservedAmount: const Value(50),
                  savingsTarget: const Value(25.5),
                  // SEC-02: older than the files below, which may update it.
                  updatedAt: Value(DateTime(2026, 8, 1)),
                ),
              );
          await database
              .into(database.expenses)
              .insert(
                ExpensesCompanion.insert(
                  id: 'e1',
                  budgetId: 'b1',
                  amount: 200,
                  categoryId: 'bills',
                  date: day,
                  time: Value(day),
                  billId: const Value('bill-1'),
                  updatedAt: Value(day),
                ),
              );
        });

        tearDown(() => tempDir.deleteSync(recursive: true));

        Map<String, Object?> budgetJson(Map<String, Object?> extra) => {
          'id': 'b1',
          'name': 'Home renamed',
          'monthlyAmount': 600,
          'remainingAmount': 400,
          'currency': 'OMR',
          'startDate': DateTime(2026, 8, 1).toIso8601String(),
          'endDate': DateTime(2026, 8, 31).toIso8601String(),
          'createdAt': DateTime(2026, 8, 1).toIso8601String(),
          'updatedAt': DateTime(2026, 8, 2).toIso8601String(),
          ...extra,
        };

        Map<String, Object?> expenseJson(Map<String, Object?> extra) => {
          'id': 'e1',
          'budgetId': 'b1',
          'amount': 210,
          'categoryId': 'bills',
          'date': DateTime(2026, 8, 20, 9).toIso8601String(),
          'time': DateTime(2026, 8, 20, 9).toIso8601String(),
          'createdAt': DateTime(2026, 8, 20).toIso8601String(),
          'updatedAt': DateTime(2026, 8, 21).toIso8601String(),
          ...extra,
        };

        Future<void> importPayload(Map<String, Object?> payload) async {
          final file = File('${tempDir.path}/data.json');
          await file.writeAsString(jsonEncode(payload));
          await importService.importJson(file.path);
        }

        Future<ImportReport> reportOf(Map<String, Object?> payload) async {
          final file = File('${tempDir.path}/report.json');
          await file.writeAsString(jsonEncode(payload));
          return importService.importJson(file.path);
        }

        test('a file of new expenses only can be undone exactly', () async {
          final report = await reportOf({
            'expenses': [
              expenseJson({
                'id': 'e1',
                'updatedAt': DateTime(2026, 8, 20, 9).toIso8601String(),
              }),
              expenseJson({'id': 'e2'}),
              expenseJson({'id': 'e3', 'amount': 15}),
            ],
          });

          expect(report.imported, 2);
          expect(report.duplicates, 1);
          expect(report.addedExpenseIds..sort(), ['e2', 'e3']);
          expect(report.groups.single.budgetName, 'Home');
          expect(report.groups.single.total, 225);
          expect(report.undoable, isTrue);

          await importService.undoImport(report.addedExpenseIds);
          final left = await database.select(database.expenses).get();
          expect(left.map((e) => e.id), ['e1']);
        });

        test(
          'a file that updates a record counts it and offers no Undo',
          () async {
            final report = await reportOf({
              'budgets': [budgetJson({})],
              'expenses': [
                expenseJson({'id': 'e2'}),
              ],
            });

            expect(report.imported, 1);
            expect(report.budgets.updated, ['Home renamed']);
            expect(report.budgets.added, isEmpty);
            expect(report.undoable, isFalse);
          },
        );

        test(
          'an older export without the keys keeps the stored values',
          () async {
            await importPayload({
              'budgets': [budgetJson({})],
              'expenses': [expenseJson({})],
            });

            final budget = await database.select(database.budgets).getSingle();
            expect(budget.name, 'Home renamed');
            expect(budget.monthlyAmount, 600);
            expect(budget.reservedAmount, 50);
            expect(budget.savingsTarget, 25.5);
            final expense = await database
                .select(database.expenses)
                .getSingle();
            expect(expense.amount, 210);
            expect(expense.billId, 'bill-1');
          },
        );

        test('present keys overwrite, including an explicit null', () async {
          await importPayload({
            'budgets': [
              budgetJson({'reservedAmount': 75, 'savingsTarget': null}),
            ],
            'expenses': [
              expenseJson({'billId': null}),
            ],
          });

          final budget = await database.select(database.budgets).getSingle();
          expect(budget.reservedAmount, 75.0);
          expect(budget.savingsTarget, isNull);
          expect(
            (await database.select(database.expenses).getSingle()).billId,
            isNull,
          );
        });

        test(
          'round-trips through ExportService into an empty database',
          () async {
            final exported = await ExportService(
              database: database,
            ).collectJsonData();
            final target = await createInMemoryDatabase();
            addTearDown(target.close);

            final file = File('${tempDir.path}/export.json');
            await file.writeAsString(jsonEncode(exported));
            await ImportService(
              database: target,
              reconcileTabs: reconcileTabsOn(target),
            ).importJson(file.path);

            final budget = await target.select(target.budgets).getSingle();
            expect(budget.reservedAmount, 50);
            expect(budget.savingsTarget, 25.5);
            expect(
              (await target.select(target.expenses).getSingle()).billId,
              'bill-1',
            );
          },
        );
      });

      group('UX-009: tags', () {
        Map<String, Object?> payloadWithTags(Object? tags) => {
          'budgets': [
            {
              'id': 'budget-x',
              'name': 'Personal',
              'monthlyAmount': 5000,
              'remainingAmount': 5000,
              'currency': 'INR',
              'startDate': DateTime(2024, 1, 1).toIso8601String(),
              'endDate': DateTime(2024, 1, 31).toIso8601String(),
              'createdAt': DateTime(2024, 1, 1).toIso8601String(),
              'updatedAt': DateTime(2024, 1, 1).toIso8601String(),
            },
          ],
          'expenses': [
            {
              'id': 'tagged',
              'budgetId': 'budget-x',
              'amount': 250,
              'categoryId': 'food',
              'date': DateTime(2024, 1, 10).toIso8601String(),
              'time': DateTime(2024, 1, 10, 13).toIso8601String(),
              'tags': tags,
              'createdAt': DateTime(2024, 1, 10).toIso8601String(),
              'updatedAt': DateTime(2024, 1, 10).toIso8601String(),
            },
          ],
        };

        Future<List<String>> importAndReadTags(Object? tags) async {
          final file = File('${Directory.systemTemp.path}/tags.json');
          await file.writeAsString(jsonEncode(payloadWithTags(tags)));
          await importService.importJson(file.path);
          final row = await (database.select(
            database.expenses,
          )..where((e) => e.id.equals('tagged'))).getSingle();
          return ExpenseModel.decodeTags(row.tags);
        }

        test('a Monivo export round-trips its tagged expenses', () async {
          await seedTagged(database);
          final data = await ExportService(
            database: database,
          ).collectJsonData();
          await (database.delete(database.expenses)).go();
          final file = File('${Directory.systemTemp.path}/round_trip.json');
          await file.writeAsString(jsonEncode(data));

          final report = await importService.importJson(file.path);

          expect(report.imported, 1);
          final row = await (database.select(database.expenses)).getSingle();
          expect(ExpenseModel.decodeTags(row.tags), ['work', 'team']);
        });

        test('the stored JSON string (what an export writes)', () async {
          expect(await importAndReadTags('["work","team"]'), ['work', 'team']);
        });

        test('a JSON list', () async {
          expect(await importAndReadTags(['work', 'team']), ['work', 'team']);
        });

        test('comma-separated text', () async {
          expect(await importAndReadTags('work, team'), ['work', 'team']);
        });

        test('none', () async {
          expect(await importAndReadTags(null), isEmpty);
        });

        test(
          'a malformed value is rejected before anything is written',
          () async {
            final file = File('${Directory.systemTemp.path}/bad_tags.json');
            await file.writeAsString(jsonEncode(payloadWithTags(42)));

            await expectLater(
              importService.importJson(file.path),
              throwsFormatException,
            );
            expect(await (database.select(database.expenses)).get(), isEmpty);
            expect(await (database.select(database.budgets)).get(), isEmpty);
          },
        );

        test(
          're-importing the same file neither duplicates nor rewrites',
          () async {
            await importAndReadTags(['a']);
            final file = File('${Directory.systemTemp.path}/tags.json');
            final report = await importService.importJson(file.path);
            // SEC-02: the device's copy is as new as the file's.
            expect(report, const ImportReport(duplicates: 1));
            expect(
              await (database.select(database.expenses)).get(),
              hasLength(1),
            );
          },
        );
      });

      test('an expense without a budget id is not put in a budget the user '
          'deleted after an earlier import', () async {
        Future<void> importExpense(String id) async {
          final file = File('${Directory.systemTemp.path}/no_budget_id.json');
          await file.writeAsString(
            jsonEncode({
              'expenses': [
                {
                  'id': id,
                  'amount': 50,
                  'categoryId': 'food',
                  'date': DateTime(2024, 1, 10).toIso8601String(),
                  'time': DateTime(2024, 1, 10, 9).toIso8601String(),
                  'createdAt': DateTime(2024, 1, 10).toIso8601String(),
                  'updatedAt': DateTime(2024, 1, 10).toIso8601String(),
                },
              ],
            }),
          );
          await importService.importJson(file.path);
        }

        await importExpense('first');
        await database.delete(database.expenses).go();
        await database.delete(database.budgets).go();

        await importExpense('second');

        final expense = await database.select(database.expenses).getSingle();
        final budget = await database.select(database.budgets).getSingle();
        expect(expense.budgetId, budget.id);
      });

      group('archived categories', () {
        Future<void> archive(String id) =>
            (database.update(database.categories)
                  ..where((c) => c.id.equals(id)))
                .write(const CategoriesCompanion(isArchived: Value(true)));

        Future<bool> isArchived(String id) async => (await (database.select(
          database.categories,
        )..where((c) => c.id.equals(id))).getSingle()).isArchived;

        test('stay archived when an export is imported again', () async {
          await archive('food');
          final data = await ExportService(
            database: database,
          ).collectJsonData();
          final file = File('${Directory.systemTemp.path}/archived.json');
          await file.writeAsString(jsonEncode(data));

          await importService.importJson(file.path);

          expect(await isArchived('food'), isTrue);
        });

        test('are left as they are by a file without the flag', () async {
          await archive('food');
          final file = File('${Directory.systemTemp.path}/no_flag.json');
          await file.writeAsString(
            jsonEncode({
              'categories': [
                {
                  'id': 'food',
                  'name': 'Food',
                  'icon': 'restaurant',
                  'colorHex': '#FF6B6B',
                  'isSystem': true,
                },
              ],
            }),
          );

          await importService.importJson(file.path);

          expect(await isArchived('food'), isTrue);
        });
      });

      test('rejects JSON with a newer schema version', () async {
        final payload = {
          'metadata': {'schemaVersion': 99},
          'data': {
            'budgets': <Object?>[],
            'categories': <Object?>[],
            'expenses': <Object?>[],
          },
        };
        final file = File('${Directory.systemTemp.path}/newer.json');
        await file.writeAsString(jsonEncode(payload));

        expect(
          () => importService.importJson(file.path),
          throwsFormatException,
        );
      });

      test('rejects a data export from a newer version of the app', () async {
        // The export puts schemaVersion at the top, not under "metadata".
        final payload = {
          'type': 'monivo_export',
          'schemaVersion': 99,
          'budgets': <Object?>[],
          'categories': <Object?>[],
          'expenses': <Object?>[],
        };
        final file = File('${Directory.systemTemp.path}/newer_export.json');
        await file.writeAsString(jsonEncode(payload));

        expect(
          () => importService.importJson(file.path),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('newer'),
            ),
          ),
        );
      });

      test('rejects corrupted JSON', () async {
        final file = File('${Directory.systemTemp.path}/corrupt.json');
        await file.writeAsString('{invalid}');

        expect(
          () => importService.importJson(file.path),
          throwsFormatException,
        );
      });
    });
  });
}

/// One budget and one expense tagged "work" and "team", stored the way the
/// app stores tags (a JSON list string).
Future<void> seedTagged(AppDatabase database) async {
  await database
      .into(database.budgets)
      .insert(
        BudgetsCompanion.insert(
          id: 'budget-1',
          name: 'Personal',
          monthlyAmount: 50000,
          remainingAmount: 50000,
          currency: 'INR',
          startDate: DateTime(2024, 1, 1),
          endDate: DateTime(2024, 1, 31),
        ),
      );
  await database
      .into(database.expenses)
      .insert(
        ExpensesCompanion.insert(
          id: 'exp-1',
          budgetId: 'budget-1',
          amount: 1250.5,
          categoryId: 'food',
          date: DateTime(2024, 1, 10),
          time: Value(DateTime(2024, 1, 10, 12, 30)),
          tags: Value(ExpenseModel.encodeTags(['work', 'team'])),
        ),
      );
}
