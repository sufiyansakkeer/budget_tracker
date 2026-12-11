import 'package:monivo/core/currency/currency_provider.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/usecases/get_bills_usecase.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/budget/presentation/pages/budget_form_screen.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/load_settings_usecase.dart';

import '../../../helpers/bill_payment_fakes.dart';
import '../../../helpers/bill_ui_fakes.dart';
import '../../../helpers/pay_later_fakes.dart';
import '../../../helpers/safe_to_spend_fakes.dart';
import 'pages/budget_form_screen_test.dart' show FakeSettingsRepository;

/// The spec's world for the budget form (CONTRACT.md), today Wed 9 Dec
/// 2026. December: ₹30,000, 1–30 Dec, ₹1,000 kept aside, ₹2,000 savings
/// goal; ₹5,700 spent before today in 21 expenses and ₹300 today;
/// Electricity ₹1,850 (15 Dec) and Water ₹350 (20 Dec) linked, Rent
/// ₹12,000 (1 Jan) linked; Netflix ₹649 (18 Dec) and Phone ₹399 (5 Dec,
/// overdue) not linked. Today's Safe Spending
/// (30,000 − 6,000 − 2,200 − 1,000 − 2,000 + 300) ÷ 22 = ₹868.18.
final specFormToday = DateTime(2026, 12, 9, 10);
DateTime _dec(int d) => DateTime(2026, 12, d);

final specDecember = BudgetEntity(
  id: 'december',
  name: 'December',
  monthlyAmount: 30000,
  remainingAmount: 24000,
  currency: 'INR',
  startDate: _dec(1),
  endDate: _dec(30),
  reservedAmount: 1000,
  savingsTarget: 2000,
  createdAt: _dec(1),
  updatedAt: _dec(1),
);

final specPersonal = BudgetEntity(
  id: 'personal',
  name: 'Personal',
  monthlyAmount: 6000,
  remainingAmount: 6000,
  currency: 'INR',
  startDate: _dec(1),
  endDate: _dec(31),
  createdAt: _dec(1),
  updatedAt: _dec(1),
);

BillEntity _bill(
  String id,
  String title,
  double amount,
  DateTime due, {
  String? budgetId,
  bool monthly = false,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: BillCategory.utilities,
  dueDate: due,
  budgetId: budgetId,
  isRecurring: monthly,
  recurrenceType: monthly ? RecurrenceType.monthly : RecurrenceType.none,
  createdAt: _dec(1),
  updatedAt: _dec(1),
);

final specFormBills = [
  _bill('rent', 'Rent', 12000, DateTime(2027, 1, 1), budgetId: 'december'),
  _bill('electricity', 'Electricity', 1850, _dec(15), budgetId: 'december'),
  _bill('water', 'Water', 350, _dec(20), budgetId: 'december'),
  _bill('netflix', 'Netflix', 649, _dec(18)),
  _bill('phone', 'Phone', 399, _dec(5)),
];

/// 21 expenses dated 1–8 Dec adding to ₹5,700, and ₹300 today.
List<ExpenseEntity> specFormExpenses() {
  ExpenseEntity x(String id, double amount, DateTime day) => ExpenseEntity(
    id: id,
    budgetId: 'december',
    amount: amount,
    categoryId: 'food',
    date: day,
    time: day,
    createdAt: day,
    updatedAt: day,
  );
  return [
    for (var i = 0; i < 20; i++) x('e$i', 270, _dec(1 + i % 8)),
    x('e20', 300, _dec(8)),
    x('today', 300, _dec(9)),
  ];
}

/// Registers the form's reads over the spec's world; returns the budgets.
ListBudgetRepository registerSpecBudgetForm({
  int tabPurchases = 0,
  List<BudgetEntity>? budgets,
}) {
  BudgetFormScreen.clock = () => specFormToday;
  final repo = ListBudgetRepository(
    budgets ?? [specDecember, specPersonal],
    'december',
  );
  getIt
    ..registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: repo,
        reconcileTabs: FakeReconcileTabUseCase()
          ..purchasesInBudget = tabPurchases,
      ),
    )
    ..registerSingleton<CurrencyProvider>(
      CurrencyProvider(
        loadSettingsUseCase: LoadSettingsUseCase(
          repository: FakeSettingsRepository(),
        ),
      ),
    )
    ..registerSingleton<GetBillsUseCase>(
      GetBillsUseCase(repository: SafeSpendFakeBillRepository(specFormBills)),
    )
    ..registerSingleton<GetExpensesUseCase>(
      GetExpensesUseCase(
        repository: InMemoryExpenseRepository(specFormExpenses()),
      ),
    );
  return repo;
}
