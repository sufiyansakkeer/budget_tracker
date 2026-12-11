import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/bills/domain/usecases/get_bills_usecase.dart';
import 'package:monivo/features/budget/domain/entities/monthly_statistics_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/budget/presentation/pages/budget_details_screen.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_known_view.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_not_running_view.dart';
import 'package:monivo/features/budget/presentation/widgets/start_period_sheet.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';

import '../helpers/bill_payment_fakes.dart';
import '../helpers/bill_ui_fakes.dart';
import '../helpers/pay_later_fakes.dart';
import '../helpers/safe_to_spend_fakes.dart';
import 'golden_harness.dart';

/// Spent per budget, for the engine.
class _SpentRepository extends ListBudgetRepository {
  final Map<String, double> spent;
  final Map<String, int> counts;

  _SpentRepository(
    super.budgets,
    super.activeId,
    this.spent, [
    this.counts = const {},
  ]);

  @override
  Future<MonthlyStatisticsEntity> getBudgetStatistics(
    String budgetId, {
    DateTime? referenceDate,
  }) async => MonthlyStatisticsEntity(
    totalSpent: spent[budgetId] ?? 0,
    expenseCount: counts[budgetId] ?? (spent[budgetId] == null ? 0 : 21),
    todaySpending: 0,
  );
}

final _created = DateTime(2026, 10, 1);

BudgetEntity _budget(
  String id,
  String name,
  DateTime start,
  DateTime end, {
  double amount = 30000,
  bool archived = false,
}) => BudgetEntity(
  id: id,
  name: name,
  monthlyAmount: amount,
  remainingAmount: amount,
  currency: 'INR',
  startDate: start,
  endDate: end,
  isArchived: archived,
  createdAt: _created,
  updatedAt: _created,
  reservedAmount: 1000,
  savingsTarget: 2000,
);

