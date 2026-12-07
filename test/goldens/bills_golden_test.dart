@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bill_form_screen.dart';
import 'package:monivo/features/bills/presentation/pay/bill_pay_sheet.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';

import '../helpers/bill_payment_fakes.dart';
import '../helpers/bill_ui_fakes.dart';
import '../helpers/pay_later_fakes.dart';
import '../helpers/safe_to_spend_fakes.dart';
import 'golden_harness.dart';

// The spec's world (CONTRACT.md): December ₹30,000, 1–30 Dec, today Wed
// 9 Dec 2026. ₹6,000 spent, ₹300 of it today; Electricity ₹1,850 (15 Dec)
// and Water ₹350 (20 Dec) set aside; ₹1,000 kept aside, ₹2,000 savings
// goal. Today's Safe Spending (18,800 + 300) ÷ 22 = ₹868.18.
final _today = DateTime(2026, 12, 9, 10);
DateTime _day(int d) => DateTime(2026, 12, d);

BudgetEntity _budget(String id, String name) => BudgetEntity(
  id: id,
  name: name,
  monthlyAmount: 30000,
  remainingAmount: 24000,
  currency: 'INR',
  startDate: _day(1),
  endDate: _day(30),
  createdAt: _day(1),
  updatedAt: _day(1),
);

final _december = _budget('december', 'December');
final _personal = _budget('personal', 'Personal');

class _December implements GetSafeToSpendUseCase {
  @override
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async => SafeToSpendInput(
    budgetId: budgetId,
    budgetName: budgetId == 'december' ? 'December' : 'Personal',
    currency: 'INR',
    startDate: _day(1),
    endDate: _day(30),
    today: _day(9),
    budgetAmount: 30000,
    periodSpent: 6000,
    todaySpent: 300,
    commitments: [
      if (budgetId == 'december') ...[
        CommitmentOccurrence(
          billId: 'power',
          title: 'Electricity',
          amount: 1850,
          dueDate: _day(15),
        ),
        CommitmentOccurrence(
          billId: 'water',
          title: 'Water',
          amount: 350,
          dueDate: _day(20),
        ),
      ],
    ],
    reservedAmount: 1000,
    savingsTarget: 2000,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements ExpenseRepository {
  @override
  Future<List<ExpenseCategory>> getCategories() async => const [
    ExpenseCategory(
      id: 'bills',
      name: 'Bills',
      icon: 'receipt_long',
      colorHex: '#3D5AFE',
    ),
    ExpenseCategory(
      id: 'food',
      name: 'Food',
      icon: 'restaurant',
      colorHex: '#FF7043',
    ),
    ExpenseCategory(
      id: 'grocery',
      name: 'Grocery',
      icon: 'local_grocery_store',
      colorHex: '#43A047',
    ),
    ExpenseCategory(
      id: 'travel',
      name: 'Travel',
      icon: 'flight',
      colorHex: '#1E88E5',
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

BillEntity _bill(
  String id,
  String title,
  double amount,
  DateTime due, {
  String? budgetId,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: BillCategory.other,
  dueDate: due,
  budgetId: budgetId,
  isRecurring: true,
  recurrenceType: RecurrenceType.monthly,
  reminderEnabled: false,
  createdAt: _day(1),
  updatedAt: _day(1),
);

void main() {
  late DateTime Function() formClock;
  late DateTime Function() sheetClock;

  setUp(() async {
    await getIt.reset();
    formClock = BillFormScreen.clock;
    sheetClock = BillPaySheet.clock;
    BillFormScreen.clock = () => _today;
    BillPaySheet.clock = () => _today;
    getIt
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: ListBudgetRepository([_december, _personal], 'december'),
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<GetSafeToSpendUseCase>(_December())
      ..registerSingleton<GetCategoriesUseCase>(
        GetCategoriesUseCase(repository: _Categories()),
      );
  });

  tearDown(() async {
    BillFormScreen.clock = formClock;
    BillPaySheet.clock = sheetClock;
    await getIt.reset();
  });

  /// Pumps [build] in light and dark at 1× and 2× text, runs [act], and
  /// compares each against `goldens/<name>.<theme>.<scale>x.png`.
  Future<void> matrix(
    WidgetTester tester,
    String name,
    Widget Function() build, {
    Future<void> Function(WidgetTester tester)? act,
    Future<void> Function(WidgetTester tester)? after,
    Size size = const Size(360, 900),
  }) async {
    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = size * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(const SizedBox());
        // Like goldenFrame, but the text scale reaches the routes pushed
        // over the screen too (the pay sheet).
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: brightness == Brightness.light
                ? AppTheme.lightTheme
                : AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: build(),
          ),
        );
        await tester.pumpAndSettle();
        if (act != null) await act(tester);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp).first,
          matchesGoldenFile(
            'goldens/$name.${brightness.name}.${scale.toStringAsFixed(0)}x.png',
          ),
        );
        if (after != null) await after(tester);
      }
    }
  }

