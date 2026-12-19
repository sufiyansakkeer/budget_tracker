import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/usecases/calculate_expense_summary_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_for_budgets_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/page_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/search_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/sort_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/activity_copy.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';
import 'package:monivo/features/expenses/presentation/history/spending_view.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/expenses/presentation/expense_test_fakes.dart';
import '../features/expenses/presentation/history/activity_fixture.dart';
import '../goldens/golden_harness.dart';

/// Spending (By day and By category) in Arabic and Hindi, at 1x and 2x
/// text, as the app builds it: the language's delegates, the locale and
/// [L10nScope] under MaterialApp. An overflow fails the test.
void main() {
  // The app's own fonts (Bricolage, then the Noto Arabic and Devanagari
  // fallbacks), so text is measured as on a phone and an overflow shows.
  setUpAll(loadAppFonts);
  setUp(() => L10n.current = L10n.english);
  tearDown(() => L10n.current = L10n.english);

  Future<void> pump(
    WidgetTester tester,
    Locale locale, {
    SpendingView view = SpendingView.byDay,
    double textScale = 1,
  }) async {
    final expenses = MemoryExpenseRepository();
    for (final e in ActivityFixture.expenses()) {
      expenses.store[e.id] = e;
    }
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 750) * 2.0;
    addTearDown(tester.view.reset);
    final history = ExpenseHistoryBloc(
      dayTargets: (_) async => ActivityFixture.dayTargets(),
      activityExtras: (_) async => ActivityFixture.extras,
      getExpensesUseCase: GetExpensesUseCase(repository: expenses),
      getExpensesForBudgetsUseCase: GetExpensesForBudgetsUseCase(
        repository: expenses,
      ),
      getCategoriesUseCase: GetCategoriesUseCase(repository: expenses),
      searchExpensesUseCase: const SearchExpensesUseCase(),
      filterExpensesUseCase: const FilterExpensesUseCase(),
      sortExpensesUseCase: const SortExpensesUseCase(),
      calculateExpenseSummaryUseCase: const CalculateExpenseSummaryUseCase(),
      pageExpensesUseCase: const PageExpensesUseCase(pageSize: 40),
      budgetRepository: StubBudgetRepository([ActivityFixture.budget]),
    );
    addTearDown(history.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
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
        home: BlocProvider<ExpenseHistoryBloc>.value(
          value: history,
          child: ExpenseHistoryScreen(view: view),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  TextDirection direction(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(ExpenseHistoryScreen)));

  for (final (code, rtl) in [('ar', true), ('hi', false)]) {
    final t = lookupAppLocalizations(Locale(code));

    group(code == 'ar' ? 'Arabic' : 'Hindi', () {
      for (final view in SpendingView.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('Spending ${view.name} at ${scale}x, with no overflow', (
            tester,
          ) async {
            await pump(tester, Locale(code), view: view, textScale: scale);
            // An overflow is reported as an exception; none may be left.
            expect(tester.takeException(), isNull);
            expect(
              direction(tester),
              rtl ? TextDirection.rtl : TextDirection.ltr,
            );
            expect(L10n.current.localeName, code);
            expect(ActivityCopy.title, t.commonSpending);
            expect(find.text('By day'), findsNothing);
            expect(find.text('By category'), findsNothing);
          });
        }
      }

      testWidgets('names its tabs and title in the language', (tester) async {
        await pump(tester, Locale(code));
        expect(find.text(t.commonSpending), findsWidgets);
        expect(find.text(t.spendingByDay), findsOneWidget);
        expect(find.text(t.spendingByCategory), findsOneWidget);
        expect(find.text('Spending'), findsNothing);
      });
    });
  }

  testWidgets('in Arabic the first tab sits on the right', (tester) async {
    await pump(tester, const Locale('ar'));
    final row = find.byKey(const Key('spendingTab_day'));
    final category = find.byKey(const Key('spendingTab_category'));
    // The first tab sits at the start: the right-hand side.
    expect(
      tester.getCenter(row).dx,
      greaterThan(tester.getCenter(category).dx),
    );
  });
}
