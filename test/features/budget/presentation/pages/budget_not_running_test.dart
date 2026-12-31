import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/bills/domain/usecases/get_bills_usecase.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/budget/presentation/pages/budget_details_screen.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_not_running_view.dart';
import 'package:monivo/features/budget/presentation/widgets/rolling_phrase.dart';
import 'package:monivo/features/budget/presentation/widgets/start_period_sheet.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

final _created = DateTime(2026, 10, 1);

BudgetEntity _budget(String id, String name, DateTime start, DateTime end) =>
    BudgetEntity(
      id: id,
      name: name,
      monthlyAmount: 30000,
      remainingAmount: 30000,
      currency: 'INR',
      startDate: start,
      endDate: end,
      createdAt: _created,
      updatedAt: _created,
      reservedAmount: 1000,
      savingsTarget: 2000,
    );

void main() {
  late ListBudgetRepository budgets;
  late InMemoryExpenseRepository expenses;
  late SafeSpendFakeBillRepository bills;

  final november = _budget(
    'nov',
    'November',
    DateTime(2026, 11, 1),
    DateTime(2026, 11, 30),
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
    List<BudgetEntity> all,
    String activeId,
    DateTime today, {
    List<ExpenseEntity> spent = const [],
    List<BillEntity> due = const [],
  }) async {
    await getIt.reset();
    BudgetDetailsScreen.clock = () => today;
    StartPeriodSheet.clock = () => today;
    BudgetEndedView.clock = () => today;
    budgets = ListBudgetRepository([...all], activeId);
    expenses = InMemoryExpenseRepository(spent);
    bills = SafeSpendFakeBillRepository(due);
    getIt
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: budgets,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<BudgetRepository>(budgets)
      ..registerSingleton<BillRepository>(bills)
      ..registerSingleton<ExpenseRepository>(expenses)
      ..registerSingleton<GetBillsUseCase>(GetBillsUseCase(repository: bills))
      ..registerSingleton<SafeToSpendCalculator>(
        SafeToSpendCalculator(BudgetCalculationService()),
      )
      ..registerSingleton<GetSafeToSpendUseCase>(
        fakeSafeToSpendUseCase(budgets, billRepository: bills),
      );
  }

  tearDown(() async {
    BudgetDetailsScreen.clock = DateTime.now;
    StartPeriodSheet.clock = DateTime.now;
    BudgetEndedView.clock = DateTime.now;
    await getIt.reset();
  });

  Future<void> pump(WidgetTester tester, String id) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BudgetDetailsScreen(budgetId: id),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('ended', () {
    testWidgets('the closed track, then Start new budget period right under '
        'it; the sheet starts December today', (tester) async {
      await register([november], 'nov', DateTime(2026, 12, 1));
      await pump(tester, 'nov');

      expect(find.byKey(const Key('budgetEndedView')), findsOneWidget);
      expect(find.text('Ran 1 – 30 Nov.'), findsOneWidget);
      expect(find.text('Ended'), findsOneWidget);
      expect(find.textContaining('under at the close'), findsOneWidget);
      expect(find.text('Average a day'), findsOneWidget);
      // No floating "Make active" or the old card's words.
      expect(find.byKey(const Key('budgetMakeActive')), findsNothing);
      expect(find.text('Remaining budget'), findsNothing);

      await tester.tap(find.byKey(const Key('budgetStartNewPeriod')));
      await tester.pumpAndSettle();

      expect(find.text('Start new budget period'), findsWidgets);
      expect(find.byKey(const Key('newPeriodOption_today')), findsOneWidget);
      expect(find.text('Today, Tue 1 Dec'), findsOneWidget);
      expect(find.text('the month after November'), findsOneWidget);
      await tester.tap(find.byKey(const Key('newPeriodStart')));
      await tester.pumpAndSettle();

      final created = budgets.budgets.singleWhere(
        (b) => !{'nov'}.contains(b.id),
      );
      expect(created.name, 'December');
      expect(created.startDate, DateTime(2026, 12, 1));
      expect(created.endDate, DateTime(2026, 12, 31));
      expect(budgets.activeId, created.id);
      expect(find.byKey(const Key('undoNewPeriod')), findsOneWidget);
    });
  });

  group('mid-period', () {
    testWidgets('in the last 7 days an outline button; Today ends December '
        'yesterday and moves today’s expenses to January', (tester) async {
      final today = DateTime(2026, 12, 28);
      await register(
        [december],
        'dec',
        today,
        spent: [
          ExpenseEntity(
            id: 'lunch',
            budgetId: 'dec',
            amount: 200,
            categoryId: 'food',
            date: today,
            time: today,
            createdAt: today,
            updatedAt: today,
          ),
        ],
        due: [
          BillEntity(
            id: 'rent',
            title: 'Rent',
            amount: 12000,
            currency: 'INR',
            category: BillCategory.rent,
            dueDate: DateTime(2027, 1, 1),
            isRecurring: true,
            recurrenceType: RecurrenceType.monthly,
            createdAt: _created,
            updatedAt: _created,
            budgetId: 'dec',
          ),
        ],
      );
      await pump(tester, 'dec');

      expect(find.byKey(const Key('budgetPaidEarly')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('budgetStartNewPeriod')));
      await tester.tap(find.byKey(const Key('budgetStartNewPeriod')));
      await tester.pumpAndSettle();

      // After December is preselected.
      expect(find.text('After December, Thu 31 Dec'), findsOneWidget);
      expect(find.text('Set up January for 31 Dec'), findsOneWidget);
      // The page behind lists Rent too.
      expect(
        find.descendant(
          of: find.byType(StartPeriodSheet),
          matching: find.text('Rent'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('newPeriodOption_today')));
      await tester.pumpAndSettle();
      expect(find.text('Start January today'), findsOneWidget);
      expect(
        find.byKey(const Key('newPeriodChangeAmount')),
        findsNothing,
        reason: 'the form only sets up the period after December',
      );
      await tester.tap(find.byKey(const Key('newPeriodStart')));
      await tester.pumpAndSettle();

      final dec = budgets.budgets.singleWhere((b) => b.id == 'dec');
      expect(dec.endDate, DateTime(2026, 12, 27));
      final jan = budgets.budgets.singleWhere((b) => b.id != 'dec');
      expect(jan.name, 'January');
      expect(jan.startDate, today);
      expect(jan.endDate, DateTime(2027, 1, 27));
      expect(budgets.activeId, jan.id);
      expect(expenses.store['lunch']!.budgetId, jan.id);
      expect(bills.store['rent']!.budgetId, jan.id);

      // Undo puts everything back.
      await tester.tap(find.byKey(const Key('undoNewPeriod')));
      await tester.pumpAndSettle();
      expect(
        budgets.budgets.singleWhere((b) => b.id == 'dec').endDate,
        DateTime(2026, 12, 30),
      );
      expect(budgets.budgets.map((b) => b.id), ['dec']);
      expect(budgets.activeId, 'dec');
      expect(expenses.store['lunch']!.budgetId, 'dec');
      expect(bills.store['rent']!.budgetId, 'dec');
    });

    /// The sheet's amount a day, on its way or there.
    Finder figure() => find.byKey(const Key('newPeriodFigure'));
    Finder rolling() =>
        find.descendant(of: figure(), matching: find.byType(RollingText));
    String spoken(WidgetTester tester) =>
        tester.widget<RollingPhrase>(figure()).semanticsLabel;
    Future<void> openSheet(WidgetTester tester) async {
      final today = DateTime(2026, 12, 28);
      await register([december], 'dec', today);
      await pump(tester, 'dec');
      await tester.ensureVisible(find.byKey(const Key('budgetStartNewPeriod')));
      await tester.tap(find.byKey(const Key('budgetStartNewPeriod')));
      await tester.pumpAndSettle();
    }

    testWidgets('the amount a day rolls to the picked answer\'s, said once as '
        'it will be', (tester) async {
      await openSheet(tester);
      final before = spoken(tester);
      expect(rolling(), findsNothing);

      await tester.tap(find.byKey(const Key('newPeriodOption_today')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 60));
      final after = spoken(tester);
      expect(after, isNot(before));
      expect(rolling(), findsOneWidget);

      // Back before it has got there: it ends on the first one again.
      await tester.tap(find.byKey(const Key('newPeriodOption_afterCurrent')));
      await tester.pumpAndSettle();
      expect(rolling(), findsNothing);
      expect(spoken(tester), before);
      expect(
        find.descendant(
          of: figure(),
          matching: find.textContaining(before, findRichText: true),
        ),
        findsOneWidget,
      );
    });

    testWidgets('with reduced motion it is there at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openSheet(tester);
      final before = spoken(tester);
      await tester.tap(find.byKey(const Key('newPeriodOption_today')));
      await tester.pump();
      expect(spoken(tester), isNot(before));
      expect(rolling(), findsNothing);
    });

    // Opens the sheet on December and starts January today.
    Future<BudgetEntity> startJanuaryToday(WidgetTester tester) async {
      await pump(tester, 'dec');
      await tester.ensureVisible(find.byKey(const Key('budgetStartNewPeriod')));
      await tester.tap(find.byKey(const Key('budgetStartNewPeriod')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('newPeriodOption_today')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('newPeriodStart')));
      await tester.pumpAndSettle();
      return budgets.budgets.singleWhere((b) => b.id != 'dec');
    }

    BillEntity bill(String id, DateTime due) => BillEntity(
      id: id,
      title: id,
      amount: 500,
      currency: 'INR',
      category: BillCategory.utilities,
      dueDate: due,
      isRecurring: true,
      recurrenceType: RecurrenceType.monthly,
      createdAt: _created,
      updatedAt: _created,
      budgetId: 'dec',
    );

    ExpenseEntity spend(
      String id,
      String budgetId,
      DateTime day, {
      String? billId,
    }) => ExpenseEntity(
      id: id,
      budgetId: budgetId,
      amount: 500,
      categoryId: 'bills',
      date: day,
      time: day,
      createdAt: day,
      updatedAt: day,
      billId: billId,
    );

    testWidgets('Today keeps today’s bill payment committed as it moves to '
        'January, and Undo puts it back exactly', (tester) async {
      final today = DateTime(2026, 12, 28);
      await register(
        [december],
        'dec',
        today,
        // Phone was paid today from December, which had set it aside; it
        // has moved on to 28 Jan.
        spent: [spend('phonePaid', 'dec', today, billId: 'phone')],
        due: [bill('phone', DateTime(2027, 1, 28))],
      );
      final jan = await startJanuaryToday(tester);
      expect(expenses.store['phonePaid']!.budgetId, jan.id);
      expect(expenses.store['phonePaid']!.billId, 'phone');

      await tester.tap(find.byKey(const Key('undoNewPeriod')));
      await tester.pumpAndSettle();
      expect(expenses.store['phonePaid']!.budgetId, 'dec');
      expect(expenses.store['phonePaid']!.billId, 'phone');
    });

    testWidgets('Undo moves what was added to January since back to '
        'December instead of deleting it, a bill paid there included', (
      tester,
    ) async {
      final today = DateTime(2026, 12, 28);
      await register(
        [december],
        'dec',
        today,
        due: [bill('rent', DateTime(2027, 1, 1))],
      );
      final jan = await startJanuaryToday(tester);
      expect(bills.store['rent']!.budgetId, jan.id);

      // While the Undo is up: a coffee, and Rent paid early from January
      // (it moves on to 1 Feb).
      await expenses.createExpense(spend('coffee', jan.id, today));
      await expenses.createExpense(
        spend('rentPaid', jan.id, today, billId: 'rent'),
      );
      bills.store['rent'] = bills.store['rent']!.copyWith(
        dueDate: DateTime(2027, 2, 1),
      );

      await tester.tap(find.byKey(const Key('undoNewPeriod')));
      await tester.pumpAndSettle();
      expect(budgets.budgets.map((b) => b.id), ['dec']);
      expect(expenses.store['coffee']!.budgetId, 'dec');
      // Rent is linked to December again, so its payment stays committed
      // there; the bill isn't left paid with its expense gone.
      expect(bills.store['rent']!.budgetId, 'dec');
      expect(expenses.store['rentPaid']!.budgetId, 'dec');
      expect(expenses.store['rentPaid']!.billId, 'rent');
    });

    testWidgets('before the last 7 days one line says it is in ⋯, and the '
        'menu has it', (tester) async {
      await register([december], 'dec', DateTime(2026, 12, 19));
      await pump(tester, 'dec');

      expect(find.byKey(const Key('budgetPaidEarly')), findsOneWidget);
      expect(find.byKey(const Key('budgetStartNewPeriod')), findsNothing);
      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('budgetMenuStartNew')), findsOneWidget);
    });

    testWidgets('“Paid early? Start new budget period” opens the sheet on '
        'Today', (tester) async {
      await register([december], 'dec', DateTime(2026, 12, 19));
      await pump(tester, 'dec');

      final link = find.byKey(const Key('budgetPaidEarly'));
      expect(
        find.descendant(
          of: link,
          matching: find.text('Paid early? Start new budget period'),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();

      expect(find.byType(StartPeriodSheet), findsOneWidget);
      // Today is chosen, so the button starts January today.
      expect(find.text('Start January today'), findsOneWidget);
      expect(find.text('Set up January for 31 Dec'), findsNothing);
    });
  });

  testWidgets('not started: the dashed track, when Today follows it, and '
      '“Start it today instead”', (tester) async {
    await register([december, january], 'dec', DateTime(2026, 12, 28));
    await pump(tester, 'jan');

    expect(find.byKey(const Key('budgetNotStartedView')), findsOneWidget);
    expect(
      find.text('Starts in 3 days. Runs 31 Dec to 29 Jan.'),
      findsOneWidget,
    );
    expect(find.text('Starts Thu 31 Dec'), findsOneWidget);
    expect(
      find.text(
        'December stays active until it ends. Today follows January from '
        'Thu 31 Dec.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('budgetMakeActive')), findsNothing);

    await tester.tap(find.byKey(const Key('budgetStartToday')));
    await tester.pumpAndSettle();
    // "Today" is picked first, from "Start it today instead".
    expect(find.text('Start January today'), findsOneWidget);
    await tester.tap(find.byKey(const Key('newPeriodStart')));
    await tester.pumpAndSettle();

    final jan = budgets.budgets.singleWhere((b) => b.id == 'jan');
    expect(jan.startDate, DateTime(2026, 12, 28));
    expect(
      budgets.budgets.singleWhere((b) => b.id == 'dec').endDate,
      DateTime(2026, 12, 27),
    );
    expect(budgets.activeId, 'jan');
  });
}