  Widget form(BillBloc bloc) => BlocProvider.value(
    value: bloc,
    child: Router.withConfig(
      config: GoRouter(
        routes: [GoRoute(path: '/', builder: (_, _) => const BillFormScreen())],
      ),
    ),
  );

  testWidgets('bill form, blank', (tester) async {
    final bloc = buildTestBillBloc(SafeSpendFakeBillRepository());
    addTearDown(bloc.close);
    await matrix(tester, 'bill_form', () => form(bloc));
  }, skip: goldenSkip);

  testWidgets('bill form, Internet on Sun 20 Dec', (tester) async {
    final bloc = buildTestBillBloc(SafeSpendFakeBillRepository());
    addTearDown(bloc.close);
    await matrix(
      tester,
      'bill_form_filled',
      () => form(bloc),
      size: const Size(360, 1000),
      act: (tester) async {
        await tester.enterText(
          find.byKey(const Key('billNameField')),
          'Internet',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Amount'),
          '1100',
        );
        await tester.tap(find.byKey(const Key('billDueField')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('20'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
      },
    );
  }, skip: goldenSkip);

  Future<void> paySheet(
    WidgetTester tester,
    String name,
    BillEntity bill, {
    String? amount,
  }) async {
    final bills = SafeSpendFakeBillRepository([bill]);
    final pay = FakePayBillUseCase(
      const BillError(
        BillFailure(type: BillErrorType.databaseFailure, message: ''),
      ),
      target: BillSuccess(_december),
      budgets: [_december, _personal],
    );
    getIt.registerSingleton<PayBillUseCase>(pay);
    final bloc = buildTestBillBloc(bills, payBill: pay);
    addTearDown(bloc.close);
    await matrix(
      tester,
      name,
      () => BlocProvider.value(
        value: bloc,
        child: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => BillPaySheet.show(context, bill),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
      act: (tester) async {
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        if (amount != null) {
          await tester.tap(find.byKey(const Key('billPayAmount')));
          await tester.pumpAndSettle();
          for (final digit in amount.split('')) {
            await tester.tap(
              find
                  .descendant(
                    of: find.byType(BottomSheet),
                    matching: find.text(digit),
                  )
                  .last,
            );
            await tester.pump();
          }
        }
      },
      // Closes the sheet, so the next pass can open it again.
      after: (tester) async {
        Navigator.of(tester.element(find.byType(BillPaySheet))).pop();
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('pay sheet, set-aside Electricity', (tester) async {
    await paySheet(
      tester,
      'bill_pay',
      _bill('power', 'Electricity', 1850, _day(15), budgetId: 'december'),
    );
  }, skip: goldenSkip);

  testWidgets('pay sheet, Electricity came to ₹1,912', (tester) async {
    await paySheet(
      tester,
      'bill_pay_more',
      _bill('power', 'Electricity', 1850, _day(15), budgetId: 'december'),
      amount: '1912',
    );
  }, skip: goldenSkip);

  testWidgets('pay sheet, overdue Phone not linked', (tester) async {
    await paySheet(
      tester,
      'bill_pay_phone',
      _bill('phone', 'Phone', 399, _day(5)),
    );
  }, skip: goldenSkip);
}
