import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/dates/date_range_format.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/bills/domain/usecases/mark_bill_unpaid_usecase.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bill_details_screen.dart';
import 'package:monivo/features/bills/presentation/pages/bill_payment_dialogs.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/bills/presentation/widgets/bill_list_motion.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

/// UX-100: Undo on bill details (mark paid, pay & record) and after a
/// delete, which pops details, so the Undo is tapped on the bills list once
/// the details' bloc has closed.
void main() {
  final now = DateTime.now();
  DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);

  final household = BudgetEntity(
    id: 'household',
    name: 'Household',
    monthlyAmount: 30000,
    remainingAmount: 30000,
    currency: 'INR',
    startDate: day(-10),
    endDate: day(20),
    createdAt: day(-10),
    updatedAt: day(-10),
  );

  BillEntity rent({bool recurring = false}) => BillEntity(
    id: 'rent',
    title: 'Rent',
    amount: 100,
    currency: 'INR',
    category: BillCategory.rent,
    dueDate: day(3),
    isRecurring: recurring,
    recurrenceType: recurring ? RecurrenceType.monthly : RecurrenceType.none,
    reminderEnabled: false,
    createdAt: day(-30),
    updatedAt: day(-30),
  );

  final earlierPayment = BillPaymentRecord(
    id: 'payment-0',
    billId: 'rent',
    amount: 100,
    currency: 'INR',
    paidDate: day(-27),
    createdAt: day(-27),
  );

  late SafeSpendFakeBillRepository bills;
  late InMemoryExpenseRepository expenses;
  late PayBillUseCase pay;
  late BillBloc Function() originalFactory;

  BillBloc newBloc() =>
      buildTestBillBloc(bills, payBill: pay, expenses: expenses);

  setUp(() async {
    await getIt.reset();
    bills = SafeSpendFakeBillRepository();
    expenses = InMemoryExpenseRepository();
    final budgets = ListBudgetRepository([household], household.id);
    pay = PayBillUseCase(
      billRepository: bills,
      budgetRepository: budgets,
      expenseRepository: expenses,
    );
    getIt
      ..registerSingleton<BillRepository>(bills)
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: budgets,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<PayBillUseCase>(pay)
      ..registerSingleton<MarkBillUnpaidUseCase>(
        MarkBillUnpaidUseCase(repository: bills, expenseRepository: expenses),
      );
    originalFactory = BillPaymentDialogs.undoBlocFactory;
    BillPaymentDialogs.undoBlocFactory = newBloc;
  });

  tearDown(() async {
    BillPaymentDialogs.undoBlocFactory = originalFactory;
    await getIt.reset();
  });

  /// The bills list with details pushed on top, each route with its own
  /// bloc as in the app (closed when the route goes).
  Future<GoRouter> pumpApp(WidgetTester tester, BillEntity bill) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    bills.store[bill.id] = bill;
    final router = GoRouter(
      initialLocation: '/bills',
      routes: [
        GoRoute(
          path: '/bills',
          builder: (_, _) => BlocProvider(
            create: (_) => newBloc(),
            child: const BillsListScreen(),
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) => BlocProvider(
                create: (_) => newBloc(),
                child: BillDetailsScreen(billId: state.pathParameters['id']!),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
    router.push('/bills/${bill.id}');
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label, skipOffstage: false).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  /// The paid ending and its notice, in fixed steps: pumpAndSettle would
  /// run the notice's 4 s countdown out.
  Future<void> settleEnding(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Finder onDetails(Finder finder) =>
      find.descendant(of: find.byType(BillDetailsScreen), matching: finder);

  // Failed on the old code: details showed a plain snackbar, no Undo.
  testWidgets('details: mark paid on a recurring bill offers Undo, which '
      'moves the due date back and removes the payment', (tester) async {
    final original = rent(recurring: true);
    bills.payments.add(earlierPayment);
    await pumpApp(tester, original);

    await tapButton(tester, 'Mark paid without an expense');
    await tester.tap(find.text('Mark paid').last);
    await settleEnding(tester);
    expect(bills.store['rent']!.dueDate, original.nextDueDate);
    expect(bills.payments, hasLength(2));
    // The bill's row on the line names its due day.
    String dueDay(DateTime d) => AppDates.weekday(d, now: DateTime.now());
    expect(
      onDetails(find.textContaining(dueDay(original.nextDueDate))),
      findsOne,
    );

    await tester.tap(find.byKey(const Key('billPaidUndoAction')));
    await tester.pumpAndSettle();

    expect(bills.store['rent'], original);
    expect(bills.payments, [earlierPayment]);
    expect(find.text('Payment undone'), findsOneWidget);
    // Details show the restored due date again.
    expect(onDetails(find.textContaining(dueDay(original.dueDate))), findsOne);
    expect(
      onDetails(find.textContaining(dueDay(original.nextDueDate))),
      findsNothing,
    );
  });

  // Failed on the old code: plain spending offered no Undo anywhere.
  testWidgets('details: paying in the sheet adds the expense and offers '
      'Undo, which deletes that expense and restores the bill', (tester) async {
    final original = rent();
    await pumpApp(tester, original);

    await tester.tap(onDetails(find.byKey(const Key('billDetailsMarkPaid'))));
    await tester.pumpAndSettle();
    expect(find.text('Pay Rent'), findsOneWidget);
    await tester.tap(find.byKey(const Key('billPaySave')));
    await settleEnding(tester);
    expect(find.text('Pay Rent'), findsNothing);
    expect(bills.store['rent']!.isPaid, isTrue);
    expect(expenses.store.values.single.billId, isNull);
    final recorded = expenses.store.keys.single;

    await tester.tap(find.byKey(const Key('billPaidUndoAction')));
    await tester.pumpAndSettle();

    expect(expenses.deletedIds, [recorded]);
    expect(expenses.store, isEmpty);
    expect(bills.store['rent'], original);
    expect(bills.payments, isEmpty);
    expect(onDetails(find.text('Mark unpaid')), findsNothing);
  });

  // Failed on the old code: delete showed "Bill deleted" with no Undo.
  testWidgets('delete pops details; Undo on the list brings the bill back '
      'with its payment history', (tester) async {
    final original = rent(recurring: true);
    bills.payments.add(earlierPayment);
    await pumpApp(tester, original);

    await tapButton(tester, 'Delete bill');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(BillDetailsScreen), findsNothing);
    expect(bills.store, isEmpty);
    expect(find.byKey(const Key('billDeletedUndoSnackBar')), findsOneWidget);
    expect(find.text('Rent'), findsNothing);

    // Details' bloc has closed: the undo runs on a short-lived one.
    await tester.tap(find.byKey(const Key('billDeletedUndoAction')));
    await tester.pumpAndSettle();

    expect(bills.store['rent'], original);
    expect(bills.payments, [earlierPayment]);
    expect(find.text('Rent is back'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
  });

  group('Undo of a delete, on the list', () {
    /// Rent deleted, with Water due after it still listed.
    Future<double> deleteRent(WidgetTester tester) async {
      bills.store['water'] = rent().copyWith(
        id: 'water',
        title: 'Water',
        dueDate: day(6),
      );
      final router = await pumpApp(tester, rent());
      router.pop();
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.text('Water')).dy;
      unawaited(router.push('/bills/rent'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Delete bill');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Rent'), findsNothing);
      return before;
    }

    /// The row's fade as painted.
    double opacity(WidgetTester tester) => tester
        .renderObjectList<RenderBillFlip>(
          find.ancestor(
            of: find.text('Rent'),
            matching: find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == '_BillFlipBox',
            ),
          ),
        )
        .single
        .seenOpacity;

    testWidgets('it fades in at its place as the row after it glides down', (
      tester,
    ) async {
      final before = await deleteRent(tester);
      final closed = tester.getTopLeft(find.text('Water')).dy;
      expect(closed, lessThan(before));

      await tester.tap(find.byKey(const Key('billDeletedUndoAction')));
      final water = <double>[];
      final faded = <double>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        water.add(tester.getTopLeft(find.text('Water')).dy);
        if (find.text('Rent').evaluate().isNotEmpty) {
          faded.add(opacity(tester));
        }
      }
      expect(
        water.where((y) => y > closed + 1 && y < before - 1),
        isNotEmpty,
        reason: 'it glides rather than jumps',
      );
      expect(faded.where((o) => o > 0 && o < 1), isNotEmpty);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Water')).dy, closeTo(before, 0.5));
      expect(opacity(tester), 1);
      expect(bills.store, contains('rent'));
    });

    testWidgets('reduced motion: there at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final before = await deleteRent(tester);
      await tester.tap(find.byKey(const Key('billDeletedUndoAction')));
      for (var i = 0; i < 10 && find.text('Rent').evaluate().isEmpty; i++) {
        await tester.pump();
      }
      expect(opacity(tester), 1);
      expect(tester.getTopLeft(find.text('Water')).dy, closeTo(before, 0.5));
      await tester.pumpAndSettle();
    });

    testWidgets('left while it comes back: nothing throws', (tester) async {
      await deleteRent(tester);
      await tester.tap(find.byKey(const Key('billDeletedUndoAction')));
      for (var i = 0; i < 10 && find.text('Rent').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  });
}
