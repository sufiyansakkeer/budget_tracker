import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/domain/usecases/get_loan_budgets_usecase.dart';
import 'package:monivo/features/loans/domain/usecases/get_loans_usecase.dart';
import 'package:monivo/features/loans/domain/usecases/loan_repayment_usecase.dart';
import 'package:monivo/features/loans/domain/usecases/manage_loan_usecase.dart';
import 'package:monivo/features/loans/presentation/bloc/loan_form_cubit.dart';
import 'package:monivo/features/loans/presentation/bloc/loans_cubit.dart';
import 'package:monivo/features/loans/presentation/loan_routes.dart';
import 'package:monivo/features/loans/presentation/pages/loan_form_screen.dart';
import 'package:monivo/features/loans/presentation/pages/loan_screen.dart';
import 'package:monivo/features/loans/presentation/pages/loans_search_screen.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';
import 'package:monivo/l10n/l10n.dart';

import '../../helpers/pay_later_fakes.dart';
import 'loans_harness.dart';

/// The loan screens over [LoansHarness]'s database, with the app's paths.
class LoansUi {
  final LoansHarness data;
  final GoRouter router;

  LoansUi._(this.data, this.router);

  /// Opens the app at [location] once [seed] has filled the database.
  static Future<LoansUi> open(
    WidgetTester tester, {
    Future<void> Function(LoansHarness h)? seed,
    String? location,
    Size size = const Size(360, 780),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool reduced = true,
    Locale locale = const Locale('en'),
  }) async {
    final data = await LoansHarness.open();
    await seed?.call(data);
    await register(data);
    final router = _router(location ?? PlanTab.loans.location);
    addTearDown(() async {
      router.dispose();
      await getIt.reset();
      await data.close();
    });
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: brightness == Brightness.light
            ? AppTheme.lightTheme
            : AppTheme.darkTheme,
        locale: locale,
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: L10n.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduced,
          ),
          child: L10nScope(child: child!),
        ),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    return LoansUi._(data, router);
  }

  static Future<void> register(LoansHarness data) async {
    await getIt.reset();
    final budgets = ManageBudgetUseCase(
      repository: data.budgets,
      reconcileTabs: FakeReconcileTabUseCase(),
      loans: data.loans,
    );
    await data.budgets.setActiveBudgetId('aug');
    getIt
      ..registerSingleton<GetLoansUseCase>(data.getLoans)
      ..registerSingleton<ManageLoanUseCase>(data.manage)
      ..registerSingleton<LoanRepaymentUseCase>(data.repay)
      ..registerSingleton<GetLoanBudgetsUseCase>(
        GetLoanBudgetsUseCase(
          loans: data.getLoans,
          budgets: budgets,
          safeToSpend: data.safeToSpend,
          clock: () => data.now,
        ),
      )
      ..registerFactory<LoansCubit>(
        () => LoansCubit(
          getLoans: data.getLoans,
          budgets: budgets,
          clock: () => data.now,
        ),
      )
      ..registerFactory<LoanFormCubit>(
        () => LoanFormCubit(
          loans: data.getLoans,
          budgets: getIt<GetLoanBudgetsUseCase>(),
          manage: data.manage,
          appCurrency: () => 'INR',
        ),
      );
  }

  static GoRouter _router(String location) => GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: PlanTab.path,
        builder: (context, state) => PlanScreen(
          initialTab: PlanTab.fromQuery(state.uri.queryParameters['tab']),
          bodyBuilder: (context, tab) => tab == PlanTab.loans
              ? PlanScreen.defaultBody(context, tab)
              : Center(child: Text('body ${tab.id}')),
        ),
      ),
      GoRoute(
        path: '${LoanRoutes.path}/new',
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<LoanFormCubit>(),
          child: LoanFormScreen(
            side:
                LoanDirection.fromKey(state.uri.queryParameters['side']) ??
                LoanDirection.lent,
          ),
        ),
      ),
      GoRoute(
        path: '${LoanRoutes.path}/search',
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<LoansCubit>(),
          child: const LoansSearchScreen(),
        ),
      ),
      GoRoute(
        path: '${LoanRoutes.path}/:id/edit',
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<LoanFormCubit>(),
          child: LoanFormScreen(loanId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '${LoanRoutes.path}/:id',
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<LoansCubit>(),
          child: LoanScreen(loanId: state.pathParameters['id']!),
        ),
      ),
    ],
  );

  /// One of everything: overdue, part repaid, no date, settled, and
  /// borrowed money set aside.
  static Future<void> everything(LoansHarness h) async {
    await h.ok(
      h.manage.create(
        h.draft(
          id: 'ahmed',
          amount: 1500,
          person: 'Ahmed Khan',
          date: DateTime(2026, 8, 2),
          due: DateTime(2026, 8, 6),
          note: 'Bike repair',
        ),
      ),
    );
    await h.ok(
      h.manage.create(
        h.draft(
          id: 'rahul',
          amount: 4000,
          person: 'Rahul Menon',
          contact: '98470 12345',
          date: DateTime(2026, 8, 3),
          due: DateTime(2026, 8, 20),
          reminder: true,
        ),
      ),
    );
    await h.pay(
      1000,
      loan: 'rahul',
      entry: 'rahul1',
      date: DateTime(2026, 8, 8),
    );
    await h.ok(
      h.manage.create(
        h.draft(id: 'joseph', amount: 800, person: 'Joseph Mathew'),
      ),
    );
    await h.ok(
      h.manage.create(
        h.draft(
          id: 'priya',
          amount: 600,
          person: 'Priya',
          date: DateTime(2026, 8, 1),
        ),
      ),
    );
    await h.pay(600, loan: 'priya', entry: 'priya1');
    await h.ok(
      h.manage.create(
        h.draft(
          id: 'dad',
          direction: LoanDirection.borrowed,
          amount: 5000,
          person: 'Dad',
          date: DateTime(2026, 8, 4),
          due: DateTime(2026, 8, 28),
          setAside: 'aug',
        ),
      ),
    );
  }
}
