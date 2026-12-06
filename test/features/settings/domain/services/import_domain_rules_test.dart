import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/pay_later/data/datasource/pay_later_local_datasource_impl.dart';
import 'package:monivo/features/pay_later/data/repository/pay_later_repository_impl.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_payment.dart';
import 'package:monivo/features/settings/domain/services/import_service.dart';

import '../../../../helpers/in_memory_database.dart';
import '../../../../helpers/pay_later_fixtures.dart';

/// SEC-02: a JSON import goes through the rules the app's own screens
/// follow. It never changes a budget's currency, never rolls a record back
/// to an older copy, never moves a tab purchase into another currency, and
/// leaves every tab reconciled.
void main() {
  late AppDatabase database;
  late ImportService importer;
  late Directory dir;

  /// Budget b1 (OMR) holding e1 (100), a purchase on tab t1 that payment
  /// p1 (100) pays in full. Every row was last changed at [payLaterStamp].
  setUp(() async {
    database = await createInMemoryDatabase();
    dir = Directory.systemTemp.createTempSync('import_domain_rules_');
    importer = ImportService(
      database: database,
      reconcileTabs: reconcileTabsOn(database),
    );
    await seedPayLaterBudget(database);
    final payLater = PayLaterRepositoryImpl(
      localDataSource: PayLaterLocalDataSourceImpl(database: database),
    );
    await payLater.createTab(payLaterTab('t1'));
    await addPayLaterExpense(database, payLaterExpense('e1', amount: 100));
    await payLater.linkExpense(expenseId: 'e1', tabId: 't1');
    await payLater.createPayment(
      TabPayment(
        id: 'p1',
        tabId: 't1',
        amount: 100,
        paidDate: DateTime(2026, 11, 2),
        createdAt: payLaterStamp,
        updatedAt: payLaterStamp,
      ),
    );
    await reconcileTabsOn(database).all();
    await (database.update(database.budgets)..where((b) => b.id.equals('b1')))
        .write(BudgetsCompanion(updatedAt: Value(payLaterStamp)));
  });

  tearDown(() async {
    await database.close();
    dir.deleteSync(recursive: true);
  });

  Future<String> file(Map<String, Object?> data) async {
    final f = File('${dir.path}/data.json');
    await f.writeAsString(jsonEncode(data));
    return f.path;
  }

  Map<String, Object?> budgetB1({
    required String currency,
    required DateTime updatedAt,
  }) => {
    'id': 'b1',
    'name': 'b1',
    'monthlyAmount': 100,
    'remainingAmount': 100,
    'currency': currency,
    'startDate': DateTime(2026, 11, 1).toIso8601String(),
    'endDate': DateTime(2026, 11, 30).toIso8601String(),
    'createdAt': payLaterStamp.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  Map<String, Object?> expenseE1({
    required double amount,
    required DateTime updatedAt,
    String budgetId = 'b1',
  }) => {
    'id': 'e1',
    'budgetId': budgetId,
    'amount': amount,
    'categoryId': 'cat',
    'date': DateTime(2026, 11, 1).toIso8601String(),
    'time': DateTime(2026, 11, 1, 12).toIso8601String(),
    'createdAt': payLaterStamp.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  Future<Expense> e1() => (database.select(
    database.expenses,
  )..where((e) => e.id.equals('e1'))).getSingle();

  Future<double> allocatedToE1() async {
    final rows = await (database.select(
      database.payLaterAllocations,
    )..where((a) => a.expenseId.equals('e1'))).get();
    return rows.fold<double>(0, (sum, a) => sum + a.amount);
  }

  final newer = DateTime(2026, 11, 3);
  final older = DateTime(2026, 10, 1);

  test("an import never changes an existing budget's currency", () async {
    final path = await file({
      'budgets': [budgetB1(currency: 'USD', updatedAt: newer)],
    });

    await importer.importJson(path);

    final b1 = await (database.select(
      database.budgets,
    )..where((b) => b.id.equals('b1'))).getSingle();
    expect(b1.currency, 'OMR');
  });

  test('an older copy of an expense does not overwrite it', () async {
    final path = await file({
      'expenses': [expenseE1(amount: 40, updatedAt: older)],
    });

    final report = await importer.importJson(path);

    expect((await e1()).amount, 100);
    expect(report.updated, 0);
  });

  test('a newer copy updates the expense and its tab is reconciled', () async {
    final path = await file({
      'expenses': [expenseE1(amount: 40, updatedAt: newer)],
    });

    final report = await importer.importJson(path);

    expect((await e1()).amount, 40);
    expect(report.updated, 1);
    // The 100 payment now pays at most the 40 owed: never "owed -60".
    expect(await allocatedToE1(), 40);
  });

  test('a tab purchase cannot move into a budget in another currency, '
      'and nothing is imported', () async {
    await database
        .into(database.budgets)
        .insert(
          BudgetsCompanion.insert(
            id: 'b2',
            name: 'Rupees',
            monthlyAmount: 1000,
            remainingAmount: 1000,
            currency: 'INR',
            startDate: DateTime(2026, 11, 1),
            endDate: DateTime(2026, 11, 30),
          ),
        );
    final path = await file({
      'expenses': [expenseE1(amount: 100, updatedAt: newer, budgetId: 'b2')],
    });

    await expectLater(importer.importJson(path), throwsFormatException);

    expect((await e1()).budgetId, 'b1');
  });
}
