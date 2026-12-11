import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/features/widgets/home_widget_service.dart';

/// A tap on the home-screen widget's body while the app is running.
void main() {
  late GoRouter router;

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
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => Scaffold(body: shell),
          branches: [
            for (final path in [AppRouter.homePath, AppRouter.expensesPath])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, _) => Scaffold(body: Text(path)),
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

  String bodyTap() => resolveWidgetUriToRoute(Uri.parse('monivo:///app/home'))!;

  testWidgets('with nothing open, it opens Today', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text(AppRouter.expensesPath), findsOneWidget);

    AppRouter.openFromWidget(bodyTap(), router: router);
    await tester.pumpAndSettle();

    expect(find.text(AppRouter.homePath), findsOneWidget);
    expect(router.state.uri.path, AppRouter.homePath);
  });

  testWidgets('a half-filled form comes back as it was', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    router.push('/app/bills/add');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('billName')), 'Internet');

    AppRouter.openFromWidget(bodyTap(), router: router);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('billName')), findsOneWidget);
    expect(find.text('Internet'), findsOneWidget);
    expect(router.state.uri.path, '/app/bills/add');
  });

  testWidgets('an open sheet or dialog stays open', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final context = AppRouter.rootNavigatorKey.currentContext!;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const Text('A sheet'),
    );
    await tester.pumpAndSettle();

    AppRouter.openFromWidget(bodyTap(), router: router);
    await tester.pumpAndSettle();
    expect(find.text('A sheet'), findsOneWidget);
    expect(find.text(AppRouter.expensesPath), findsOneWidget);

    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(title: Text('A dialog')),
    );
    await tester.pumpAndSettle();

    AppRouter.openFromWidget(bodyTap(), router: router);
    await tester.pumpAndSettle();
    expect(find.text('A dialog'), findsOneWidget);
  });
}
