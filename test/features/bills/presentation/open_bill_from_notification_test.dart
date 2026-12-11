import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/router/open_route_from_notification.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/presentation/open_bill_from_notification.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';
import 'package:monivo/features/settings/domain/services/notification_service.dart';

import '../../../helpers/safe_to_spend_fakes.dart';

/// Taps on a bill reminder and on the morning notification.
void main() {
  late GoRouter router;
  late SafeSpendFakeBillRepository bills;

  final electricity = BillEntity(
    id: 'electricity',
    title: 'Electricity',
    amount: 1850,
    currency: 'INR',
    category: BillCategory.utilities,
    dueDate: DateTime(2099, 12, 15),
    reminderEnabled: true,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );

  setUp(() => bills = SafeSpendFakeBillRepository([electricity]));

  Widget app() {
    router = GoRouter(
      navigatorKey: AppRouter.rootNavigatorKey,
      initialLocation: AppRouter.expensesPath,
      routes: [
        GoRoute(
          path: '/app/bills/add',
          parentNavigatorKey: AppRouter.rootNavigatorKey,
          builder: (_, _) =>
              const Scaffold(body: TextField(key: Key('billName'))),
        ),
        GoRoute(
          path: '/app/bills/:id',
          parentNavigatorKey: AppRouter.rootNavigatorKey,
          builder: (_, state) => Scaffold(body: Text('Bill ${state.uri}')),
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => Scaffold(body: shell),
          branches: [
            for (final path in [
              AppRouter.homePath,
              AppRouter.expensesPath,
              PlanTab.path,
            ])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, state) => Scaffold(body: Text('${state.uri}')),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    return MaterialApp.router(routerConfig: router);
  }

  Future<void> openForm(WidgetTester tester) async {
    router.push('/app/bills/add');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('billName')), 'Internet');
  }

  Future<void> tap(WidgetTester tester, BillReminderTap reminder) async {
    await openBillFromNotification(reminder, bills: bills, router: router);
    await tester.pumpAndSettle();
  }

  testWidgets('a reminder opens its bill over what was open; Back returns '
      'to it', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openForm(tester);

    await tap(tester, const BillReminderTap(billId: 'electricity'));

    expect(router.state.uri.toString(), '/app/bills/electricity?from=reminder');
    expect(find.text('Bill /app/bills/electricity?from=reminder'), findsOne);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Internet'), findsOneWidget);
  });

  testWidgets('its Mark paid opens the bill with the pay sheet', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tap(tester, const BillReminderTap(billId: 'electricity', pay: true));

    expect(
      router.state.uri.toString(),
      '/app/bills/electricity?from=reminder&pay=1',
    );
  });

  testWidgets('a reminder shown before reminders named their bill finds it '
      'by its notification id', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tap(
      tester,
      BillReminderTap(notificationId: electricity.notificationId),
    );

    expect(router.state.uri.toString(), '/app/bills/electricity?from=reminder');
  });

  testWidgets('a bill deleted since opens Bills and says so', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    bills.store.clear();

    await tap(tester, const BillReminderTap(billId: 'electricity'));

    expect(router.state.uri.toString(), PlanTab.bills.location);
    expect(find.text(deletedBillNotice), findsOneWidget);
  });

  testWidgets('a deleted bill never drops an open form', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openForm(tester);
    bills.store.clear();

    await tap(tester, const BillReminderTap(billId: 'electricity'));

    expect(find.text('Internet'), findsOneWidget);
    expect(find.text(deletedBillNotice), findsOneWidget);
  });

  group('the morning notification', () {
    testWidgets('opens Today', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      openTodayFromNotification(router: router);
      await tester.pumpAndSettle();

      expect(router.state.uri.path, AppRouter.homePath);
    });

    testWidgets('leaves an open form as it was', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openForm(tester);

      openTodayFromNotification(router: router);
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/app/bills/add');
      expect(find.text('Internet'), findsOneWidget);
    });

    testWidgets('a cold-start tap waits for the app, then opens Today', (
      tester,
    ) async {
      final built = app();
      openTodayFromNotification(router: router);

      await tester.pumpWidget(built);
      await tester.pumpAndSettle();

      expect(router.state.uri.path, AppRouter.homePath);
    });
  });
}