BillEntity _bill(
  String id,
  String title,
  double amount,
  DateTime due,
  BillCategory category, {
  String? budgetId,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: category,
  dueDate: due,
  isRecurring: true,
  recurrenceType: RecurrenceType.monthly,
  reminderEnabled: false,
  createdAt: _created,
  updatedAt: _created,
  budgetId: budgetId,
);

void main() {
  // The spec's world (CONTRACT.md "The world").
  final november = _budget(
    'nov',
    'November',
    DateTime(2026, 11, 1),
    DateTime(2026, 11, 30),
    amount: 28000,
  );
  final december = _budget(
    'dec',
    'December',
    DateTime(2026, 12, 1),
    DateTime(2026, 12, 30),
  );
  final january = _budget(
    'jan',
    'January',
    DateTime(2026, 12, 31),
    DateTime(2027, 1, 29),
  );

  Future<void> register(
    List<BudgetEntity> budgets,
    String activeId,
    DateTime today, {
    Map<String, double> spent = const {},
    Map<String, int> counts = const {},
    List<BillEntity> bills = const [],
    bool engine = true,
  }) async {
    await getIt.reset();
    BudgetDetailsScreen.clock = () => today;
    StartPeriodSheet.clock = () => today;
    BudgetEndedView.clock = () => today;
    BudgetArchivedView.clock = () => today;
    BudgetNoFiguresView.clock = () => today;
    final repository = _SpentRepository(budgets, activeId, spent, counts);
    final billRepository = SafeSpendFakeBillRepository(bills);
    getIt
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: repository,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<BudgetRepository>(repository)
      ..registerSingleton<BillRepository>(billRepository)
      ..registerSingleton<ExpenseRepository>(InMemoryExpenseRepository())
      ..registerSingleton<GetBillsUseCase>(
        GetBillsUseCase(repository: billRepository),
      )
      ..registerSingleton<SafeToSpendCalculator>(
        SafeToSpendCalculator(BudgetCalculationService()),
      );
    // Without the engine the figures can't be worked out.
    if (engine) {
      getIt.registerSingleton<GetSafeToSpendUseCase>(
        fakeSafeToSpendUseCase(repository, billRepository: billRepository),
      );
    }
  }

  tearDown(() async {
    BudgetDetailsScreen.clock = DateTime.now;
    StartPeriodSheet.clock = DateTime.now;
    BudgetEndedView.clock = DateTime.now;
    BudgetArchivedView.clock = DateTime.now;
    BudgetNoFiguresView.clock = DateTime.now;
    await getIt.reset();
  });

  testWidgets('budget archived', (tester) async {
    final october = _budget(
      'oct',
      'October',
      DateTime(2026, 10, 1),
      DateTime(2026, 10, 31),
      amount: 26000,
      archived: true,
    );
    await register(
      [october, december],
      'dec',
      DateTime(2026, 12, 9),
      spent: {'oct': 27900},
      counts: {'oct': 72},
    );
    // Opened from the budgets list: under an app bar.
    await expectGoldenMatrix(
      tester,
      'budget_archived',
      const BudgetDetailsScreen(budgetId: 'oct'),
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);

  testWidgets('budget without figures', (tester) async {
    await register(
      [december],
      'dec',
      DateTime(2026, 12, 9),
      spent: {'dec': 6000},
      engine: false,
    );
    await expectGoldenMatrix(
      tester,
      'budget_no_figures',
      const BudgetDetailsScreen(budgetId: 'dec', asTab: true),
      size: const Size(360, 1000),
    );
  }, skip: goldenSkip);

  testWidgets('budget ended', (tester) async {
    await register(
      [november],
      'nov',
      DateTime(2026, 12, 1),
      spent: {'nov': 26760},
    );
    await expectGoldenMatrix(
      tester,
      'budget_ended',
      const BudgetDetailsScreen(budgetId: 'nov', asTab: true),
      size: const Size(360, 860),
    );
  }, skip: goldenSkip);

  testWidgets('budget not started', (tester) async {
    DateTime jan(int d) => DateTime(2027, 1, d);
    await register(
      [december, january],
      'dec',
      DateTime(2026, 12, 28),
      spent: {'dec': 26900},
      bills: [
        _bill(
          'rent',
          'Rent',
          12000,
          jan(1),
          BillCategory.rent,
          budgetId: 'jan',
        ),
        _bill(
          'power',
          'Electricity',
          1850,
          jan(15),
          BillCategory.electricity,
          budgetId: 'jan',
        ),
        _bill(
          'water',
          'Water',
          350,
          jan(20),
          BillCategory.water,
          budgetId: 'jan',
        ),
        _bill('phone', 'Phone', 399, jan(5), BillCategory.phone),
        _bill('netflix', 'Netflix', 649, jan(18), BillCategory.subscription),
      ],
    );
    await expectGoldenMatrix(
      tester,
      'budget_not_started',
      const BudgetDetailsScreen(budgetId: 'jan', asTab: true),
      size: const Size(360, 1100),
    );
  }, skip: goldenSkip);

  testWidgets('start new budget period sheet', (tester) async {
    await register(
      [december],
      'dec',
      DateTime(2026, 12, 28),
      spent: {'dec': 26900},
      bills: [
        _bill(
          'rent',
          'Rent',
          12000,
          DateTime(2027, 1, 1),
          BillCategory.rent,
          budgetId: 'dec',
        ),
        _bill(
          'power',
          'Electricity',
          1850,
          DateTime(2027, 1, 15),
          BillCategory.electricity,
          budgetId: 'dec',
        ),
        _bill(
          'water',
          'Water',
          350,
          DateTime(2027, 1, 20),
          BillCategory.water,
          budgetId: 'dec',
        ),
        _bill('phone', 'Phone', 399, DateTime(2027, 1, 5), BillCategory.phone),
        _bill(
          'netflix',
          'Netflix',
          649,
          DateTime(2027, 1, 18),
          BillCategory.subscription,
        ),
      ],
    );
    await loadAppFonts();
    const size = Size(360, 900);
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = size * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          goldenFrame(
            child: const BudgetDetailsScreen(budgetId: 'dec', asTab: true),
            brightness: brightness,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        final start = find.byKey(const Key('budgetStartNewPeriod'));
        await tester.ensureVisible(start);
        await tester.pumpAndSettle();
        await tester.tap(start);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/budget_start_sheet.${brightness.name}.'
            '${scale.toStringAsFixed(0)}x.png',
          ),
        );
      }
    }
  }, skip: goldenSkip);
}
