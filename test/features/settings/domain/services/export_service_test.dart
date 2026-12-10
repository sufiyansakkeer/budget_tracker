import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/settings/domain/services/export_service.dart';

import '../../../../helpers/in_memory_database.dart';

void main() {
  late AppDatabase database;
  late ExportService exportService;

  setUp(() async {
    database = await createInMemoryDatabase();
    exportService = ExportService(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> seedExpense() async {
    final now = DateTime(2024, 1, 10, 12, 0);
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
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    await database
        .into(database.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'food',
            name: 'Food',
            icon: 'restaurant',
            colorHex: '#FF6B6B',
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await database
        .into(database.expenses)
        .insert(
          ExpensesCompanion.insert(
            id: 'exp-1',
            budgetId: 'budget-1',
            amount: 100.0,
            categoryId: 'food',
            note: const Value('Lunch'),
            date: now,
            time: Value(now),
            tags: const Value('["meal"]'),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  group('ExportService', () {
    test('collectCsvRows includes expense data', () async {
      await seedExpense();

      final rows = await exportService.collectCsvRows();

      // Header + one expense row, with category and budget names resolved.
      expect(rows.length, 2);
      expect(rows.first, ExportService.csvHeader);
      final row = rows[1];
      expect(row[ExportService.csvHeader.indexOf('id')], 'exp-1');
      expect(row[ExportService.csvHeader.indexOf('note')], 'Lunch');
      expect(row[ExportService.csvHeader.indexOf('category')], 'Food');
      expect(row[ExportService.csvHeader.indexOf('budget')], 'Personal');
      expect(row[ExportService.csvHeader.indexOf('currency')], 'INR');
    });

    test('collectCsvRows handles empty database gracefully', () async {
      // Header row only.
      final rows = await exportService.collectCsvRows();

      expect(rows.length, 1);
      expect(rows.first, ExportService.csvHeader);
      expect(rows.any((r) => r.contains('exp-1')), isFalse);
    });

    test('collectJsonData includes schema version and no settings', () async {
      // Theme, currency and reminders stay with each phone.
      await database
          .into(database.settings)
          .insert(SettingsCompanion.insert(key: 'themeMode', value: 'dark'));

      final data = await exportService.collectJsonData();

      expect(data['schemaVersion'], database.schemaVersion);
      expect(data.containsKey('budgets'), isTrue);
      expect(data.containsKey('categories'), isTrue);
      expect(data.containsKey('expenses'), isTrue);
      expect(data.containsKey('settings'), isFalse);
    });

    test('collectJsonData exports the schema v8 fields', () async {
      await database
          .into(database.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: 'b-v8',
              name: 'Home',
              monthlyAmount: 500,
              remainingAmount: 500,
              currency: 'OMR',
              startDate: DateTime(2026, 8, 1),
              endDate: DateTime(2026, 8, 31),
              reservedAmount: const Value(40),
            ),
          );
      await database
          .into(database.expenses)
          .insert(
            ExpensesCompanion.insert(
              id: 'e-v8',
              budgetId: 'b-v8',
              amount: 20,
              categoryId: 'bills',
              date: DateTime(2026, 8, 20),
              billId: const Value('bill-1'),
            ),
          );

      final data = await exportService.collectJsonData();

      final budget = (data['budgets'] as List).cast<Map>().firstWhere(
        (b) => b['id'] == 'b-v8',
      );
      expect(budget['reservedAmount'], 40);
      expect(budget.containsKey('savingsTarget'), isTrue);
      expect(budget['savingsTarget'], null);
      final expense = (data['expenses'] as List).cast<Map>().firstWhere(
        (e) => e['id'] == 'e-v8',
      );
      expect(expense['billId'], 'bill-1');
    });
  });
}
