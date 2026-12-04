import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_period_view.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/app_surface.dart';
import 'package:monivo/core/dates/date_range_format.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/budget/domain/entities/monthly_statistics_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/budget/domain/usecases/get_budget_list_summary_usecase.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/budget/presentation/pages/budget_details_screen.dart';
import 'package:monivo/features/budget/presentation/pages/budget_tab_screen.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_track.dart';
import 'package:monivo/features/budget/presentation/pages/budget_list_screen.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_list_items.dart';

import '../../../../helpers/haptics_recorder.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

/// Budgets whose statistics can be set per budget.
class _StatsBudgetRepository extends ListBudgetRepository {
  final Map<String, MonthlyStatisticsEntity> stats;

  _StatsBudgetRepository(
    super.budgets,
    super.activeId, {
    this.stats = const {},
  });

  @override
  Future<MonthlyStatisticsEntity> getBudgetStatistics(
    String budgetId, {
    DateTime? referenceDate,
  }) async => stats[budgetId] ?? MonthlyStatisticsEntity.empty;

  /// As BudgetRepositoryImpl: once the active budget is gone, a budget
  /// running today takes over.
  @override
  Future<String?> getActiveBudgetId() async {
    if (budgets.any((b) => b.id == activeId)) return activeId;
    final open = budgets.where((b) => !b.isArchived).toList();
    if (open.isEmpty) return activeId = null;
    final now = DateTime.now();
    return activeId = open
        .firstWhere((b) => b.isActiveOn(now), orElse: () => open.first)
        .id;
  }

  @override
  Future<BudgetEntity> duplicateBudget(
    String id, {
    required String newName,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final source = budgets.firstWhere((b) => b.id == id);
    final copy = source.copyWith(
      id: '${id}_copy',
      name: newName,
      startDate: startDate,
      endDate: endDate,
    );
    budgets.add(copy);
    return copy;
  }

  /// Makes a delete fail, as when the database is busy.
  bool failDelete = false;

  @override
  Future<void> deleteBudget(String id) async {
    if (failDelete) throw Exception('database is locked');
    await super.deleteBudget(id);
  }
}

BudgetEntity _budget(
  String id,
  String name, {
  required DateTime start,
  required DateTime end,
  double amount = 30000,
  double? remaining,
  String currency = 'INR',
  bool archived = false,
}) => BudgetEntity(
  id: id,
  name: name,
  monthlyAmount: amount,
  remainingAmount: remaining ?? amount,
  currency: currency,
  startDate: start,
  endDate: end,
  isArchived: archived,
  createdAt: start,
  updatedAt: start,
);

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime day(int offset) =>
      DateTime(today.year, today.month, today.day + offset);

  final household = _budget(
    'household',
    'Household',
    start: day(-8),
    end: day(22),
    amount: 60000,
    remaining: 25103,
  );
  final personal = _budget(
    'personal',
    'Personal',
    start: day(-2),
    end: day(27),
    amount: 9000,
    remaining: 7380,
  );
  final muscat = _budget(
    'muscat',
    'Muscat',
    start: day(-3),
    end: day(26),
    amount: 300,
    remaining: 120.5,
    currency: 'OMR',
  );
  final nextYear = _budget('next', 'Next trip', start: day(40), end: day(60));
  final oldTrip = _budget(
    'old',
    'Old trip',
    start: day(-90),
    end: day(-60),
    archived: true,
  );

  late _StatsBudgetRepository repository;
  late FakeReconcileTabUseCase reconcileTabs;

