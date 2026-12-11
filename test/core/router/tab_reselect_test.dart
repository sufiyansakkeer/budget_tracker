import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/router/app_page_transitions.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/router/app_shell.dart';
import 'package:monivo/core/theme/app_theme.dart';

/// Tapping the tab already shown: a page over it closes first (back to the
/// tab's root); at the root, the page scrolls back to the top.
void main() {
  late GoRouter router;

  Widget buildApp({bool reduceMotion = false}) {
    router = GoRouter(
      initialLocation: AppRouter.expensesPath,
      routes: [
        StatefulShellRoute(
          pageBuilder: (context, state, navigationShell) =>
              AppPageTransitions.page(
                context: context,
                state: state,
                transition: AppTransition.fadeThrough,
                child: AppShell(
                  navigationShell: navigationShell,
                  onAdd: (_) {},
                ),
              ),
          navigatorContainerBuilder: (context, navigationShell, children) =>
              FadeThroughBranchContainer(
                currentIndex: navigationShell.currentIndex,
                children: children,
              ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRouter.homePath,
                  builder: (_, _) => const Center(child: Text('home page')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRouter.expensesPath,
                  builder: (_, _) => Scaffold(
                    body: ListView.builder(
                      key: const Key('activityList'),
                      itemCount: 60,
                      itemBuilder: (_, i) =>
                          SizedBox(height: 56, child: Text('row $i')),
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      builder: (_, _) =>
                          const Scaffold(body: Text('detail page')),
                    ),
                  ],
                ),
              ],
            ),
            for (final path in [AppRouter.planPath, AppRouter.settingsPath])
              StatefulShellBranch(
                routes: [GoRoute(path: path, builder: (_, _) => Text(path))],
              ),
          ],
        ),
      ],
    );
    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
    );
  }

  double offset(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(const Key('activityList')),
          matching: find.byType(Scrollable),
        ),
      )
      .position
      .pixels;

  Future<void> scrollDown(WidgetTester tester) async {
    await tester.drag(
      find.byKey(const Key('activityList')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(offset(tester), greaterThan(0));
  }

  Future<void> tapSpending(WidgetTester tester) =>
      tester.tap(find.text('Spending').last);

  testWidgets('at the root, the page scrolls to the top over 250 ms', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await scrollDown(tester);
    final start = offset(tester);

    await tapSpending(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(offset(tester), allOf(greaterThan(0), lessThan(start)));
    await tester.pump(AppShell.scrollToTop);
    expect(offset(tester), 0);
  });

  testWidgets('reduced motion: the page jumps to the top', (tester) async {
    await tester.pumpWidget(buildApp(reduceMotion: true));
    await tester.pumpAndSettle();
    await scrollDown(tester);

    await tapSpending(tester);
    await tester.pump();
    expect(offset(tester), 0);
  });

  testWidgets('a page over the tab closes first, keeping the scroll', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await scrollDown(tester);
    final start = offset(tester);
    router.go('${AppRouter.expensesPath}/detail');
    await tester.pumpAndSettle();
    expect(find.text('detail page'), findsOneWidget);

    await tapSpending(tester);
    await tester.pumpAndSettle();
    expect(find.text('detail page'), findsNothing);
    expect(offset(tester), start);

    // Now at the root: a second tap scrolls to the top.
    await tapSpending(tester);
    await tester.pumpAndSettle();
    expect(offset(tester), 0);
  });
}
