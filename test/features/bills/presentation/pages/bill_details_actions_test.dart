import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/line_outline_button.dart';
import 'package:monivo/core/widgets/money_shape.dart';
import 'package:monivo/features/dashboard/presentation/line/the_sum.dart';
import 'package:monivo/core/constants/app_spacing.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/bills/domain/usecases/mark_bill_unpaid_usecase.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bill_details_screen.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';

final household = BudgetEntity(
  id: 'household',
  name: 'Household',
  monthlyAmount: 30000,
  remainingAmount: 30000,
  currency: 'INR',
  startDate: DateTime(2026, 1, 1),
  endDate: DateTime(2099, 12, 31),
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

BillEntity rent({String? budgetId, bool isPaid = false}) => BillEntity(
  id: 'rent',
  title: 'Rent',
  amount: 100,
  currency: 'INR',
  category: BillCategory.rent,
  dueDate: DateTime(2026, 10, 5),
  budgetId: budgetId,
  reminderEnabled: false,
  isPaid: isPaid,
  paidDate: isPaid ? DateTime(2026, 10, 5, 10) : null,
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

/// What a successful payment of [bill] from Household returns.
BillPaymentOutcome paidOutcome(BillEntity bill) => BillPaymentOutcome(
  bill: bill.copyWith(isPaid: true),
  expense: ExpenseEntity(
    id: 'paid',
    budgetId: 'household',
    amount: bill.amount,
    categoryId: 'bills',
    note: 'Bill: ${bill.title}',
    date: DateTime(2026, 10, 5),
    time: DateTime(2026, 10, 5, 10),
    createdAt: DateTime(2026, 10, 5, 10),
    updatedAt: DateTime(2026, 10, 5, 10),
  ),
  budget: household,
);

void main() {
  late SafeSpendFakeBillRepository bills;
  late InMemoryExpenseRepository expenses;
  late FakePayBillUseCase payBill;
  late BillBloc bloc;

  setUp(() async {
    await getIt.reset();
    bills = SafeSpendFakeBillRepository();
    expenses = InMemoryExpenseRepository();
    payBill = FakePayBillUseCase(
      const BillError(
        BillFailure(type: BillErrorType.databaseFailure, message: 'not run'),
      ),
      target: BillSuccess(household),
    );
    getIt
      ..registerSingleton<BillRepository>(bills)
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: ListBudgetRepository([household]),
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<PayBillUseCase>(payBill)
      ..registerSingleton<MarkBillUnpaidUseCase>(
        MarkBillUnpaidUseCase(repository: bills, expenseRepository: expenses),
      );
  });

  tearDown(() async {
    await bloc.close();
    await getIt.reset();
  });

  Future<void> pumpDetails(
    WidgetTester tester,
    BillEntity bill, {
    bool fromReminder = false,
    bool payOnArrival = false,
    bool reducedMotion = false,
  }) async {
    bills.store[bill.id] = bill;
    bloc = buildTestBillBloc(bills, payBill: payBill, expenses: expenses);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: BlocProvider.value(
          value: bloc,
          child: BillDetailsScreen(
            billId: bill.id,
            fromReminder: fromReminder,
            payOnArrival: payOnArrival,
          ),
        ),
      ),
    );
    if (fromReminder && !reducedMotion) {
      // The bill is read, then its stop is marked as the page arrives.
      await tester.pump();
      await tester.pump();
      return;
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label, skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  // FilledButton.icon / OutlinedButton.icon build private subclasses.
  Finder button<T>(String label) => find.ancestor(
    of: find.text(label, skipOffstage: false),
    matching: find.byWidgetPredicate((w) => w is T),
  );

  Finder paidFrom(String value) => find.descendant(
    of: find.byKey(const ValueKey('paidFrom')),
    matching: find.text(value),
  );

  group('this bill\'s mark and Delete', () {
    MoneyShapeKind markOf(WidgetTester tester) => tester
        .widget<MoneyShape>(
          find.byWidgetPredicate(
            (w) =>
                w is MoneyShape &&
                (w.kind == MoneyShapeKind.bill ||
                    w.kind == MoneyShapeKind.branch),
            skipOffstage: false,
          ),
        )
        .kind;

    testWidgets('a linked bill is set aside: the filled bill square', (
      tester,
    ) async {
      await pumpDetails(tester, rent(budgetId: 'household'));
      expect(markOf(tester), MoneyShapeKind.bill);
    });

    testWidgets('a bill not linked is not set aside: the dashed square', (
      tester,
    ) async {
      await pumpDetails(tester, rent());
      expect(markOf(tester), MoneyShapeKind.branch);
    });

    for (final (name, budget) in [
      ('archived', household.copyWith(isArchived: true)),
      (
        'ended',
        household.copyWith(
          startDate: DateTime(2026, 9, 1),
          endDate: DateTime(2026, 9, 30),
        ),
      ),
    ]) {
      testWidgets('linked to an $name budget, nothing is set aside: the '
          'dashed square, as on Home', (tester) async {
        await getIt.unregister<ManageBudgetUseCase>();
        getIt.registerSingleton<ManageBudgetUseCase>(
          ManageBudgetUseCase(
            repository: ListBudgetRepository([budget]),
            reconcileTabs: FakeReconcileTabUseCase(),
          ),
        );
        await pumpDetails(tester, rent(budgetId: 'household'));
        expect(markOf(tester), MoneyShapeKind.branch);
        expect(find.text('Not set aside', skipOffstage: false), findsOneWidget);
        expect(
          find.textContaining('until it’s paid', skipOffstage: false),
          findsNothing,
        );
      });
    }

    testWidgets('Delete bill is ink, as Delete expense is', (tester) async {
      await pumpDetails(tester, rent());
      await tester.scrollUntilVisible(
        find.text('Delete bill'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(button<LineOutlineButton>('Delete bill'), findsOneWidget);
    });
  });

  group('opened from its reminder', () {
    final arrival = find.byKey(
      const Key('billStopArrival'),
      skipOffstage: false,
    );

    testWidgets('Mark paid is the page\'s one filled action and the bill\'s '
        'stop is marked as it arrives', (tester) async {
      await pumpDetails(
        tester,
        rent(budgetId: 'household'),
        fromReminder: true,
      );

      expect(arrival, findsOneWidget);
      Color edge() =>
          ((tester
                              .widget<DecoratedBox>(
                                find.descendant(
                                  of: arrival,
                                  matching: find.byType(DecoratedBox),
                                ),
                              )
                              .decoration
                          as BoxDecoration)
                      .border!
                  as Border)
              .top
              .color;
      expect(edge().a, greaterThan(0.9));
      await tester.pumpAndSettle();
      expect(edge().a, 0);

      expect(button<FilledButton>('Mark paid'), findsOneWidget);
      expect(button<LineOutlineButton>('Mark paid'), findsNothing);
      expect(
        find.byWidgetPredicate((w) => w is FilledButton, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        tester.getSize(button<FilledButton>('Mark paid')).height,
        greaterThanOrEqualTo(AppSizes.touchTarget),
      );
      expect(button<LineTextLink>('Paid outside this budget'), findsOneWidget);
    });

    testWidgets('no mark with reduced motion', (tester) async {
      await pumpDetails(
        tester,
        rent(budgetId: 'household'),
        fromReminder: true,
        reducedMotion: true,
      );
      expect(arrival, findsNothing);
      expect(button<FilledButton>('Mark paid'), findsOneWidget);
    });

    testWidgets('its Mark paid opens the pay sheet, ready to confirm', (
      tester,
    ) async {
      payBill.budgets = [household];
      await pumpDetails(
        tester,
        rent(budgetId: 'household'),
        fromReminder: true,
        payOnArrival: true,
      );
      await tester.pumpAndSettle();

      expect(find.text('Pay Rent'), findsOneWidget);
      expect(find.text('Mark paid ₹100'), findsOneWidget);

      // Closed, so the next test can open one.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pay Rent'), findsNothing);
    });

    testWidgets('a bill paid since opens without the pay sheet', (
      tester,
    ) async {
      payBill.budgets = [household];
      await pumpDetails(
        tester,
        rent(budgetId: 'household', isPaid: true),
        fromReminder: true,
        payOnArrival: true,
      );
      await tester.pumpAndSettle();

      expect(find.text('Pay Rent'), findsNothing);
      expect(find.text('Mark unpaid', skipOffstage: false), findsOneWidget);
    });
  });

  group('linked bill', () {
    testWidgets('shows where it is paid from, with Mark paid as the one '
        'action and paying outside as a link', (tester) async {
      await pumpDetails(tester, rent(budgetId: 'household'));

      expect(paidFrom('Paid from'), findsOneWidget);
      expect(paidFrom('Household'), findsOneWidget);
      expect(button<LineOutlineButton>('Mark paid'), findsOneWidget);
      expect(button<LineTextLink>('Paid outside this budget'), findsOneWidget);
      expect(find.text('Mark paid & record expense'), findsNothing);
      expect(find.text('Mark paid without an expense'), findsNothing);
    });

    testWidgets('Mark paid opens the pay sheet, which pays through PayBill '
        'from the budget at the amount due', (tester) async {
      payBill
        ..budgets = [household]
        ..result = BillSuccess(paidOutcome(rent(budgetId: 'household')));
      await pumpDetails(tester, rent(budgetId: 'household'));

      await tapButton(tester, 'Mark paid');
      expect(find.text('Pay Rent'), findsOneWidget);
      expect(find.text('Mark paid ₹100'), findsOneWidget);
      await tester.tap(find.byKey(const Key('billPaySave')));
      await tester.pumpAndSettle();

      expect(payBill.calls.single.billId, 'rent');
      expect(payBill.calls.single.amount, 100);
      expect(payBill.calls.single.budgetId, 'household');
      expect(payBill.calls.single.asExpense, isFalse);
      expect(find.text('Pay Rent'), findsNothing);
    });

    testWidgets('paid outside this budget warns that the set-aside money is '
        'released, then marks paid without an expense', (tester) async {
      await pumpDetails(tester, rent(budgetId: 'household'));

      await tapButton(tester, 'Paid outside this budget');
      expect(find.text('Paid outside Household?'), findsOneWidget);
      expect(
        find.text(
          "Rent won't be recorded as an expense. Use this only if the ₹100 "
          "didn't come from Household.",
        ),
        findsOneWidget,
      );
      // Without the engine's figures, the change in words.
      expect(
        find.text(
          "Free to spend goes up by ₹100 and today's amount rises with it.",
        ),
        findsOneWidget,
      );
      // Cancel holds the focus.
      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('paidOutsideCancel')))
            .autofocus,
        isTrue,
      );
      await tester.tap(find.text('Mark paid').last);
      await tester.pumpAndSettle();

      expect(bills.store['rent']!.isPaid, isTrue);
      expect(payBill.paidBillIds, isEmpty);
      expect(expenses.store, isEmpty);
    });

    testWidgets('paid outside shows Free to spend and today\'s amount '
        'from the engine, each from → to, read as "from … to …"', (
      tester,
    ) async {
      // A month that runs today, so today's amount moves visibly too.
      final now = DateTime.now();
      final month = household.copyWith(
        startDate: DateTime(now.year, now.month, now.day - 10),
        endDate: DateTime(now.year, now.month, now.day + 19),
      );
      final budgets = ListBudgetRepository([month]);
      await getIt.unregister<ManageBudgetUseCase>();
      getIt
        ..registerSingleton<ManageBudgetUseCase>(
          ManageBudgetUseCase(
            repository: budgets,
            reconcileTabs: FakeReconcileTabUseCase(),
          ),
        )
        ..registerSingleton<GetSafeToSpendUseCase>(
          fakeSafeToSpendUseCase(budgets, billRepository: bills),
        );
      final semantics = tester.ensureSemantics();
      await pumpDetails(tester, rent(budgetId: 'household'));

      await tapButton(tester, 'Paid outside this budget');
      final dialog = find.byKey(const Key('paidOutsideDialog'));
      expect(
        find.descendant(of: dialog, matching: find.text('Free to spend')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('Today\u2019s amount')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.textContaining('\u00A0→\u00A0'),
        ),
        findsNWidgets(2),
      );
      expect(
        find.bySemanticsLabel(RegExp('^Free to spend: from .+ to .+')),
        findsOneWidget,
      );
      expect(find.textContaining('rises with it'), findsNothing);
      semantics.dispose();

      await tester.tap(find.byKey(const Key('paidOutsideConfirm')));
      await tester.pumpAndSettle();
      expect(bills.store['rent']!.isPaid, isTrue);
      expect(expenses.store, isEmpty);
    });

    group('when the linked budget sets nothing aside for it (review: the '
        'dialog promised a safe-to-spend rise)', () {
      Future<void> useBudget(BudgetEntity budget) async {
        await getIt.unregister<ManageBudgetUseCase>();
        getIt.registerSingleton<ManageBudgetUseCase>(
          ManageBudgetUseCase(
            repository: ListBudgetRepository([budget]),
            reconcileTabs: FakeReconcileTabUseCase(),
          ),
        );
      }

      Future<void> expectPlainMarkPaid(WidgetTester tester) async {
        await tapButton(tester, 'Paid outside this budget');
        expect(find.textContaining('safe-to-spend'), findsNothing);
        expect(find.text('"Rent" will be marked as paid.'), findsOneWidget);
        await tester.tap(find.text('Mark paid').last);
        await tester.pumpAndSettle();
        expect(bills.store['rent']!.isPaid, isTrue);
        expect(expenses.store, isEmpty);
      }

      testWidgets('archived budget: plain mark-paid wording', (tester) async {
        await useBudget(household.copyWith(isArchived: true));
        await pumpDetails(tester, rent(budgetId: 'household'));
        await expectPlainMarkPaid(tester);
      });

      testWidgets('budget in another currency: plain mark-paid wording', (
        tester,
      ) async {
        await useBudget(household.copyWith(currency: 'USD'));
        await pumpDetails(tester, rent(budgetId: 'household'));
        await expectPlainMarkPaid(tester);
      });

      testWidgets('budget that ended: plain mark-paid wording', (tester) async {
        await useBudget(
          household.copyWith(
            startDate: DateTime(2026, 9, 1),
            endDate: DateTime(2026, 9, 30),
          ),
        );
        await pumpDetails(tester, rent(budgetId: 'household'));
        await expectPlainMarkPaid(tester);
      });
    });

    testWidgets('when no budget can take the payment it says why and '
        'offers to mark it paid without an expense', (tester) async {
      await pumpDetails(tester, rent(budgetId: 'household'));

      await tapButton(tester, 'Mark paid');

      expect(find.text('Pay Rent'), findsNothing);
      expect(
        find.textContaining(
          "No running budget in INR can record it as an expense, so it's "
          'marked paid without one.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Mark paid').last);
      await tester.pumpAndSettle();
      expect(bills.store['rent']!.isPaid, isTrue);
      expect(payBill.paidBillIds, isEmpty);
      expect(expenses.store, isEmpty);
    });

    testWidgets('mark as unpaid names the expense it deletes', (tester) async {
      expenses.store['e1'] = ExpenseEntity(
        id: 'e1',
        budgetId: 'household',
        amount: 100,
        categoryId: 'bills',
        note: 'Bill: Rent',
        date: DateTime(2026, 10, 5),
        time: DateTime(2026, 10, 5, 10),
        createdAt: DateTime(2026, 10, 5, 10),
        updatedAt: DateTime(2026, 10, 5, 10),
        billId: 'rent',
      );
      await pumpDetails(tester, rent(budgetId: 'household', isPaid: true));

      await tapButton(tester, 'Mark unpaid');
      expect(
        find.text(
          '"Rent" will go back to unpaid and the expense "Bill: Rent" '
          '(₹100, 5 Oct 2026) recorded for it will be deleted.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Mark unpaid'));
      await tester.pumpAndSettle();

      expect(bills.store['rent']!.isPaid, isFalse);
      expect(expenses.deletedIds, ['e1']);
    });
    testWidgets('mark as unpaid when the expense lookup fails says the '
        'payment expense will be deleted, never that it is kept (review)', (
      tester,
    ) async {
      expenses.store['e1'] = ExpenseEntity(
        id: 'e1',
        budgetId: 'household',
        amount: 100,
        categoryId: 'bills',
        note: 'Bill: Rent',
        date: DateTime(2026, 10, 5),
        time: DateTime(2026, 10, 5, 10),
        createdAt: DateTime(2026, 10, 5, 10),
        updatedAt: DateTime(2026, 10, 5, 10),
        billId: 'rent',
      );
      await getIt.unregister<MarkBillUnpaidUseCase>();
      getIt.registerSingleton<MarkBillUnpaidUseCase>(
        _PreviewFailsMarkBillUnpaidUseCase(bills, expenses),
      );
      await pumpDetails(tester, rent(budgetId: 'household', isPaid: true));

      await tapButton(tester, 'Mark unpaid');
      expect(find.textContaining('are kept'), findsNothing);
      expect(
        find.text(
          '"Rent" will go back to unpaid. Any expense recorded when it was '
          'marked paid will be deleted.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Mark unpaid'));
      await tester.pumpAndSettle();

      expect(bills.store['rent']!.isPaid, isFalse);
      expect(expenses.deletedIds, ['e1']);
    });
  });

  group('unlinked bill', () {
    testWidgets('says it is not linked, with Mark paid and a link to mark '
        'it paid without an expense', (tester) async {
      await pumpDetails(tester, rent());

      expect(paidFrom('Not linked'), findsOneWidget);
      expect(button<LineOutlineButton>('Mark paid'), findsOneWidget);
      expect(
        button<LineTextLink>('Mark paid without an expense'),
        findsOneWidget,
      );
      expect(find.text('Paid outside this budget'), findsNothing);
    });

    testWidgets('Mark paid opens the pay sheet, which says it is not set '
        'aside and pays through PayBill', (tester) async {
      payBill
        ..budgets = [household]
        ..result = BillSuccess(paidOutcome(rent()));
      await pumpDetails(tester, rent());

      await tapButton(tester, 'Mark paid');
      expect(find.text('Pay Rent'), findsOneWidget);
      expect(
        find.text('Not linked to a budget, so not set aside'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('billPaySave')));
      await tester.pumpAndSettle();

      expect(payBill.paidBillIds, ['rent']);
    });

    testWidgets('mark paid without an expense keeps the plain confirmation', (
      tester,
    ) async {
      await pumpDetails(tester, rent());

      await tapButton(tester, 'Mark paid without an expense');
      expect(find.text('"Rent" will be marked as paid.'), findsOneWidget);
      await tester.tap(find.text('Mark paid').last);
      await tester.pumpAndSettle();

      expect(bills.store['rent']!.isPaid, isTrue);
      expect(payBill.paidBillIds, isEmpty);
    });

    testWidgets('mark as unpaid without a recorded expense keeps expenses', (
      tester,
    ) async {
      await pumpDetails(tester, rent(isPaid: true));

      await tapButton(tester, 'Mark unpaid');
      expect(
        find.text(
          '"Rent" will go back to unpaid. Expenses already recorded for it '
          'are kept.',
        ),
        findsOneWidget,
      );
    });
  });

  // UX-111: a fact's label and value were two stops for a screen reader.
  testWidgets('a fact reads as one stop; its button stays separate', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpDetails(tester, rent(budgetId: 'household'));

    final fact = tester.getSemantics(paidFrom('Paid from'));
    expect(fact.label, 'Paid from\nHousehold');
    expect(tester.getSemantics(paidFrom('Household')), same(fact));
    final change = tester.getSemantics(find.text('Change'));
    expect(change, isNot(same(fact)));
    expect(change.label, 'Change');
    handle.dispose();
  });

  testWidgets('the details clear the side and bottom insets (UX-063)', (
    tester,
  ) async {
    // The route covers the navigation bar, so the gesture bar and a
    // landscape notch are this screen's to clear.
    tester.view.physicalSize = const Size(1200, 2700);
    tester.view.padding = const FakeViewPadding(left: 132, bottom: 102);
    addTearDown(tester.view.reset);
    await pumpDetails(tester, rent(budgetId: 'household'));

    final padding = tester
        .widget<ListView>(find.byType(ListView).first)
        .padding!
        .resolve(TextDirection.ltr);
    expect(padding.left, AppSpacing.md + 44);
    expect(padding.bottom, AppSpacing.md + 34);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final linked = rent(budgetId: 'household');
      bills.store[linked.id] = linked;
      bloc = buildTestBillBloc(bills, payBill: payBill, expenses: expenses);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 1600),
              textScaler: const TextScaler.linear(2),
            ),
            child: BlocProvider.value(
              value: bloc,
              child: BillDetailsScreen(billId: linked.id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

/// The real use case, except the confirmation's preview read fails.
class _PreviewFailsMarkBillUnpaidUseCase extends MarkBillUnpaidUseCase {
  _PreviewFailsMarkBillUnpaidUseCase(
    BillRepository bills,
    InMemoryExpenseRepository expenses,
  ) : super(repository: bills, expenseRepository: expenses);

  @override
  Future<BillResult<List<ExpenseEntity>>> expensesToRemove(
    String billId,
  ) async => const BillError(
    BillFailure(type: BillErrorType.databaseFailure, message: 'busy'),
  );
}
