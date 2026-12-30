import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../di/injection.dart';
import '../../features/app_update/presentation/widgets/update_dialog_service.dart';
import 'app_page_transitions.dart';
import 'app_shell.dart';
import '../../features/budget/presentation/pages/budget_details_screen.dart';
import '../../features/budget/presentation/pages/budget_form_screen.dart';
import '../../features/budget/presentation/pages/budget_list_screen.dart';
import '../../features/dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../features/dashboard/presentation/bloc/dashboard_event.dart';
import '../../features/dashboard/presentation/pages/dashboard_screen.dart';
import '../../features/dashboard/presentation/pages/evening_review_screen.dart';
import '../../features/expenses/presentation/bloc/expense_bloc.dart';
import '../../features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import '../../features/expenses/presentation/history/pages/expense_history_screen.dart';
import '../../features/expenses/presentation/history/spending_view.dart';
import '../../features/expenses/presentation/pages/expense_details_screen.dart';
import '../../features/expenses/presentation/pages/expense_form_screen.dart';
import '../../features/expenses/presentation/quick_add/quick_add_sheet.dart';
import '../../features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import '../../features/loans/domain/entities/loan.dart';
import '../../features/loans/presentation/bloc/loan_form_cubit.dart';
import '../../features/loans/presentation/bloc/loans_cubit.dart';
import '../../features/loans/presentation/loan_routes.dart';
import '../../features/loans/presentation/pages/loan_form_screen.dart';
import '../../features/loans/presentation/pages/loan_screen.dart';
import '../../features/loans/presentation/pages/loans_search_screen.dart';
import '../../features/onboarding/domain/usecases/check_first_launch_usecase.dart';
import '../../features/onboarding/presentation/pages/onboarding_screen.dart';
import '../../features/reports/presentation/bloc/reports_bloc.dart';
import '../../features/reports/presentation/pages/reports_screen.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../features/settings/presentation/pages/palette_selection_screen.dart';
import '../../features/settings/presentation/pages/settings_screen.dart';
import '../../features/bills/presentation/bloc/bill_bloc.dart';
import '../../features/bills/presentation/pages/bill_form_screen.dart';
import '../../features/bills/presentation/pages/bill_details_screen.dart';
import '../../features/categories/presentation/bloc/category_bloc.dart';
import '../../features/categories/presentation/pages/category_management_screen.dart';
import '../../features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import '../../features/pay_later/presentation/bloc/tab_detail_bloc.dart';
import '../../features/pay_later/presentation/bloc/tab_form_cubit.dart';
import '../../features/pay_later/presentation/pages/tab_detail_screen.dart';
import '../../features/pay_later/presentation/pages/tab_form_screen.dart';
import '../../features/plan/presentation/pages/plan_screen.dart';
import '../../features/plan/presentation/plan_tab.dart';
import '../../features/widgets/home_widget_service.dart';

/// Where the home-screen widget's "Add expense" leads: Home, with quick add
/// open over it ([DashboardScreen.openQuickAdd]).
const String widgetAddExpensePath = '/app/home?quickAdd=1';

class AppRouter {
  AppRouter._();

  static const String onboardingPath = '/onboarding';
  static const String appPath = '/app';
  static const String homePath = '/app/home';
  static const String expensesPath = '/app/expenses';

  /// The old Reports tab. It redirects into Spending
  /// ([legacyReportsRedirect]).
  static const String reportsPath = '/app/reports';

  /// A full report over Spending, with Back: an ended budget's review,
  /// earlier budgets and other dates. `?budget=<id>` opens that budget's
  /// period ([reportLocation]).
  static const String reportPath = '/app/expenses/report';
  static const String budgetsPath = '/app/budgets';
  static const String settingsPath = '/app/settings';
  static const String billsPath = '/app/bills';
  static const String payLaterPath = '/app/pay-later';
  static const String categoriesPath = '/app/categories';
  static const String palettePath = '/app/settings/palette';
  static const String eveningReviewPath = '/app/review';

  /// Plan: Budget | Bills | Pay later (decision D3). `?tab=` picks the tab
  /// ([PlanTab.location]).
  static const String planPath = PlanTab.path;

  /// Spending on [view]: by day, or by category.
  static String spendingLocation(SpendingView view) =>
      view == SpendingView.byDay
      ? expensesPath
      : '$expensesPath?view=${view.id}';

  /// The full report on budget [budgetId]'s period, over Spending.
  static String reportLocation(String budgetId) =>
      '$reportPath?budget=$budgetId';

  /// Where the old Reports tab leads now: `/app/reports` opens Spending by
  /// category, and `/app/reports?budget=<id>` that budget's full report
  /// over Spending ([reportLocation]), so links made before keep working.
  static String? legacyReportsRedirect(Uri uri) {
    if (uri.path != reportsPath) return null;
    final id = uri.queryParameters['budget'];
    return id == null || id.isEmpty
        ? spendingLocation(SpendingView.byCategory)
        : reportLocation(id);
  }

