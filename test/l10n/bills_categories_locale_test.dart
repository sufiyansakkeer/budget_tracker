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
import 'package:monivo/features/bills/presentation/pages/bill_details_screen.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/archive_category_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/delete_category_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/load_categories_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/save_category_usecase.dart';
import 'package:monivo/features/categories/presentation/bloc/category_bloc.dart';
import 'package:monivo/features/categories/presentation/pages/category_management_screen.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/categories/domain/usecases/category_usecases_test.dart'
    show FakeCategoryRepository, cat;
import '../goldens/golden_harness.dart';
import '../helpers/bill_payment_fakes.dart';
import '../helpers/bill_ui_fakes.dart';
import '../helpers/pay_later_fakes.dart';
import '../helpers/safe_to_spend_fakes.dart';

// Today is Wed 9 Dec 2026; December runs 1–30 Dec.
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
  DateTime? paidOn,
  bool recurring = false,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: BillCategory.other,
  dueDate: due,
  budgetId: budgetId,
  isPaid: paidOn != null,
  paidDate: paidOn,
  isRecurring: recurring,
  recurrenceType: recurring ? RecurrenceType.monthly : RecurrenceType.none,
  reminderEnabled: recurring,
  createdAt: _day(1),
  updatedAt: _day(1),
);

/// Overdue, due soon, after the budget, paid: every kind of row.
final _world = [
  _bill('phone', 'Phone', 399, _day(5)),
  _bill('power', 'Electricity', 1850, _day(15), budgetId: 'december'),
  _bill('netflix', 'Netflix', 649, _day(18), recurring: true),
  _bill('rent', 'Rent', 12000, DateTime(2027, 1, 1), budgetId: 'december'),
  _bill('internet', 'Internet', 999, _day(19), paidOn: _day(3)),
];

enum _Screen { billsList, billDetailsUnpaid, billDetailsPaid, categories }

void main() {
  // The app's own fonts (Bricolage, then the Noto Arabic and Devanagari
  // fallbacks), so text is measured as on a phone and an overflow shows.
  setUpAll(loadAppFonts);

  late DateTime Function() listClock;
  late DateTime Function() detailsClock;
  late SafeSpendFakeBillRepository bills;

  setUp(() async {
    L10n.current = L10n.english;
    await getIt.reset();
    listClock = BillsListScreen.clock;
    detailsClock = BillDetailsScreen.clock;
    BillsListScreen.clock = () => _now;
    BillDetailsScreen.clock = () => _now;
    bills = SafeSpendFakeBillRepository(_world);
    getIt
      ..registerSingleton<BillRepository>(bills)
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: ListBudgetRepository([_december], 'december'),
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<PayBillUseCase>(
        FakePayBillUseCase(
          const BillError(
            BillFailure(type: BillErrorType.invalidInput, message: 'unused'),
          ),
        ),
      )
      ..registerSingleton<MarkBillUnpaidUseCase>(
        MarkBillUnpaidUseCase(
          repository: bills,
          expenseRepository: InMemoryExpenseRepository(),
        ),
      );
  });

  tearDown(() async {
    BillsListScreen.clock = listClock;
    BillDetailsScreen.clock = detailsClock;
    L10n.current = L10n.english;
    await getIt.reset();
  });

  Widget screenFor(_Screen screen) {
    switch (screen) {
      case _Screen.categories:
        final repo = FakeCategoryRepository();
        repo.store['food'] = cat('food', name: 'Food');
        repo.store['custom'] = cat('custom', name: 'Coffee', isSystem: false);
        repo.store['old'] = cat('old', name: 'Old', isArchived: true);
        return BlocProvider(
          create: (_) => CategoryBloc(
            loadCategories: LoadCategoriesUseCase(repository: repo),
            saveCategory: SaveCategoryUseCase(
              repository: repo,
              idGenerator: () => 'n1',
            ),
            archiveCategory: ArchiveCategoryUseCase(repository: repo),
            deleteCategory: DeleteCategoryUseCase(repository: repo),
          ),
          child: const CategoryManagementScreen(),
        );
      case _Screen.billsList:
      case _Screen.billDetailsUnpaid:
      case _Screen.billDetailsPaid:
        final bloc = buildTestBillBloc(bills);
        addTearDown(bloc.close);
        return BlocProvider<BillBloc>.value(
          value: bloc,
          child: switch (screen) {
            _Screen.billsList => const BillsListScreen(embedded: true),
            _Screen.billDetailsUnpaid => const BillDetailsScreen(
              billId: 'netflix',
            ),
            _ => const BillDetailsScreen(billId: 'internet'),
          },
        );
    }
  }

  /// The screen as the app builds it: the language's delegates, the
  /// locale, and [L10nScope] under MaterialApp.
  Future<void> pump(
    WidgetTester tester,
    Locale locale,
    _Screen screen, {
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 750) * 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: L10n.delegates,
        supportedLocales: L10n.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: L10nScope(child: child!),
        ),
        home: screenFor(screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  TextDirection directionOf(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(Scaffold).first));

  for (final (code, direction) in [
    ('ar', TextDirection.rtl),
    ('hi', TextDirection.ltr),
  ]) {
    group(code, () {
      for (final screen in _Screen.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('${screen.name} at ${scale}x reads $direction with no '
              'overflow', (tester) async {
            await pump(tester, Locale(code), screen, textScale: scale);
            // An overflow is reported as an exception; none may be left.
            expect(tester.takeException(), isNull);
            expect(directionOf(tester), direction);
            expect(L10n.current.localeName, code);
          });
        }
      }

      testWidgets('the bills list speaks the language', (tester) async {
        final l = lookupAppLocalizations(Locale(code));
        await pump(tester, Locale(code), _Screen.billsList);
        expect(find.text(l.billsNewBill), findsOneWidget);
        expect(find.text('New bill'), findsNothing);
        // The sections are named by the running budget's end, in words.
        expect(find.textContaining('Due by'), findsNothing);
        expect(find.textContaining('Paid in'), findsNothing);
      });

      testWidgets('bill details speaks the language', (tester) async {
        final l = lookupAppLocalizations(Locale(code));
        await pump(tester, Locale(code), _Screen.billDetailsUnpaid);
        expect(find.text(l.billMarkPaid), findsWidgets);
        expect(find.text('Mark paid'), findsNothing);
      });

      testWidgets('categories speaks the language', (tester) async {
        final l = lookupAppLocalizations(Locale(code));
        await pump(tester, Locale(code), _Screen.categories);
        expect(find.text(l.categoriesAvailable), findsOneWidget);
        expect(find.text(l.categoriesNew), findsOneWidget);
        expect(find.text('Available'), findsNothing);
        expect(find.text('New category'), findsNothing);
      });
    });
  }

  testWidgets('in Arabic, a bill row starts on the right', (tester) async {
    await pump(tester, const Locale('ar'), _Screen.billsList);
    final title = tester.getRect(find.text('Electricity').first);
    expect(title.right, greaterThan(300));
  });
}
