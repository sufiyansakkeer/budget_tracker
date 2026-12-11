import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/navigation/animated_bottom_navigation.dart';
import 'package:monivo/core/navigation/app_nav_destinations.dart';
import 'package:monivo/core/navigation/app_nav_rail.dart';
import 'package:monivo/core/navigation/nav_add_button.dart';
import 'package:monivo/core/navigation/nav_glide.dart';
import 'package:monivo/core/router/app_page_transitions.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/router/app_shell.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/core/widgets/app_window.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

import '../../helpers/dock_pill.dart';

/// The dock (spec §3 navigation): Today / Spending / + / Plan / Settings,
/// with Plan holding Budget | Bills | Pay later. The router here mirrors
/// app_router.dart's shell: the same branch order, the same branch
/// container and the same legacy redirects.
void main() {
  group('Dock and Plan', () {
    late GoRouter router;
    late int adds;

    final lineLight = AppTheme.lightTheme.extension<LineTokens>()!;

    Widget planFor(GoRouterState state, [PlanTab? tab]) => PlanScreen(
      initialTab: tab ?? PlanTab.fromQuery(state.uri.queryParameters['tab']),
      bodyBuilder: (_, tab) => Center(child: Text('${tab.id} body')),
    );

    Widget buildApp({bool reduceMotion = false}) {
      adds = 0;
      router = GoRouter(
        initialLocation: AppRouter.homePath,
        redirect: (_, state) =>
            AppRouter.legacyPlanRedirect(state.uri) ??
            AppRouter.legacyToolsRedirect(state.uri),
        routes: [
          StatefulShellRoute(
            builder: (context, state, navigationShell) => AppShell(
              navigationShell: navigationShell,
              onAdd: (_) => adds++,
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
                    builder: (_, _) => const _LongPage('spending'),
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
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.settingsPath,
                    builder: (_, _) => const _FakePage('settings page'),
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

    /// The dock is the phone's: under 600 dp the rail takes its place.
    Future<void> pumpApp(
      WidgetTester tester, {
      bool reduce = false,
      // Compact, and wide enough for Plan's three tabs in the test font.
      Size size = const Size(599, 900),
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      addTearDown(tester.view.reset);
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

    /// Plan's tabs: a tab bar, or the grid when the labels don't fit.
    TabController planTabs(WidgetTester tester) {
      final bar = find.byType(TabBar);
      if (bar.evaluate().isNotEmpty) {
        return tester.widget<TabBar>(bar).controller!;
      }
      return tester.widget<PlanTabGrid>(find.byType(PlanTabGrid)).controller;
    }

    testWidgets('dock_order: Today, Spending, +, Plan, Settings', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(bar(tester).destinations.map((d) => d.label).toList(), [
        'Today',
        'Spending',
        'Plan',
        'Settings',
      ]);
      expect(appNavDestinations.map((d) => d.key).toList(), const [
        Key('nav_today'),
        Key('nav_spending'),
        Key('nav_plan'),
        Key('nav_settings'),
      ]);

      double x(String key) => tester.getCenter(find.byKey(Key(key))).dx;
      final order = ['nav_today', 'nav_spending', 'nav_add', 'nav_plan'];
      for (var i = 0; i < order.length; i++) {
        final next = i + 1 < order.length ? order[i + 1] : 'nav_settings';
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
      for (final id in ['spending', 'plan', 'settings']) {
        final node = tester.getSemantics(find.byKey(Key('nav_$id')));
        expect(node.hasFlag(SemanticsFlag.isSelected), isFalse, reason: id);
      }

      // The pill: 56 × 30 `raised` behind Today's icon, with a 3 dp
      // `brand` bar at its foot.
      expect(dockPillOn(tester), 'today');
      expect(dockPillRect(tester).width, closeTo(56, 0.01));
      expect(dockPillRect(tester).height, 30);
      final pill = dockPillPainter(tester);
      expect(pill.fill, lineLight.raised);
      expect(pill.bar, lineLight.brand);
      expect(GlidePainter.barHeight, 3);
      expect(pill.border, isNull, reason: 'light keeps no border');
      expect(dockLitTab(tester), 'today');

      // The tap is heard at once; the pill glides over 200 ms, and the
      // tab lights between the two page moves, when the old page has gone.
      await tester.tap(find.byKey(const Key('nav_settings')));
      await tester.pump();
      final settings = tester.getSemantics(
        find.byKey(const Key('nav_settings')),
      );
      expect(settings.hasFlag(SemanticsFlag.isSelected), isTrue);
      await tester.pump(const Duration(milliseconds: 40));
      expect(dockPillOn(tester), isNull, reason: 'between tabs');
      expect(dockLitTab(tester), 'today');
      await tester.pump(const Duration(milliseconds: 41));
      expect(dockLitTab(tester), 'settings');
      await tester.pumpAndSettle();
      expect(dockPillOn(tester), 'settings');
      expect(dockPillRect(tester).width, closeTo(56, 0.01));
      expect(dockPillRect(tester).height, 30);
      handle.dispose();
    });

    testWidgets('pay_later_in_two_taps: Plan, then Pay later', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('nav_plan')));
      await tester.pumpAndSettle();
      expect(bar(tester).selectedIndex, 2);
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

        expect(bar(tester).selectedIndex, 2);
        expect(dockPillOn(tester), 'plan');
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

    testWidgets('settings_is_a_tab: under the dock, and Plan has no gear', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('nav_plan')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planSettings')), findsNothing);

      await tester.tap(find.byKey(const Key('nav_settings')));
      await tester.pumpAndSettle();
      expect(find.text('settings page'), findsOneWidget);
      expect(bar(tester).selectedIndex, 3);
      expect(dockPillOn(tester), 'settings');
    });

    testWidgets('old_routes_redirect: Plan → Tools opens Settings', (
      tester,
    ) async {
      await pumpApp(tester);
      router.go('/app/plan?tab=tools');
      await tester.pumpAndSettle();
      expect(find.text('settings page'), findsOneWidget);
      expect(bar(tester).selectedIndex, 3);
    });

    testWidgets('tab_state_survives_switch: Spending keeps its scroll', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('nav_spending')));
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const Key('spending_list')),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      double offset() => tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byKey(const Key('spending_list')),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(0));

      for (final id in ['plan', 'settings', 'today', 'spending']) {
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
      ('spending', 1, 'spending 0'),
      ('plan', 2, 'budget body'),
      ('settings', 3, 'settings page'),
    ]) {
      testWidgets('nav_$id opens branch $index', (tester) async {
        await pumpApp(tester);
        await tester.tap(find.byKey(Key('nav_$id')));
        await tester.pumpAndSettle();
        expect(bar(tester).selectedIndex, index);
        expect(find.text(page), findsOneWidget);
      });
    }

    testWidgets('tapping + adds; holding it is the converter shortcut', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('nav_add')));
      await tester.pump();
      expect(adds, 1);
      expect(bar(tester).selectedIndex, 0);

      // Holding opens "Convert a price" (the converter sheet), never a
      // second add; the sheet itself is tested with the converter.
      final add = tester.widget<NavAddButton>(find.byKey(const Key('nav_add')));
      expect(add.onLongPress, isNotNull);
      expect(add.longPressHint, 'Convert a price');
    });

    testWidgets('reduced motion: the mark and page swap at once', (
      tester,
    ) async {
      await pumpApp(tester, reduce: true);
      await tester.tap(find.byKey(const Key('nav_plan')));
      await tester.pump();
      expect(dockPillOn(tester), 'plan');
      expect(dockLitTab(tester), 'plan');
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('budget body'), findsOneWidget);
    });

    // ── From 600 dp: the navigation rail (X-03) ──────────────────────────

    testWidgets('from 600 dp the rail takes the dock\'s place', (tester) async {
      for (final size in const [Size(800, 1280), Size(1280, 800)]) {
        await pumpApp(tester, size: size);
        expect(find.byType(AnimatedBottomNavigation), findsNothing);
        expect(find.byType(AppNavRail), findsOneWidget, reason: '$size');
        final rail = tester.getRect(find.byType(AppNavRail));
        expect(rail.left, 0);
        expect(rail.width, AppWindow.railWidth);
        // Full height, in nav-bg, whatever the tabs need.
        expect(rail.height, size.height);
        // The + is on top, the tabs under it in dock order.
        final add = tester.getCenter(find.byKey(const Key('nav_add')));
        final tops = [
          for (final d in appNavDestinations)
            tester.getCenter(find.byKey(d.key)).dy,
        ];
        expect(add.dy, lessThan(tops.first));
        expect(tops, orderedEquals([...tops]..sort()));
        // The page beside the rail sees only the room it has.
        final page = tester.element(find.text('home'));
        expect(MediaQuery.sizeOf(page).width, size.width - 80);
      }
    });

    testWidgets('under 600 dp, a phone keeps the dock', (tester) async {
      await pumpApp(tester, size: const Size(599, 900));
      expect(find.byType(AppNavRail), findsNothing);
      expect(find.byType(AnimatedBottomNavigation), findsOneWidget);
    });

    testWidgets('the rail is "Main"; its tabs say their place; + adds', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester, size: const Size(800, 1280));
      expect(find.bySemanticsLabel('Spending\nTab 2 of 4'), findsOneWidget);
      expect(find.bySemanticsLabel('Main'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Add expense$')), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_add')));
      await tester.pumpAndSettle();
      expect(adds, 1);

      await tester.tap(find.byKey(const Key('nav_plan')));
      await tester.pumpAndSettle();
      expect(find.text('budget body'), findsOneWidget);
      expect(pillOf('plan'), findsOneWidget);
      expect(pillOf('today'), findsNothing);
      semantics.dispose();
    });

    testWidgets('turning the device keeps the tab and its scroll', (
      tester,
    ) async {
      await pumpApp(tester, size: const Size(360, 780));
      await tester.tap(find.byKey(const Key('nav_spending')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('spending_list')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      final list = find.descendant(
        of: find.byKey(const Key('spending_list')),
        matching: find.byType(Scrollable),
      );
      final before = tester.state<ScrollableState>(list).position.pixels;
      expect(before, greaterThan(0));

      tester.view.physicalSize = const Size(780, 360) * 3;
      await tester.pumpAndSettle();
      expect(find.byType(AppNavRail), findsOneWidget);
      expect(pillOf('spending'), findsOneWidget);
      expect(tester.state<ScrollableState>(list).position.pixels, before);
    });

    testWidgets('a phone turned sideways fits the rail, even at 200 % text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, size: const Size(780, 360));
      expect(tester.takeException(), isNull);
      expect(find.byType(AppNavRail), findsOneWidget);
      // The last tab is within the window: nothing to scroll to.
      final last = tester.getRect(find.byKey(const Key('nav_settings')));
      expect(last.bottom, lessThanOrEqualTo(360));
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
    key: const Key('spending_list'),
    itemCount: 100,
    itemBuilder: (_, i) => SizedBox(height: 56, child: Text('$label $i')),
  );
}