  /// Plan's old Tools tab: what it held is in Settings now.
  static String? legacyToolsRedirect(Uri uri) =>
      uri.path == planPath && uri.queryParameters['tab'] == 'tools'
      ? settingsPath
      : null;

  /// Where the old tab roots lead now: `/app/budgets`, `/app/bills` and
  /// `/app/pay-later` open Plan on their tab, so links and deep links made
  /// before Plan keep working. Screens under them (`/app/bills/add`,
  /// `/app/pay-later/<id>`, `/app/budgets/all`…) are not redirected.
  static String? legacyPlanRedirect(Uri uri) {
    final tab = switch (uri.path) {
      budgetsPath => PlanTab.budget,
      billsPath => PlanTab.bills,
      payLaterPath => PlanTab.payLater,
      LoanRoutes.path => PlanTab.loans,
      _ => null,
    };
    return tab?.location;
  }

  /// A budget's own Spent page: its expenses over Plan, with Back, while
  /// the dock's Spending keeps following the active budget.
  static String budgetExpensesPath(String budgetId) =>
      '$budgetsPath/$budgetId/expenses';

  /// `/app/expenses?budget=<id>` opens that budget's own Spent page
  /// ([budgetExpensesPath]) rather than changing the Spending tab, which
  /// follows the active budget.
  static String? budgetExpensesRedirect(Uri uri) {
    if (uri.path != expensesPath) return null;
    final id = uri.queryParameters['budget'];
    return id == null || id.isEmpty ? null : budgetExpensesPath(id);
  }

  /// Plan on [tab]; the old tab roots ([legacyPlanRedirect]) build this
  /// too, under the screens pushed from them.
  static Widget _plan(GoRouterState state, [PlanTab? tab]) => PlanScreen(
    initialTab: tab ?? PlanTab.fromQuery(state.uri.queryParameters['tab']),
    loansSide: LoanDirection.fromKey(state.uri.queryParameters['side']),
  );

  /// The root [Navigator]. Screens that must cover the bottom navigation
  /// (forms, details, pickers) are pushed here with `parentNavigatorKey`.
  static GlobalKey<NavigatorState> get rootNavigatorKey =>
      UpdateDialogService.rootNavigatorKey;

  /// Opens what a home-screen widget tap asked for while the app is
  /// running. Quick add opens over whatever is on screen, which keeps an
  /// open form and its input, and never as a second sheet. Any other tap
  /// goes to [route] only when nothing is open over the dock
  /// ([openTodayUnlessSomethingIsOpen]).
  static void openFromWidget(String route, {GoRouter? router}) {
    if (route != widgetAddExpensePath) {
      return openTodayUnlessSomethingIsOpen(route: route, router: router);
    }
    final context = rootNavigatorKey.currentState?.overlay?.context;
    if (context != null) QuickAddSheet.show(context);
  }

  /// Whether anything is open over the dock: a screen (a form with its
  /// Discard question, details), a sheet, a dialog or a picker. They all
  /// sit on the root navigator.
  static bool get somethingIsOpen =>
      rootNavigatorKey.currentState?.canPop() ?? false;

  /// Goes to [route] (Today by default), unless something is open over the
  /// dock: then the app resumes exactly as it was, so a half-filled form
  /// keeps its input and its Discard question. For a tap on the widget's
  /// body or the morning notification.
  static void openTodayUnlessSomethingIsOpen({
    String route = homePath,
    GoRouter? router,
  }) {
    if (somethingIsOpen) return;
    (router ?? AppRouter.router).go(route);
  }