  Future<void> register(
    List<BudgetEntity> budgets,
    String? activeId, {
    Map<String, MonthlyStatisticsEntity> stats = const {},
    List<BillEntity>? bills,
  }) async {
    await getIt.reset();
    repository = _StatsBudgetRepository(budgets, activeId, stats: stats);
    reconcileTabs = FakeReconcileTabUseCase();
    getIt
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: repository,
          reconcileTabs: reconcileTabs,
        ),
      )
      ..registerSingleton<BudgetRepository>(repository)
      ..registerSingleton<GetBudgetListSummaryUseCase>(
        GetBudgetListSummaryUseCase(repository: repository),
      );
    if (bills != null) {
      getIt.registerSingleton<GetSafeToSpendUseCase>(
        fakeSafeToSpendUseCase(
          repository,
          billRepository: SafeSpendFakeBillRepository(bills),
        ),
      );
    }
  }

  /// [screen] at [location] under a router, with the budget routes the
  /// screens push to.
  Future<void> pumpRouted(
    WidgetTester tester,
    String location, {
    Widget? home,
  }) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: GoRouter(
          initialLocation: location,
          routes: [
            GoRoute(
              path: '/app/budgets',
              builder: (_, _) => const BudgetListScreen(),
              routes: [
                GoRoute(
                  path: 'create',
                  builder: (_, state) => Scaffold(
                    body: Text('Form ${state.uri.queryParameters['next']}'),
                  ),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => BudgetDetailsScreen(
                    budgetId: state.pathParameters['id']!,
                  ),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (_, state) => Scaffold(
                        body: Text('Edit ${state.pathParameters['id']}'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            GoRoute(
              path: '/app/home',
              builder: (_, _) => const Scaffold(body: Text('Home screen')),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  tearDown(() => getIt.reset());

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(400, 1200),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Budgets list', () {
    testWidgets('every budget is a row (blueprint): the active one leads '
        'its group with an Active chip', (tester) async {
      await register([
        personal,
        household,
        muscat,
        nextYear,
        oldTrip,
      ], 'household');
      await pump(tester, const BudgetListScreen());

      expect(find.byType(AppSurface), findsNothing);
      // The archived one waits behind its link.
      expect(find.byType(BudgetRow), findsNWidgets(4));
      expect(find.byKey(const ValueKey('activeBudgetChip')), findsOneWidget);
      expect(find.text('Running today'), findsOneWidget);
      expect(find.text('Also running today'), findsNothing);
      expect(find.text('Starting later'), findsOneWidget);
      expect(find.text('Archived budgets (1)'), findsOneWidget);
      await tester.ensureVisible(find.text('Archived budgets (1)'));
      await tester.tap(find.text('Archived budgets (1)'));
      await tester.pumpAndSettle();
      expect(find.byType(BudgetRow), findsNWidgets(5));
      expect(find.text('Archived'), findsOneWidget);

      // C4: "New budget" leads, then the rows, the active budget first.
      final create = tester
          .getTopLeft(find.byKey(const Key('budgetsNewBudget')))
          .dy;
      final rows = tester.getTopLeft(find.text('Running today')).dy;
      expect(create, lessThan(rows));
      final active = tester
          .getTopLeft(find.byKey(const ValueKey('budget_household')))
          .dy;
      for (final other in ['budget_personal', 'budget_muscat']) {
        final y = tester.getTopLeft(find.byKey(ValueKey(other)));
        expect(active, lessThan(y.dy));
      }
    });

    testWidgets('budgets are never added together: no total, and no FAB', (
      tester,
    ) async {
      await register([household, personal, muscat], 'household');
      await pump(tester, const BudgetListScreen());

      expect(find.text('Total remaining'), findsNothing);
      expect(
        find.text(AppMoney.format(25103 + 7380, currency: 'INR')),
        findsNothing,
      );
      expect(find.text(AppMoney.format(120.5, currency: 'OMR')), findsWidgets);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('a running budget\'s row says its dates, the days left and '
        'what is left', (tester) async {
      await register([household, personal], 'household', bills: const []);
      await pump(tester, const BudgetListScreen());

      final row = find.byKey(const ValueKey('budget_personal'));
      expect(
        find.descendant(of: row, matching: find.textContaining('days left')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('left')),
        findsOneWidget,
      );
    });

    testWidgets('an overspent budget reads "over", in the critical tone', (
      tester,
    ) async {
      await register([
        household,
        personal.copyWith(remainingAmount: -1200),
      ], 'household');
      await pump(tester, const BudgetListScreen());

      expect(find.text('over'), findsOneWidget);
      expect(find.text(AppMoney.format(1200, currency: 'INR')), findsOneWidget);
    });

    for (final width in [320.0, 360.0]) {
      testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
        await register([
          household,
          personal,
          muscat,
          nextYear,
          oldTrip,
        ], 'household');
        await pump(
          tester,
          const BudgetListScreen(),
          size: Size(width, 1600),
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Budget details', () {
    testWidgets('the active budget offers "Add expense"', (tester) async {
      await register([household, personal], 'household');
      await pump(tester, const BudgetDetailsScreen(budgetId: 'household'));

      expect(find.byKey(const Key('budgetAddExpense')), findsOneWidget);
      expect(find.byKey(const Key('budgetMakeActive')), findsNothing);
      expect(
        find.text('Home, Expenses and Reports follow this budget'),
        findsOneWidget,
      );
    });

    testWidgets('another budget offers "Make active" instead of adding to '
        'the active one (review: it recorded into the active budget)', (
      tester,
    ) async {
      await register([household, personal], 'household');
      await pump(tester, const BudgetDetailsScreen(budgetId: 'personal'));
      final haptics = recordHaptics(tester);

      expect(find.byKey(const Key('budgetAddExpense')), findsNothing);
      expect(find.text('Not your active budget'), findsOneWidget);

      await tester.tap(find.byKey(const Key('budgetMakeActive')));
      await tester.pumpAndSettle();
      expect(repository.activeId, 'personal');
      // UX-111: making it active confirms with a haptic.
      expect(haptics, [confirmHaptic]);
      expect(find.byKey(const Key('budgetAddExpense')), findsOneWidget);
    });

    testWidgets('after a failed delete the screen still follows changes', (
      tester,
    ) async {
      await register([household, personal], 'household');
      repository.failDelete = true;
      await pump(tester, const BudgetDetailsScreen(budgetId: 'personal'));

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.textContaining("Couldn't delete the budget."), findsOne);

      // Renamed elsewhere: the details screen picks it up.
      final index = repository.budgets.indexWhere((b) => b.id == 'personal');
      repository.budgets[index] = personal.copyWith(name: 'Renamed');
      RefreshBuses.budgets.notifyChanged();
      await tester.pumpAndSettle();

      expect(find.text('Renamed'), findsWidgets);
    });

    group('delete confirmation with Pay later purchases', () {
      Future<void> openDelete(WidgetTester tester) async {
        await pump(tester, const BudgetDetailsScreen(budgetId: 'personal'));
        await tester.tap(find.byTooltip('More actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
      }

      const tabLine =
          '3 purchases on Pay later tabs will be removed from their tabs; '
          'any money paid on them moves to other purchases or stays as '
          'credit.';

      testWidgets('names the tab purchases inside the budget and tells '
          'Pay later screens after the delete', (tester) async {
        await register([household, personal], 'household');
        reconcileTabs.purchasesInBudget = 3;
        var payLaterNotices = 0;
        final subscription = RefreshBuses.payLater.changes.listen(
          (_) => payLaterNotices++,
        );
        addTearDown(subscription.cancel);
        // A real router, so the screen can pop once the budget is gone.
        tester.view.physicalSize = const Size(400, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: GoRouter(
              initialLocation: '/budget',
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const Scaffold(body: Text('Budgets')),
                  routes: [
                    GoRoute(
                      path: 'budget',
                      builder: (_, _) =>
                          const BudgetDetailsScreen(budgetId: 'personal'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();

        expect(find.textContaining(tabLine), findsOneWidget);
        expect(
          reconcileTabs.calls,
          contains('countPurchasesInBudget:personal'),
        );

        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
        expect(reconcileTabs.calls, contains('aroundBudgetDelete:personal'));
        expect(repository.budgets.any((b) => b.id == 'personal'), isFalse);
        expect(find.text('Budget deleted'), findsOneWidget);
        expect(find.text('Budgets'), findsOneWidget);
        expect(payLaterNotices, 1);
      });

      testWidgets('says "1 purchase" in the singular', (tester) async {
        await register([household, personal], 'household');
        reconcileTabs.purchasesInBudget = 1;
        await openDelete(tester);

        expect(
          find.textContaining(
            '1 purchase on a Pay later tab will be removed from its tab; '
            'any money paid on it moves to other purchases or stays as '
            'credit.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('leaves the line out when there are none', (tester) async {
        await register([household, personal], 'household');
        var payLaterNotices = 0;
        final subscription = RefreshBuses.payLater.changes.listen(
          (_) => payLaterNotices++,
        );
        addTearDown(subscription.cancel);
        await openDelete(tester);

        expect(find.text('Delete this budget?'), findsOneWidget);
        expect(find.textContaining('Pay later'), findsNothing);

        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
        expect(payLaterNotices, 0);
      });

      testWidgets('still asks, without the line, when the count fails', (
        tester,
      ) async {
        await register([household, personal], 'household');
        reconcileTabs.countError = StateError('database is locked');
        var payLaterNotices = 0;
        final subscription = RefreshBuses.payLater.changes.listen(
          (_) => payLaterNotices++,
        );
        addTearDown(subscription.cancel);
        await openDelete(tester);

        expect(find.text('Delete this budget?'), findsOneWidget);
        expect(find.textContaining('Pay later'), findsNothing);

        // The delete still runs, reconciling tabs, and Pay later screens
        // are told (the count is unknown, so tabs may have changed).
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
        expect(reconcileTabs.calls, contains('aroundBudgetDelete:personal'));
        expect(repository.budgets.any((b) => b.id == 'personal'), isFalse);
        expect(payLaterNotices, 1);
      });
    });

    testWidgets('an archived budget offers neither, only Restore', (
      tester,
    ) async {
      await register([household, oldTrip], 'household');
      await pump(tester, const BudgetDetailsScreen(budgetId: 'old'));

      expect(find.byKey(const Key('budgetAddExpense')), findsNothing);
      expect(find.byKey(const Key('budgetMakeActive')), findsNothing);
      expect(find.text('Restore'), findsOneWidget);
    });

    testWidgets('shows what is left on one surface with plain figures', (
      tester,
    ) async {
      await register(
        [household],
        'household',
        stats: {
          'household': const MonthlyStatisticsEntity(
            totalSpent: 34897,
            expenseCount: 21,
            todaySpending: 570,
          ),
        },
      );
      await pump(tester, const BudgetDetailsScreen(budgetId: 'household'));

      expect(find.byType(AppSurface), findsOneWidget);
      expect(
        find.text(AppMoney.format(25103, currency: 'INR')),
        findsOneWidget,
      );
      expect(find.text('Spent today, incl. bills'), findsOneWidget);
      expect(find.text(AppMoney.format(570, currency: 'INR')), findsOneWidget);
      expect(find.text('21'), findsOneWidget);
      expect(find.textContaining('58% used'), findsOneWidget);
    });

    for (final width in [320.0, 360.0]) {
      testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
        await register([household, personal], 'household');
        await pump(
          tester,
          const BudgetDetailsScreen(budgetId: 'personal'),
          size: Size(width, 1600),
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  final september = _budget(
    'sep',
    'September',
    start: day(-40),
    end: day(-10),
    remaining: 2000,
  );

  group('UX-021 · an ended active budget', () {
    testWidgets('the list says it ended and titles running ones "Running '
        'today"', (tester) async {
      await register([september, personal], 'sep');
      await pump(tester, const BudgetListScreen());

      expect(find.text('Active, ended'), findsOneWidget);
      expect(find.text('Active'), findsNothing);
      expect(find.text('Running today'), findsOneWidget);
      expect(find.text('Also running today'), findsNothing);
      // The notice for the active budget, and the Ended group's button.
      expect(
        find.widgetWithText(TextButton, 'Start next period'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('budgetsStartNext')), findsOneWidget);
    });

    testWidgets('details show the phase beside "Active"', (tester) async {
      await register([september, personal], 'sep');
      await pump(tester, const BudgetDetailsScreen(budgetId: 'sep'));

      expect(find.text('Active · Ended'), findsOneWidget);
      expect(
        find.widgetWithText(TextButton, 'Start next period'),
        findsOneWidget,
      );
    });

    testWidgets('a running active budget is plainly "Active"', (tester) async {
      await register([household, personal], 'household');
      await pump(tester, const BudgetDetailsScreen(budgetId: 'household'));

      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Start next period'), findsNothing);
    });
  });

  group('ended and set-aside states fit at 320dp with 200% text', () {
    testWidgets('the list with an ended active budget', (tester) async {
      await register([september, personal, household], 'sep');
      await pump(
        tester,
        const BudgetListScreen(),
        size: const Size(320, 1800),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('details of an ended active budget', (tester) async {
      await register(
        [september.copyWith(reservedAmount: 500), personal],
        'sep',
        bills: const [],
      );
      await pump(
        tester,
        const BudgetDetailsScreen(budgetId: 'sep'),
        size: const Size(320, 2400),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the archive dialog with a budget to switch to', (
      tester,
    ) async {
      await register([household, personal], 'household');
      await pump(
        tester,
        const BudgetDetailsScreen(budgetId: 'household'),
        size: const Size(320, 1600),
        textScale: 2,
      );
      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();
      expect(find.text('Archive and switch to Personal'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('UX-022 · Start next period', () {
    testWidgets('the Ended group offers it and opens the prefilled form', (
      tester,
    ) async {
      await register([household, september], 'household');
      await pumpRouted(tester, '/app/budgets');

      // C4: an outline "Start <next> from <name>" under the Ended rows.
      await tester.tap(find.byKey(const Key('budgetsStartNext')));
      await tester.pumpAndSettle();
      expect(find.text('Form sep'), findsOneWidget);
    });

    testWidgets('details of an ended budget offer it', (tester) async {
      await register([household, september], 'household');
      await pumpRouted(tester, '/app/budgets/sep');

      await tester.tap(find.widgetWithText(TextButton, 'Start next period'));
      await tester.pumpAndSettle();
      expect(find.text('Form sep'), findsOneWidget);
    });

    testWidgets('Duplicate shows the dates, needs a name and opens the copy', (
      tester,
    ) async {
      await register([household], 'household');
      await pumpRouted(tester, '/app/budgets/household');

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining(
            AppDates.range(household.startDate, household.endDate),
          ),
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '  ');
      await tester.pump();
      final button = find.widgetWithText(FilledButton, 'Duplicate');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Household copy');
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(repository.budgets.map((b) => b.id), contains('household_copy'));
      expect(find.text('Household copy'), findsOneWidget);
    });
  });

  group('UX-037 · Change amount on details', () {
    testWidgets('details offer it and it opens the edit form', (tester) async {
      await register([household], 'household');
      await pumpRouted(tester, '/app/budgets/household');

      final button = find.widgetWithText(TextButton, 'Change amount');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Edit household'), findsOneWidget);
    });
  });

  group('UX-047 · day counts that agree', () {
    // 9 + 23 is 32 for a 31-day budget: today is counted in both.
    testWidgets('the list and details say the days left include today', (
      tester,
    ) async {
      await register([household], 'household');
      await pumpRouted(tester, '/app/budgets');
      // The list's row counts the same days left (today included).
      expect(find.textContaining('23 days left'), findsOneWidget);

      await pumpRouted(tester, '/app/budgets/household');
      expect(
        find.textContaining('Day 9 of 31 · 23 days left, incl.\u00A0today'),
        findsOneWidget,
      );
    });
  });

  group('UX-029 · what is set aside', () {
    final linkedBill = BillEntity(
      id: 'rent',
      title: 'Rent',
      amount: 1500,
      currency: 'INR',
      category: BillCategory.utilities,
      dueDate: day(5),
      budgetId: 'household',
      createdAt: today,
      updatedAt: today,
    );

    testWidgets('a running budget shows the Plan view: kept aside, the '
        'savings goal and bills due in its key', (tester) async {
      await register(
        [household.copyWith(reservedAmount: 2000)],
        'household',
        bills: [linkedBill],
      );
      await pumpRouted(tester, '/app/budgets/household');

      // C4: one look for a budget, the Plan → Budget view.
      expect(find.byType(BudgetPeriodView), findsOneWidget);
      expect(find.byType(AppSurface), findsNothing);
      String keyValue(String label) => tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(Key('budgetKey_$label')),
              matching: find.byType(Text),
            ),
          )
          .last
          .data!;
      expect(keyValue('Kept aside'), contains('2,000'));
      expect(keyValue('Savings goal'), 'Not set');
      expect(keyValue('Bills due'), contains('1,500'));
      // The active budget is Home's: no notice, no daily row.
      expect(find.byKey(const Key('budgetNotActive')), findsNothing);
      expect(find.byKey(const Key('budgetKey_perDay')), findsNothing);
    });

    testWidgets('another budget says it isn\'t the active one, offers '
        '"Make active" and shows its own daily amount', (tester) async {
      await register([household, personal], 'household', bills: const []);
      await pump(tester, const BudgetDetailsScreen(budgetId: 'personal'));

      expect(find.text('Not your active budget'), findsOneWidget);
      expect(
        find.textContaining('Today, Activity and Reports follow Household.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('budgetKey_perDay')), findsOneWidget);
      expect(find.text('Free to spend a day'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('budgetMakeActive')));
      await tester.tap(find.byKey(const Key('budgetMakeActive')));
      await tester.pumpAndSettle();
      expect(repository.activeId, 'personal');
      expect(find.text('Not your active budget'), findsNothing);
    });
  });

  group('UX-035 · archiving or deleting the active budget', () {
    Future<void> archive(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();
    }

    testWidgets('always asks, and Undo restores it', (tester) async {
      await register([household, nextYear], 'household');
      await pump(tester, const BudgetDetailsScreen(budgetId: 'household'));
      final haptics = recordHaptics(tester);

      await archive(tester);
      expect(find.text('Archive your active budget?'), findsOneWidget);
      expect(find.textContaining('Archive and switch'), findsNothing);
      expect(haptics, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Archive'));
      await tester.pumpAndSettle();
      // UX-111: archiving confirms with a haptic.
      expect(haptics, [confirmHaptic]);

      expect(
        repository.budgets.firstWhere((b) => b.id == 'household').isArchived,
        isTrue,
      );
      expect(find.text('Budget archived'), findsOneWidget);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
      await tester.pumpAndSettle();
      expect(
        repository.budgets.firstWhere((b) => b.id == 'household').isArchived,
        isFalse,
      );
      expect(repository.activeId, 'household');
    });

    testWidgets('offers to switch to a running budget; Undo switches back', (
      tester,
    ) async {
      await register([household, personal], 'household');
      await pump(tester, const BudgetDetailsScreen(budgetId: 'household'));

      await archive(tester);
      await tester.tap(find.text('Archive and switch to Personal'));
      await tester.pumpAndSettle();

      expect(
        repository.budgets.firstWhere((b) => b.id == 'household').isArchived,
        isTrue,
      );
      expect(repository.activeId, 'personal');
      expect(
        find.text('Budget archived. Personal is now active.'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
      await tester.pumpAndSettle();
      expect(
        repository.budgets.firstWhere((b) => b.id == 'household').isArchived,
        isFalse,
      );
      expect(repository.activeId, 'household');
    });

    testWidgets('deleting it names the budget Home switches to', (
      tester,
    ) async {
      await register([household, personal], 'household');
      await pumpRouted(tester, '/app/budgets/household');

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Home will switch to "Personal".'),
        findsOneWidget,
      );

      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Budget deleted. Personal is now active.'),
        findsOneWidget,
      );
    });
  });
  group('UX-096 · past budgets newest first, capped', () {
    List<BudgetEntity> pastBudgets({bool archived = false}) => [
      for (var i = 1; i <= 7; i++)
        _budget(
          '${archived ? 'a' : 'e'}$i',
          '${archived ? 'Archived' : 'Ended'} $i',
          start: day(-30 * i - 29),
          end: day(-30 * i),
          archived: archived,
        ),
    ];

    for (final archived in [false, true]) {
      final group = archived ? 'Archived' : 'Ended';
      testWidgets('$group: the latest first, five until "Show all"', (
        tester,
      ) async {
        // Oldest first in storage, as the old screen showed them.
        await register([
          household,
          ...pastBudgets(archived: archived).reversed,
        ], 'household');
        await pump(tester, const BudgetListScreen());
        if (archived) {
          final link = find.text('Archived budgets (7)');
          await tester.ensureVisible(link);
          await tester.tap(link);
          await tester.pumpAndSettle();
        }

        final prefix = archived ? 'a' : 'e';
        double top(int i) =>
            tester.getTopLeft(find.byKey(ValueKey('budget_$prefix$i'))).dy;
        for (var i = 1; i <= 5; i++) {
          expect(find.byKey(ValueKey('budget_$prefix$i')), findsOneWidget);
        }
        for (var i = 1; i < 5; i++) {
          expect(top(i), lessThan(top(i + 1)), reason: '$group $i first');
        }
        expect(find.byKey(ValueKey('budget_${prefix}6')), findsNothing);
        expect(find.byKey(ValueKey('budget_${prefix}7')), findsNothing);

        final showAll = find.text('Show all 7');
        await tester.ensureVisible(showAll);
        await tester.pumpAndSettle();
        await tester.tap(showAll);
        await tester.pumpAndSettle();
        expect(find.byKey(ValueKey('budget_${prefix}7')), findsOneWidget);
        expect(showAll, findsNothing);
      });
    }

    testWidgets('five or fewer show without "Show all"', (tester) async {
      await register([household, ...pastBudgets().take(5)], 'household');
      await pump(tester, const BudgetListScreen());

      expect(find.textContaining('Show all'), findsNothing);
      // The five past budgets and the active one, each a row.
      expect(find.byType(BudgetRow), findsNWidgets(6));
    });
  });

  group('UX-098 · list accessibility', () {
    testWidgets('an overspent row says "over" with the amount', (tester) async {
      final handle = tester.ensureSemantics();
      await register([
        household.copyWith(remainingAmount: -15000),
      ], 'household');
      await pump(tester, const BudgetListScreen());

      expect(
        tester.getSemantics(find.byKey(const ValueKey('budget_household'))),
        matchesSemantics(
          label: CurrencyFormatter.forSpeech(
            'Household, Active, '
            '${BudgetPeriodCopy.range(household, now: DateTime.now())}, '
            '${BudgetPeriodCopy.when(household, DateTime.now()).toLowerCase()}, '
            '${AppMoney.format(15000, currency: 'INR')} over',
          ),
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('an archived row is muted by colour, not faded', (
      tester,
    ) async {
      await register([household, oldTrip], 'household');
      await pump(tester, const BudgetListScreen());
      await tester.tap(find.text('Archived budgets (1)'));
      await tester.pumpAndSettle();

      final row = find.byKey(const ValueKey('budget_old'));
      expect(
        find.ancestor(of: row, matching: find.byType(Opacity)),
        findsNothing,
      );
      final title = tester.widget<Text>(
        find.descendant(of: row, matching: find.text('Old trip')),
      );
      final theme = AppTheme.lightTheme;
      expect(title.style?.color, theme.colorScheme.onSurfaceVariant);
    });
  });

  group('Budget tab (blueprint)', () {
    const spent = MonthlyStatisticsEntity(
      totalSpent: 34897,
      expenseCount: 13,
      todaySpending: 570,
    );

    Future<void> tab(WidgetTester tester, {List<BudgetEntity>? budgets}) async {
      await register(
        budgets ?? [household, personal],
        'household',
        bills: const [],
        stats: {'household': spent},
      );
      await pump(tester, const BudgetTabScreen(), size: const Size(400, 2400));
    }

    Finder title(String name) => find.descendant(
      of: find.byKey(const Key('budgetTabTitle')),
      matching: find.text(name),
    );

    testWidgets('the period (C4 §3.5): name and status, the total, the '
        'track and its bracket', (tester) async {
      await tab(tester);

      expect(title('Household'), findsOneWidget);
      expect(find.byKey(const Key('budgetTabStatus')), findsOneWidget);
      expect(find.text('₹60,000 budget', findRichText: true), findsOneWidget);
      expect(find.byType(BudgetTrack), findsOneWidget);
      // Left in the budget, said by the bracket.
      expect(
        find.text('₹25,103 left in this budget', findRichText: true),
        findsOneWidget,
      );
      // No app bar title, no back, no add button: it is a tab.
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('the key in the track\'s order, then the working, the days '
        'and the actions', (tester) async {
      await tab(tester);

      double y(Finder f) => tester.getTopLeft(f.first).dy;
      final order = [
        'Spent',
        'Bills due',
        'Kept aside',
        'Savings goal',
        'Free to spend',
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          y(find.byKey(Key('budgetKey_${order[i - 1]}'))),
          lessThan(y(find.byKey(Key('budgetKey_${order[i]}')))),
          reason: order[i],
        );
      }
      expect(find.text('₹34,897'), findsWidgets);
      expect(find.text('How it’s worked out'), findsOneWidget);
      expect(find.byKey(const Key('budgetDay_0')), findsOneWidget);
      expect(
        find.text('One mark for each day of the period. Today is outlined.'),
        findsOneWidget,
      );
      expect(find.text('Edit budget'), findsOneWidget);
      expect(find.text('Start new budget period'), findsOneWidget);
      expect(
        y(find.text('How it’s worked out')),
        lessThan(y(find.text('Edit budget'))),
      );
    });

    testWidgets('other budgets, with all budgets one tap away', (tester) async {
      await tab(tester);

      expect(find.text('Other budgets'), findsOneWidget);
      expect(find.text('All budgets'), findsOneWidget);
      expect(find.text('Personal'), findsOneWidget);
    });

    testWidgets('the Savings goal key row opens "Change your daily '
        'target", which previews, then applies', (tester) async {
      await tab(tester);
      final savings = find.byKey(const Key('budgetKey_Savings goal'));
      await tester.ensureVisible(savings);
      await tester.tap(savings);
      await tester.pumpAndSettle();

      expect(find.text('Change your daily target'), findsOneWidget);
      expect(find.text('Target from tomorrow'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Savings goal'),
        '1000',
      );
      await tester.pump();
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(find.text('Target from tomorrow'), findsNothing);
      final saved = await getIt<ManageBudgetUseCase>().getById('household');
      expect(saved!.savingsTarget, 1000);
      expect(find.text('Daily target updated'), findsOneWidget);
    });

    testWidgets('the name switches the budget; the tab follows', (
      tester,
    ) async {
      await tab(tester);
      expect(find.byTooltip('Switch budget'), findsOneWidget);

      await getIt<ManageBudgetUseCase>().setActive('personal');
      RefreshBuses.budgets.notifyChanged();
      await tester.pumpAndSettle();

      expect(title('Personal'), findsOneWidget);
    });

    testWidgets('with no budget it offers to create one', (tester) async {
      await register(const [], null);
      await pump(tester, const BudgetTabScreen());

      expect(find.text('Create your first budget'), findsOneWidget);
    });

    testWidgets('"All budgets" opens the list', (tester) async {
      await register([household, personal], 'household', bills: const []);
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: GoRouter(
            initialLocation: '/app/budgets',
            routes: [
              GoRoute(
                path: '/app/budgets',
                builder: (_, _) => const BudgetTabScreen(),
                routes: [
                  GoRoute(
                    path: 'all',
                    builder: (_, _) => const BudgetListScreen(),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('All budgets'));
      await tester.pumpAndSettle();
      expect(find.text('All budgets'), findsOneWidget);
    });
  });
}
