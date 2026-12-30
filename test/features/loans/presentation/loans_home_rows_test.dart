import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/presentation/bloc/loans_cubit.dart';
import 'package:monivo/features/loans/presentation/widgets/loans_home_rows.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

import '../loans_harness.dart';
import '../loans_ui_harness.dart';

void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<void> pump(
    WidgetTester tester, {
    Future<void> Function(LoansHarness h)? seed,
    Set<String> listed = const {},
  }) async {
    final h = await LoansHarness.open();
    await seed?.call(h);
    await LoansUi.register(h);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider(
            create: (_) => getIt<LoansCubit>()..load(),
            child: Scaffold(body: LoansHomeRows(listed: listed)),
          ),
        ),
        GoRoute(
          path: PlanTab.path,
          builder: (_, state) => PlanScreen(
            initialTab: PlanTab.fromQuery(state.uri.queryParameters['tab']),
            loansSide: LoanDirection.fromKey(state.uri.queryParameters['side']),
            bodyBuilder: (context, tab) => tab == PlanTab.loans
                ? PlanScreen.defaultBody(context, tab)
                : const SizedBox(),
          ),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      await getIt.reset();
      await h.close();
    });
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('both ways, the next date and what is overdue', (tester) async {
    await pump(tester, seed: LoansUi.everything);
    expect(find.text('Something is overdue'), findsOneWidget);
    expect(find.text('Owed to you'), findsOneWidget);
    expect(find.textContaining('₹5,300'), findsOneWidget);
    expect(find.text('₹1,500 overdue'), findsOneWidget);
    expect(find.text('Next Thu 20 Aug'), findsOneWidget);
    expect(find.text('You owe'), findsOneWidget);
    expect(find.text('Next Fri 28 Aug'), findsOneWidget);
  });

  testWidgets('what Coming up already lists isn’t said twice', (tester) async {
    await pump(tester, seed: LoansUi.everything, listed: {'dad'});
    expect(find.text('Owed to you'), findsOneWidget);
    expect(find.text('You owe'), findsNothing);
  });

  testWidgets('nothing without a loan', (tester) async {
    await pump(tester);
    expect(key('loansHome'), findsNothing);
  });

  testWidgets('nothing once all are settled', (tester) async {
    await pump(
      tester,
      seed: (h) async {
        await h.lend(500);
        await h.pay(500);
      },
    );
    expect(key('loansHome'), findsNothing);
  });

  testWidgets('a row opens the Loans tab on its side, every time', (
    tester,
  ) async {
    await pump(tester, seed: LoansUi.everything);
    final context = tester.element(key('loansHome'));
    final router = GoRouter.of(context);
    await tester.tap(key('loansHome_borrowed'));
    await tester.pumpAndSettle();
    expect(find.text('Money borrowed'), findsOneWidget);

    // Another side chosen there, then the same link again.
    await tester.tap(key('loanSide_lent'));
    await tester.pumpAndSettle();
    expect(find.text('Money lent'), findsOneWidget);
    router.go('/app/plan?tab=loans&side=borrowed');
    await tester.pumpAndSettle();
    expect(find.text('Money borrowed'), findsOneWidget);
  });
}