  static final GoRouter router = GoRouter(
    navigatorKey: UpdateDialogService.rootNavigatorKey,
    initialLocation: homePath,
    redirect: (context, state) async {
      final checkFirstLaunch = getIt<CheckFirstLaunchUseCase>();
      final isFirstLaunch = await checkFirstLaunch();

      final isOnboardingRoute = state.matchedLocation == onboardingPath;

      if (isFirstLaunch && !isOnboardingRoute) {
        return onboardingPath;
      }
      if (!isFirstLaunch && isOnboardingRoute) {
        return homePath;
      }

      // ── Widget deep link: Add Expense ─────────────────────────────────
      // Check if the app was launched from a home-screen widget.
      // consumePendingWidgetRoute() returns a non-null path only once.
      final widgetRoute = consumePendingWidgetRoute();
      if (widgetRoute != null && !isOnboardingRoute && !isFirstLaunch) {
        return widgetRoute;
      }

      return legacyPlanRedirect(state.uri) ??
          legacyToolsRedirect(state.uri) ??
          legacyReportsRedirect(state.uri) ??
          budgetExpensesRedirect(state.uri);
    },
    routes: [
      GoRoute(
        path: onboardingPath,
        name: 'onboarding',
        pageBuilder: (context, state) => AppPageTransitions.page(
          context: context,
          state: state,
          transition: AppTransition.fadeThrough,
          child: const OnboardingScreen(),
        ),
      ),

      // ── Standalone routes (full-screen, over the dock) ───────────────
      // These must come before the shell route so they match first when the
      // user pushes a secondary screen on top of the current tab.
      GoRoute(
        path: eveningReviewPath,
        name: 'eveningReview',
        pageBuilder: (context, state) => AppPageTransitions.page(
          context: context,
          state: state,
          child: const EveningReviewScreen(),
        ),
      ),

      GoRoute(
        path: categoriesPath,
        name: 'categories',
        pageBuilder: (context, state) => AppPageTransitions.page(
          context: context,
          state: state,
          child: BlocProvider(
            create: (context) => getIt<CategoryBloc>(),
            child: const CategoryManagementScreen(),
          ),
        ),
      ),

      // ── Shell route (bottom-navigation tabs) ─────────────────────────
      StatefulShellRoute(
        // The shell itself is a page so arriving from onboarding uses the
        // app's own fade-through instead of the platform default.
        pageBuilder: (context, state, navigationShell) =>
            AppPageTransitions.page(
              context: context,
              state: state,
              transition: AppTransition.fadeThrough,
              child: AppShell(navigationShell: navigationShell),
            ),
        // Branches stay mounted (like an IndexedStack) but move along a
        // shared axis when the user switches tabs (spec §5 demo 6).
        navigatorContainerBuilder: (context, navigationShell, children) =>
            FadeThroughBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        branches: [
          // Home / Dashboard
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: homePath,
                name: 'dashboard',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(
                      create: (context) =>
                          getIt<DashboardBloc>()
                            ..add(const DashboardLoadData()),
                    ),
                    BlocProvider(
                      create: (context) =>
                          getIt<PayLaterSummaryCubit>()..load(),
                    ),
                    BlocProvider(
                      create: (context) => getIt<LoansCubit>()..load(),
                    ),
                  ],
                  child: DashboardScreen(
                    openQuickAdd: state.uri.queryParameters['quickAdd'] == '1',
                  ),
                ),
              ),
            ],
          ),
          // Spending: the expenses by day or by category (Activity and
          // Reports in one). `?view=category` opens By category.
          StatefulShellBranch(
            // Preloaded so the first visit fades in with data instead of a
            // skeleton; everything is local so the cost is a few queries.
            preload: true,
            routes: [
              GoRoute(
                path: expensesPath,
                name: 'expenses',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(
                      create: (context) => getIt<ExpenseHistoryBloc>(),
                    ),
                    BlocProvider(create: (context) => getIt<ExpenseBloc>()),
                    // By category's comparison with the stretch before,
                    // and Share; it follows the active budget.
                    BlocProvider(create: (context) => getIt<ReportsBloc>()),
                  ],
                  child: ExpenseHistoryScreen(
                    view: SpendingView.fromQuery(
                      state.uri.queryParameters['view'],
                    ),
                  ),
                ),
                routes: [
                  // Before ':id', which would otherwise match "report".
                  GoRoute(
                    path: 'report',
                    name: 'report',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<ReportsBloc>(),
                        // `?budget=<id>` opens on that budget's period (an
                        // archived budget's "See October in Reports").
                        child: ReportsScreen(
                          budgetId: state.uri.queryParameters['budget'],
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'add',
                    name: 'addExpense',
                    // Full-screen over the bottom bar, like the bill and
                    // budget forms, and reachable from any tab without
                    // switching the shell to Expenses.
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<ExpenseBloc>(),
                        child: ExpenseFormScreen(
                          copyFromId: state.uri.queryParameters['copy'],
                          prefill: ExpensePrefill.fromQuery(
                            state.uri.queryParameters,
                          ),
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'edit/:id',
                    name: 'editExpense',
                    // Full-screen over the bottom bar, like the bill and
                    // budget forms, and reachable from any tab without
                    // switching the shell to Expenses.
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<ExpenseBloc>(),
                        child: ExpenseFormScreen(
                          expenseId: state.pathParameters['id'],
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'expenseDetails',
                    // Full-screen over the bottom bar, like the bill and
                    // budget forms, and reachable from any tab without
                    // switching the shell to Expenses.
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<ExpenseBloc>(),
                        child: ExpenseDetailsScreen(
                          expenseId: state.pathParameters['id']!,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Plan: Budget | Bills | Pay later (decision D3). The old tab roots
          // live here too: they redirect to Plan ([legacyPlanRedirect]), but
          // a link straight to a screen under them builds Plan beneath it,
          // so Back lands on the right tab. Those screens cover the dock.
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: planPath,
                name: 'plan',
                builder: (context, state) => _plan(state),
              ),
              GoRoute(
                path: budgetsPath,
                name: 'budgets',
                builder: (context, state) => _plan(state, PlanTab.budget),
                routes: [
                  // Before ':id', which would otherwise match "all".
                  GoRoute(
                    path: 'all',
                    name: 'allBudgets',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: const BudgetListScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'create',
                    name: 'createBudget',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      // `?next=<id>`: Start next period (StartNextPeriod.location).
                      child: BudgetFormScreen(
                        nextAfterId: state.uri.queryParameters['next'],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'budgetDetails',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BudgetDetailsScreen(
                        budgetId: state.pathParameters['id']!,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'expenses',
                        name: 'budgetExpenses',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            AppPageTransitions.page(
                              context: context,
                              state: state,
                              child: MultiBlocProvider(
                                providers: [
                                  BlocProvider(
                                    create: (context) =>
                                        getIt<ExpenseHistoryBloc>(),
                                  ),
                                  BlocProvider(
                                    create: (context) => getIt<ExpenseBloc>(),
                                  ),
                                ],
                                child: ExpenseHistoryScreen(
                                  budgetId: state.pathParameters['id'],
                                ),
                              ),
                            ),
                      ),
                      GoRoute(
                        path: 'edit',
                        name: 'editBudget',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            AppPageTransitions.page(
                              context: context,
                              state: state,
                              child: BudgetFormScreen(
                                budgetId: state.pathParameters['id'],
                              ),
                            ),
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: billsPath,
                name: 'bills',
                builder: (context, state) => _plan(state, PlanTab.bills),
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'addBill',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<BillBloc>(),
                        child: const BillFormScreen(),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'edit/:id',
                    name: 'editBill',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<BillBloc>(),
                        child: BillFormScreen(
                          billId: state.pathParameters['id'],
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'billDetails',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<BillBloc>(),
                        // `?from=reminder` (and `&pay=1` for its Mark
                        // paid): BillDetailsScreen.reminderLocation.
                        child: BillDetailsScreen(
                          billId: state.pathParameters['id']!,
                          fromReminder:
                              state.uri.queryParameters['from'] == 'reminder',
                          payOnArrival: state.uri.queryParameters['pay'] == '1',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: payLaterPath,
                name: 'payLater',
                builder: (context, state) => _plan(state, PlanTab.payLater),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'newPayLaterTab',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<TabFormCubit>(),
                        child: TabFormScreen(
                          currency: state.uri.queryParameters['currency'],
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: 'editPayLaterTab',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<TabFormCubit>(),
                        child: TabFormScreen(tabId: state.pathParameters['id']),
                      ),
                    ),
                  ),
                  // Last, so `new` and `:id/edit` match first.
                  GoRoute(
                    path: ':id',
                    name: 'payLaterTab',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<TabDetailBloc>(),
                        child: TabDetailScreen(
                          tabId: state.pathParameters['id']!,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Loans opens Plan on its tab; the pages below open over it.
              GoRoute(
                path: LoanRoutes.path,
                name: 'loans',
                builder: (context, state) => _plan(state, PlanTab.loans),
                routes: [
                  // `?side=borrowed` starts on borrowing.
                  GoRoute(
                    path: 'new',
                    name: 'addLoan',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<LoanFormCubit>(),
                        child: LoanFormScreen(
                          side:
                              LoanDirection.fromKey(
                                state.uri.queryParameters['side'],
                              ) ??
                              LoanDirection.lent,
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'search',
                    name: 'searchLoans',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<LoansCubit>(),
                        child: const LoansSearchScreen(),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: 'editLoan',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<LoanFormCubit>(),
                        child: LoanFormScreen(
                          loanId: state.pathParameters['id'],
                        ),
                      ),
                    ),
                  ),
                  // Last, so the others match first.
                  GoRoute(
                    path: ':id',
                    name: 'loan',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: BlocProvider(
                        create: (context) => getIt<LoansCubit>(),
                        child: LoanScreen(loanId: state.pathParameters['id']!),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Settings: a dock tab of its own. Theme and palette open over
          // the dock, with Back.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: settingsPath,
                name: 'settings',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(create: (context) => getIt<SettingsBloc>()),
                    // Tools → Convert a price says the currency last used.
                    BlocProvider(
                      create: (context) =>
                          getIt<CurrencyConverterBloc>()
                            ..add(const CurrencyConverterStarted()),
                    ),
                  ],
                  child: const SettingsScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'palette',
                    name: 'palette',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => AppPageTransitions.page(
                      context: context,
                      state: state,
                      child: const PaletteSelectionScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
