import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/navigation/animated_bottom_navigation.dart';
import 'package:monivo/core/navigation/app_nav_destinations.dart';
import 'package:monivo/core/router/app_page_transitions.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/router/app_shell.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

/// The C4 dock (spec §3 navigation, decision D3): Today / Activity / + /
/// Reports / Plan, with Plan holding Budget | Bills | Pay later and a gear
/// to Settings. The router here mirrors app_router.dart's shell: the same
/// branch order, the same branch container and the same legacy redirect.
void main() {
  group('C4 dock and Plan', () {
    late GoRouter router;
    late int adds;
    late int holds;

    final lineLight = AppTheme.lightTheme.extension<LineTokens>()!;

    Widget planFor(GoRouterState state, [PlanTab? tab]) => PlanScreen(
      initialTab: tab ?? PlanTab.fromQuery(state.uri.queryParameters['tab']),
      bodyBuilder: (_, tab) => Center(child: Text('${tab.id} body')),
    );

    Widget buildApp({bool reduceMotion = false}) {
      adds = 0;
      holds = 0;
      router = GoRouter(
        initialLocation: AppRouter.homePath,
        redirect: (_, state) => AppRouter.legacyPlanRedirect(state.uri),
        routes: [
          GoRoute(
            path: AppRouter.settingsPath,
            builder: (_, _) =>
                const Scaffold(body: Center(child: Text('settings page'))),
          ),
          StatefulShellRoute(
            builder: (context, state, navigationShell) => AppShell(
              navigationShell: navigationShell,
              onAdd: (_) => adds++,
              onAddHold: (_) => holds++,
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
                    builder: (_, _) => const _FakePage('home'),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.expensesPath,
                    builder: (_, _) => const _LongPage('activity'),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.reportsPath,
                    builder: (_, _) => const _FakePage('reports'),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.planPath,
                    builder: (_, state) => planFor(state),
                  ),
                  GoRoute(
                    path: AppRouter.payLaterPath,
                    builder: (_, state) => planFor(state, PlanTab.payLater),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      return MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
      );
    }

    Future<void> pumpApp(WidgetTester tester, {bool reduce = false}) async {
      await tester.pumpWidget(buildApp(reduceMotion: reduce));
      await tester.pumpAndSettle();
    }

    AnimatedBottomNavigation bar(WidgetTester tester) =>
        tester.widget<AnimatedBottomNavigation>(
          find.byType(AnimatedBottomNavigation),
        );

    Finder pillOf(String id) => find.descendant(
      of: find.byKey(Key('nav_$id')),
      matching: find.byKey(const Key('nav_pill')),
    );

    TabController planTabs(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).controller!;

    testWidgets('dock_order: Today, Activity, +, Reports, Plan', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(bar(tester).destinations.map((d) => d.label).toList(), [
        'Today',
        'Activity',
        'Reports',
        'Plan',
      ]);
      expect(appNavDestinations.map((d) => d.key).toList(), const [
        Key('nav_today'),
        Key('nav_activity'),
        Key('nav_reports'),
        Key('nav_plan'),
      ]);

      double x(String key) => tester.getCenter(find.byKey(Key(key))).dx;
      final order = ['nav_today', 'nav_activity', 'nav_add', 'nav_reports'];
      for (var i = 0; i < order.length; i++) {
        final next = i + 1 < order.length ? order[i + 1] : 'nav_plan';
        expect(x(order[i]), lessThan(x(next)), reason: '${order[i]} < $next');
      }
      // The + is the centre slot.
      final width = tester.getSize(find.byType(AnimatedBottomNavigation)).width;
      expect(x('nav_add'), closeTo(width / 2, 0.5));

      // Raised: a 60 dp circle that stands above the tab icons, its ring
      // crossing the dock's top edge.
      final add = tester.getRect(find.byKey(const Key('nav_add')));
      final today = tester.getRect(find.byKey(const Key('nav_today')));
      final dock = tester.getRect(find.byType(AnimatedBottomNavigation));
      expect(add.size, const Size(60, 60));
      expect(add.top, lessThan(today.top));
      expect(add.center.dy, lessThan(today.center.dy));
      expect(add.top - 5, lessThan(dock.top), reason: '5 dp nav-bg ring');

      final circle = tester.widget<Material>(
        find.descendant(
          of: find.byKey(const Key('nav_add')),
          matching: find.byType(Material),
        ),
      );
      expect(circle.shape, isA<CircleBorder>());
      expect(circle.color, lineLight.action);
    });

    testWidgets('the dock is "Main" and the + is "Add expense"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);

      expect(find.bySemanticsLabel('Main'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Add expense$')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('active_tab_marked: selected semantics, pill and 3 dp bar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);

      final today = tester.getSemantics(find.byKey(const Key('nav_today')));
      expect(today.hasFlag(SemanticsFlag.isSelected), isTrue);
      expect(today.hasFlag(SemanticsFlag.isButton), isTrue);
      for (final id in ['activity', 'reports', 'plan']) {
        final node = tester.getSemantics(find.byKey(Key('nav_$id')));
        expect(node.hasFlag(SemanticsFlag.isSelected), isFalse, reason: id);
      }

      // The pill: 56 × 30 `raised`, with a 3 dp `brand` bar at its foot.
      expect(pillOf('today'), findsOneWidget);
      expect(tester.getSize(pillOf('today')), const Size(56, 30));
      final pill = tester.widget<DecoratedBox>(pillOf('today'));
      expect((pill.decoration as BoxDecoration).color, lineLight.raised);
      final barFinder = find.descendant(
        of: pillOf('today'),
        matching: find.byKey(const Key('nav_pill_bar')),
      );
      expect(tester.getSize(barFinder).height, 3);
      expect(
        tester.getRect(barFinder).bottom,
        tester.getRect(pillOf('today')).bottom,
      );
      expect(tester.widget<ColoredBox>(barFinder).color, lineLight.brand);
      for (final id in ['activity', 'reports', 'plan']) {
        expect(pillOf(id), findsNothing, reason: id);
      }

      // The mark switches at once, between the two moves: not while the
      // old page is still leaving (80 ms), and without animating.
      await tester.tap(find.byKey(const Key('nav_reports')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(pillOf('today'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 41));
      expect(pillOf('reports'), findsOneWidget);
      expect(pillOf('today'), findsNothing);
      expect(tester.getSize(pillOf('reports')), const Size(56, 30));
      await tester.pumpAndSettle();
      final reports = tester.getSemantics(find.byKey(const Key('nav_reports')));
      expect(reports.hasFlag(SemanticsFlag.isSelected), isTrue);
      handle.dispose();
    });

    testWidgets('pay_later_in_two_taps: Plan, then Pay later', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('nav_plan')));
      await tester.pumpAndSettle();
      expect(bar(tester).selectedIndex, 3);
      expect(find.text('Plan'), findsWidgets);

      await tester.tap(find.byKey(PlanTab.payLater.key));
      await tester.pumpAndSettle();
      expect(planTabs(tester).index, PlanTab.payLater.index);
      expect(find.text('payLater body'), findsOneWidget);
    });

    for (final (from, tab) in const [
      ('/app/pay-later', PlanTab.payLater),
      ('/app/bills', PlanTab.bills),
      ('/app/budgets', PlanTab.budget),
    ]) {
      testWidgets('old_routes_redirect: $from opens Plan on ${tab.label}', (
        tester,
      ) async {
        await pumpApp(tester);

        router.go(from);
        await tester.pumpAndSettle();

        expect(bar(tester).selectedIndex, 3);
        expect(pillOf('plan'), findsOneWidget);
        expect(planTabs(tester).index, tab.index);
        expect(find.text('${tab.id} body'), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.uri.toString(),
          tab.location,
        );
      });
    }

    testWidgets('a second link to a tab already in the URL still opens it', (
      tester,
    ) async {
      await pumpApp(tester);
      router.go(PlanTab.bills.location);
      await tester.pumpAndSettle();

      // The user moves to Budget, then something links to Bills again.
      await tester.tap(find.byKey(PlanTab.budget.key));
      await tester.pumpAndSettle();
      expect(planTabs(tester).index, PlanTab.budget.index);

      router.go(PlanTab.bills.location);
      await tester.pumpAndSettle();
      expect(planTabs(tester).index, PlanTab.bills.index);
    });

    testWidgets('settings_from_plan_gear', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('nav_plan')));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Settings'), findsOneWidget);
      await tester.tap(find.byKey(const Key('planSettings')));
      await tester.pumpAndSettle();
      expect(find.text('settings page'), findsOneWidget);
      // Over the shell, not a tab of it.
      expect(find.byType(AnimatedBottomNavigation), findsNothing);

      router.pop();
      await tester.pumpAndSettle();
      expect(bar(tester).selectedIndex, 3);
    });

    testWidgets('tab_state_survives_switch: Activity keeps its scroll', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('nav_activity')));
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const Key('activity_list')),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      double offset() => tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byKey(const Key('activity_list')),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(0));

      for (final id in ['reports', 'plan', 'today', 'activity']) {
        await tester.tap(find.byKey(Key('nav_$id')));
        await tester.pumpAndSettle();
      }
      expect(offset(), before);
    });

    testWidgets('starts on Today; re-tapping it keeps it', (tester) async {
      await pumpApp(tester);
      expect(bar(tester).selectedIndex, 0);
      expect(find.text('home'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_today')));
      await tester.pumpAndSettle();
      expect(bar(tester).selectedIndex, 0);
      expect(find.text('home'), findsOneWidget);
    });

    for (final (id, index, page) in const [
      ('activity', 1, 'activity 0'),
      ('reports', 2, 'reports'),
      ('plan', 3, 'budget body'),
    ]) {
      testWidgets('nav_$id opens branch $index', (tester) async {
        await pumpApp(tester);
        await tester.tap(find.byKey(Key('nav_$id')));
        await tester.pumpAndSettle();
        expect(bar(tester).selectedIndex, index);
        expect(find.text(page), findsOneWidget);
      });
    }

    testWidgets('tapping + adds; holding + still goes straight to an expense', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('nav_add')));
      await tester.pump();
      expect((adds, holds), (1, 0));

      await tester.longPress(find.byKey(const Key('nav_add')));
      await tester.pump();
      expect((adds, holds), (1, 1));
      expect(bar(tester).selectedIndex, 0);
    });

    testWidgets('reduced motion: the mark and page swap at once', (
      tester,
    ) async {
      await pumpApp(tester, reduce: true);
      await tester.tap(find.byKey(const Key('nav_plan')));
      await tester.pump();
      expect(pillOf('plan'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('budget body'), findsOneWidget);
    });
  });
}

class _FakePage extends StatelessWidget {
  final String label;
  const _FakePage(this.label);

  @override
  Widget build(BuildContext context) => Center(child: Text(label));
}

class _LongPage extends StatelessWidget {
  final String label;
  const _LongPage(this.label);

  @override
  Widget build(BuildContext context) => ListView.builder(
    key: const Key('activity_list'),
    itemCount: 100,
    itemBuilder: (_, i) => SizedBox(height: 56, child: Text('$label $i')),
  );
}
