import 'package:get_it/get_it.dart';
import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/outside/outside_injection.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/repository/pay_later_repository.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_purchase_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/in_memory_database.dart';

/// The design contract's world (CONTRACT.md), in a real in-memory
/// database behind the outside engine's own slim graph
/// ([initOutsideDependencies]).
///
/// Today is Wed 9 Dec 2026. December: ₹30,000, 1–30 Dec, ₹1,000 kept
/// aside and a ₹2,000 savings goal. ₹7,900 spent before today (the
/// contract's ₹5,700 plus its ₹2,200 of bills set aside, as plain spending
/// here, so no bill set-up is needed):
///   30,000 − 7,900 − 1,000 − 2,000 = ₹19,100 for the 22 days from today
///   = ₹868.18 a day.
/// Today: Chai and samosa ₹60, Auto to office ₹120, Lunch ₹120 = ₹300, so
/// ₹568.18 left today; a ₹120 Lunch more leaves ₹448.18.
///
/// Record again: Auto to office on 4 days, Lunch on 3 (the newest on
/// Ravi’s canteen tab), Chai and samosa on 2, Groceries on 1 (not
/// offered). So pick's order is Auto to office, Lunch, Chai and samosa.
class OutsideWorld {
  static final DateTime today = DateTime(2026, 12, 9);
  static final DateTime now = DateTime(2026, 12, 9, 14, 5);
  static const String budgetId = 'dec';
  static const String tabId = 'ravi';

  final AppDatabase db;

  OutsideWorld._(this.db);

  GetIt get getIt => GetIt.instance;

  static Future<OutsideWorld> create({bool withToday = true}) async {
    await GetIt.instance.reset();
    resetOutsideDependenciesForTest();
    SharedPreferences.setMockInitialValues({});
    final db = await createInMemoryDatabase();
    await initOutsideDependencies(database: db);
    final world = OutsideWorld._(db);
    await world._seed(withToday: withToday);
    return world;
  }

  Future<void> dispose() async {
    await GetIt.instance.reset();
    resetOutsideDependenciesForTest();
    await db.close();
  }

  Future<void> _seed({required bool withToday}) async {
    final stamp = DateTime(2026, 12, 1);
    await getIt<BudgetRepository>().createBudget(
      BudgetEntity(
        id: budgetId,
        name: 'December',
        monthlyAmount: 30000,
        remainingAmount: 30000,
        currency: 'INR',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 30),
        reservedAmount: 1000,
        savingsTarget: 2000,
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );
    await getIt<BudgetRepository>().setActiveBudgetId(budgetId);
    await getIt<PayLaterRepository>().createTab(
      PayLaterTab(
        id: tabId,
        name: "Ravi's canteen",
        category: PayLaterTabCategory.foodDining,
        currency: 'INR',
        rhythm: const OnDemand(),
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );

    await spend('groceries', 6940, 'grocery', 'Groceries', day: 1);
    for (final d in [3, 4, 7, 8]) {
      await spend('auto-$d', 120, 'travel', 'Auto to office', day: d);
    }
    await spend('lunch-2', 120, 'food', 'Lunch', day: 2);
    await spend('lunch-4', 120, 'food', 'Lunch', day: 4);
    await spend('lunch-8', 120, 'food', 'Lunch', day: 8, tab: tabId);
    await spend('chai-5', 60, 'food', 'Chai and samosa', day: 5);
    await spend('chai-8', 60, 'food', 'Chai and samosa', day: 8);

    if (withToday) {
      await spend('t-chai', 60, 'food', 'Chai and samosa', day: 9, hour: 9);
      await spend('t-auto', 120, 'travel', 'Auto to office', day: 9, hour: 10);
      await spend('t-lunch', 120, 'food', 'Lunch', day: 9, hour: 13);
    }
  }

  /// Records an expense on [day] December (on tab [tab] when given).
  Future<void> spend(
    String id,
    double amount,
    String categoryId,
    String note, {
    required int day,
    int hour = 12,
    String? tab,
  }) async {
    final date = DateTime(2026, 12, day);
    final expense = ExpenseEntity(
      id: id,
      budgetId: budgetId,
      amount: amount,
      categoryId: categoryId,
      note: note,
      date: date,
      time: DateTime(2026, 12, day, hour),
      createdAt: DateTime(2026, 12, day, hour),
      updatedAt: DateTime(2026, 12, day, hour),
    );
    if (tab == null) {
      await getIt<ExpenseRepository>().createExpense(expense);
    } else {
      await getIt<TabPurchaseUseCase>().create(expense, tabId: tab);
    }
  }
}
