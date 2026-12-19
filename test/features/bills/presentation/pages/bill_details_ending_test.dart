import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:monivo/features/bills/presentation/bloc/bill_event.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_state.dart';
import 'package:monivo/features/bills/presentation/pages/bill_details_screen.dart';
import 'package:monivo/features/bills/presentation/pay/bill_pay_sheet.dart';
import 'package:monivo/features/bills/presentation/widgets/bill_line_motion.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

// The spec's world: today Wed 9 Dec 2026, December runs 1–30 Dec.
final _now = DateTime(2026, 12, 9, 10);
DateTime _day(int d) => DateTime(2026, 12, d);

final _december = BudgetEntity(
  id: 'december',
  name: 'December',
  monthlyAmount: 30000,
  remainingAmount: 24000,
  currency: 'INR',
  startDate: _day(1),
  endDate: _day(30),
  createdAt: _day(1),
  updatedAt: _day(1),
);

BillEntity _bill(
  String id,
  String title,
  double amount,
  DateTime due, {
  String? budgetId,
  bool recurring = true,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: BillCategory.utilities,
  dueDate: due,
  budgetId: budgetId,
  isRecurring: recurring,
  recurrenceType: recurring ? RecurrenceType.monthly : RecurrenceType.none,
  reminderEnabled: false,
  createdAt: DateTime(2025, 11, 2),
  updatedAt: DateTime(2025, 11, 2),
);

final _electricity = _bill(
  'power',
  'Electricity',
  1850,
  _day(15),
  budgetId: 'december',
);
final _phone = _bill('phone', 'Phone', 399, _day(5));
final _passport = _bill(
  'pass',
  'Passport renewal',
  1500,
  _day(14),
  budgetId: 'december',
  recurring: false,
);

/// Electricity, paid monthly since Nov 2025: 13 payments, the last three
/// ₹1,810, ₹1,720, ₹1,910.
final _electricityPaid = [
  for (final (i, (date, amount)) in [
    (DateTime(2025, 11, 14), 1640.0),
    (DateTime(2025, 12, 15), 1980.0),
    (DateTime(2026, 1, 14), 2110.0),
    (DateTime(2026, 2, 13), 1870.0),
    (DateTime(2026, 3, 14), 1590.0),
    (DateTime(2026, 4, 15), 1760.0),
    (DateTime(2026, 5, 14), 2240.0),
    (DateTime(2026, 6, 13), 2380.0),
    (DateTime(2026, 7, 15), 2050.0),
    (DateTime(2026, 8, 14), 1930.0),
    (DateTime(2026, 9, 14), 1810.0),
    (DateTime(2026, 10, 14), 1720.0),
    (DateTime(2026, 11, 13), 1910.0),
  ].indexed)
    BillPaymentRecord(
      id: 'p$i',
      billId: 'power',
      amount: amount,
      currency: 'INR',
      paidDate: date,
      createdAt: date,
    ),
];

/// Pays as the app does: the bill moves on (or is marked paid) and a
/// payment is written, dated the day paid.
class _Paying extends FakePayBillUseCase {
  final SafeSpendFakeBillRepository repository;

  _Paying(this.repository)
    : super(
        const BillError(
          BillFailure(type: BillErrorType.databaseFailure, message: 'unset'),
        ),
        target: BillSuccess(_december),
        budgets: [_december],
      );

  @override
  Future<BillResult<BillPaymentOutcome>> call(
    String billId, {
    double? amount,
    DateTime? date,
    String? budgetId,
    String? categoryId,
  }) async {
    await super.call(
      billId,
      amount: amount,
      date: date,
      budgetId: budgetId,
      categoryId: categoryId,
    );
    final bill = repository.store[billId]!;
    final paid = amount ?? bill.amount;
    final after = bill.repeats
        ? bill.copyWith(dueDate: bill.nextDueDate)
        : bill.copyWith(isPaid: true, paidDate: _now);
    repository.store[billId] = after;
    repository.payments.add(
      BillPaymentRecord(
        id: 'paid_$billId',
        billId: billId,
        amount: paid,
        currency: bill.currency,
        paidDate: _day(9),
        createdAt: _now,
      ),
    );
    return BillSuccess(
      BillPaymentOutcome(
        bill: after,
        expense: ExpenseEntity(
          id: 'expense_$billId',
          budgetId: 'december',
          amount: paid,
          categoryId: 'bills',
          note: 'Bill: ${bill.title}',
          date: _day(9),
          time: _now,
          createdAt: _now,
          updatedAt: _now,
        ),
        budget: _december,
      ),
    );
  }
}

void main() {
  late SafeSpendFakeBillRepository bills;
  late InMemoryExpenseRepository expenses;
  late BillBloc bloc;
  late DateTime Function() detailsClock;
  late DateTime Function() sheetClock;

  setUp(() async {
    await getIt.reset();
    detailsClock = BillDetailsScreen.clock;
    sheetClock = BillPaySheet.clock;
    BillDetailsScreen.clock = () => _now;
    BillPaySheet.clock = () => _now;
    bills = SafeSpendFakeBillRepository();
    expenses = InMemoryExpenseRepository();
    getIt
      ..registerSingleton<BillRepository>(bills)
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: ListBudgetRepository([_december], 'december'),
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<PayBillUseCase>(_Paying(bills))
      ..registerSingleton<MarkBillUnpaidUseCase>(
        MarkBillUnpaidUseCase(repository: bills, expenseRepository: expenses),
      );
  });

  tearDown(() async {
    BillDetailsScreen.clock = detailsClock;
    BillPaySheet.clock = sheetClock;
    await bloc.close();
    await getIt.reset();
  });

  Future<void> pumpDetails(
    WidgetTester tester,
    BillEntity bill, {
    List<BillPaymentRecord> payments = const [],
    Size size = const Size(400, 2000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    bills.store[bill.id] = bill;
    bills.payments.addAll(payments);
    bloc = buildTestBillBloc(
      bills,
      payBill: getIt<PayBillUseCase>(),
      expenses: expenses,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(
          value: bloc,
          child: BillDetailsScreen(billId: bill.id),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// Fixed steps: pumpAndSettle would run the notice's 4 s countdown out.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 20) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// Steps until [finder] shows (at most 3 s).
  Future<void> until(WidgetTester tester, Finder finder) async {
    for (var t = 0; t < 3000 && finder.evaluate().isEmpty; t += 20) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(finder, findsWidgets);
  }

  Finder text(String s) => find.text(s, skipOffstage: false);
  Finder notice(String s) => find.textContaining(s, findRichText: true);
  Finder moving() => find.byType(BillFillMove);

  /// Pays [bill] in its sheet, at the amount due.
  Future<void> payInSheet(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Mark paid', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark paid'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('billPaySave')));
  }

  testWidgets('a year of payments folds behind one row, which opens in '
      'place', (tester) async {
    await pumpDetails(tester, _electricity, payments: _electricityPaid);

    expect(text('10 earlier payments'), findsOneWidget);
    expect(text('Since 14 Nov 2025'), findsOneWidget);
    expect(text('Paid 14 Sep'), findsOneWidget);
    expect(text('Paid 14 Nov 2025'), findsNothing);

    await tester.tap(find.byKey(const Key('billPaymentsFold')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(text('10 earlier payments'), findsNothing);
    expect(text('Paid 14 Nov 2025'), findsOneWidget);
    expect(text('Paid 13 Nov'), findsOneWidget);
  });

  testWidgets('paid in the sheet: the stop turns paid where it stands, then '
      'the fill steps on to the next date', (tester) async {
    await pumpDetails(tester, _electricity, payments: _electricityPaid);
    expect(text('Due Tue 15 Dec, in 6 days'), findsOneWidget);

    await payInSheet(tester);
    // The sheet ticks; the page keeps its state until the sheet has gone.
    await until(tester, text('Paid'));
    expect(text('Due Tue 15 Dec, in 6 days'), findsOneWidget);

    // Paid where it stood, with what it did; the next date not yet moved.
    await until(tester, text('Paid 9 Dec'));
    expect(text('Paid 9 Dec'), findsOneWidget);
    expect(text('₹1,850'), findsWidgets);
    expect(text('From what December set aside'), findsOneWidget);
    expect(text('Then 15 Jan 2027'), findsOneWidget);

    // The step.
    await run(tester, 260);
    expect(moving(), findsOneWidget);
    await run(tester, 900);
    expect(moving(), findsNothing);
    expect(find.text('Pay Electricity'), findsNothing);
    expect(text('Due Fri 15 Jan 2027, in 37 days'), findsOneWidget);
    expect(
      text('Due after December ends, so not set aside yet'),
      findsOneWidget,
    );
    expect(text('Then 15 Feb 2027'), findsOneWidget);
    expect(text('Then 15 Jan 2027'), findsNothing);
    // The paid stop stays in the past, saying what it did; the fold holds.
    expect(text('Paid 9 Dec'), findsOneWidget);
    expect(text('From what December set aside'), findsOneWidget);
    expect(text('10 earlier payments'), findsOneWidget);
    expect(notice('Electricity paid, ₹1,850.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unlinked bill says what it took from today', (tester) async {
    await pumpDetails(tester, _phone);
    expect(text('Not linked, so not set aside'), findsOneWidget);

    bloc.add(
      BillPayWithExpense(
        'phone',
        amount: 399,
        date: _day(9),
        budgetId: 'december',
        categoryId: 'bills',
        notice: const BillPaidNotice(figure: '₹169.18', words: ' left today.'),
      ),
    );
    await until(tester, text('Paid 9 Dec'));
    expect(text('Came out of today: ₹169.18 left today'), findsOneWidget);
    await run(tester, 1000);
    expect(text('Due Tue 5 Jan 2027, in 27 days'), findsOneWidget);
    expect(text('Not linked, so not set aside'), findsOneWidget);
    expect(text('Then 5 Feb 2027'), findsOneWidget);
    expect(notice('Phone paid, ₹399. ₹169.18 left today.'), findsOneWidget);
  });

  testWidgets('a one-time bill shows its payment once and its line runs on '
      'to an end mark', (tester) async {
    await pumpDetails(tester, _passport);

    await payInSheet(tester);
    await until(tester, text('Paid 9 Dec'));
    await run(tester, 1000);

    expect(text('Paid 9 Dec'), findsOneWidget);
    expect(text('₹1,500'), findsWidgets);
    expect(text('Mark unpaid'), findsOneWidget);
    expect(text('Nothing more due'), findsOneWidget);
    expect(text('A one-time bill'), findsOneWidget);
    expect(notice('Passport renewal paid, ₹1,500.'), findsOneWidget);
  });

  testWidgets('with reduced motion the page changes at once once the sheet '
      'has gone', (tester) async {
    reduceMotion(tester);
    await pumpDetails(tester, _electricity, payments: _electricityPaid);

    await payInSheet(tester);
    await until(tester, text('Due Fri 15 Jan 2027, in 37 days'));
    // No paid-where-it-stands beat and nothing moving.
    expect(text('Then 15 Feb 2027'), findsOneWidget);
    expect(moving(), findsNothing);
    expect(find.byType(BillGhost), findsNothing);
    await run(tester, 100);
    expect(notice('Electricity paid, ₹1,850.'), findsOneWidget);
  });

  testWidgets('a tap mid-step lands everything at once', (tester) async {
    await pumpDetails(tester, _electricity, payments: _electricityPaid);

    await payInSheet(tester);
    await until(tester, text('Paid 9 Dec'));
    await run(tester, 240);
    expect(moving(), findsOneWidget);

    await tester.tap(text('Due time'));
    await tester.pump();
    expect(moving(), findsNothing);
    expect(find.byType(BillGhost), findsNothing);
    expect(text('Due Fri 15 Jan 2027, in 37 days'), findsOneWidget);
    expect(notice('Electricity paid, ₹1,850.'), findsOneWidget);
  });

  testWidgets('Undo puts the bill back on its date, without the payment', (
    tester,
  ) async {
    await pumpDetails(tester, _electricity, payments: _electricityPaid);

    await payInSheet(tester);
    await until(tester, notice('Electricity paid'));
    await tester.tap(find.byKey(const Key('billPaidUndoAction')));
    await run(tester, 600);

    expect(find.text('Payment undone'), findsOneWidget);
    expect(text('Due Tue 15 Dec, in 6 days'), findsOneWidget);
    expect(text('Then 15 Jan 2027'), findsOneWidget);
    expect(text('Paid 9 Dec'), findsNothing);
    expect(bills.store['power'], _electricity);
    expect(bills.payments, _electricityPaid);
  });

  group('when the page goes first', () {
    final navigator = GlobalKey<NavigatorState>();

    /// Details pushed over a plain screen, as from Bills; the bloc outlives
    /// the page (the list's, here).
    Future<void> pushDetails(
      WidgetTester tester,
      BillEntity bill, {
      List<BillPaymentRecord> payments = const [],
    }) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      bills.store[bill.id] = bill;
      bills.payments.addAll(payments);
      bloc = buildTestBillBloc(
        bills,
        payBill: getIt<PayBillUseCase>(),
        expenses: expenses,
      );
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: bloc,
            child: BillDetailsScreen(billId: bill.id),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Undo on the notice after leaving the page still takes the '
        'payment back', (tester) async {
      await pushDetails(tester, _electricity, payments: _electricityPaid);

      await payInSheet(tester);
      await until(tester, notice('Electricity paid'));
      navigator.currentState!.pop();
      await run(tester, 400);
      expect(find.byType(BillDetailsScreen), findsNothing);

      await tester.tap(find.byKey(const Key('billPaidUndoAction')));
      await run(tester, 400);
      expect(tester.takeException(), isNull);
      expect(bills.store['power'], _electricity);
      expect(bills.payments, _electricityPaid);
    });

    testWidgets('left before the notice was due, the notice and its Undo '
        'still come', (tester) async {
      await pushDetails(tester, _electricity, payments: _electricityPaid);

      await payInSheet(tester);
      await until(tester, text('Paid 9 Dec'));
      expect(notice('Electricity paid'), findsNothing);
      navigator.currentState!.pop();
      // Gone once the route's exit has run.
      await run(tester, 400);
      expect(find.byType(BillDetailsScreen), findsNothing);
      expect(tester.takeException(), isNull);
      expect(notice('Electricity paid, ₹1,850.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('billPaidUndoAction')));
      await run(tester, 400);
      expect(bills.store['power'], _electricity);
    });

    testWidgets('a page left while it can\'t show the bill closes cleanly', (
      tester,
    ) async {
      await pushDetails(tester, _electricity);
      bills.store.clear();
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: bloc,
            child: const BillDetailsScreen(billId: 'gone'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bill not found'), findsOneWidget);

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('with no preview, the notice names the amount paid, not the '
      'amount due', (tester) async {
    await pumpDetails(tester, _electricity, payments: _electricityPaid);

    bloc.add(
      BillPayWithExpense(
        'power',
        amount: 1700,
        date: _day(9),
        budgetId: 'december',
        categoryId: 'bills',
      ),
    );
    await until(tester, notice('Electricity paid'));
    expect(notice('Electricity paid, ₹1,700.'), findsOneWidget);
    expect(text('Paid 9 Dec'), findsOneWidget);
    expect(text('₹1,700'), findsWidgets);
    // No preview: it was set aside, nothing more is claimed.
    expect(text('From what December set aside'), findsOneWidget);
  });
}
