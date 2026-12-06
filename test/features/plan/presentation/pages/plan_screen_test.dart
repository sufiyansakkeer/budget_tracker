import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_overview_bloc.dart';
import 'package:monivo/features/pay_later/presentation/pages/pay_later_overview_screen.dart';
import 'package:monivo/features/pay_later/presentation/widgets/tab_branch_line.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/pay_later_fixtures.dart';

Widget _fakeBody(BuildContext _, PlanTab tab) =>
    Center(child: Text('${tab.id} body'));

/// Plan (spec §3.5 item 1): app bar "Plan" with a "Settings" gear, then
/// Budget | Bills | Pay later | Tools tabs, 48 dp, the selected one `fg` 700 over a
/// 4 dp `brand` bar inset 20 %.
void main() {
  final line = AppTheme.lightTheme.extension<LineTokens>()!;

  late GoRouter router;

  Future<void> pump(
    WidgetTester tester, {
    String location = '/app/plan',
    PlanBodyBuilder? bodyBuilder = _fakeBody,
    double textScale = 1,
  }) async {
    router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: AppRouter.planPath,
          builder: (_, state) => PlanScreen(
            initialTab: PlanTab.fromQuery(state.uri.queryParameters['tab']),
            bodyBuilder: bodyBuilder,
          ),
        ),
        GoRoute(
          path: AppRouter.settingsPath,
          builder: (_, _) => const Scaffold(body: Text('settings page')),
        ),
        GoRoute(
          path: '${AppRouter.payLaterPath}/new',
          builder: (_, _) => const Scaffold(body: Text('new tab')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Each tab's label is drawn whole: as wide as its full text.
  void expectLabelsWhole(WidgetTester tester) {
    for (final tab in PlanTab.values) {
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(tab.key),
          matching: find.text(tab.label),
        ),
      );
      expect(
        label.size.width,
        greaterThanOrEqualTo(label.getMaxIntrinsicWidth(double.infinity) - 0.5),
        reason: tab.label,
      );
      expect(label.didExceedMaxLines, isFalse, reason: tab.label);
    }
  }

  group('tab labels at large text (fix round 1)', () {
    testWidgets('while the labels fit, the four tabs share the bar', (
      tester,
    ) async {
      // Wide enough for the test font's square glyphs; with Bricolage the
      // labels fit at 360 dp, 1× (the plan_* goldens show it).
      tester.view.physicalSize = const Size(720, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester);

      final bar = tester.widget<TabBar>(find.byType(TabBar));
      expect(bar.isScrollable, false);
      expect(
        bar.labelPadding,
        const EdgeInsets.symmetric(horizontal: PlanScreen.labelPadding),
      );
      expect(find.byType(PlanTabEdgeFade), findsNothing);
      expectLabelsWhole(tester);
    });

    testWidgets('at 2× the selected tab is fully in view and only the edges '
        'with more to scroll fade (final review)', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, textScale: 2);

      final bar = tester.widget<TabBar>(find.byType(TabBar));
      expect(bar.isScrollable, isTrue);
      expect(
        bar.labelPadding,
        const EdgeInsets.symmetric(horizontal: PlanScreen.scrollLabelPadding),
      );
      PlanTabEdgeFadeState fade() =>
          tester.state<PlanTabEdgeFadeState>(find.byType(PlanTabEdgeFade));
      void expectSelectedInView(PlanTab tab) {
        final view = tester.getRect(find.byType(TabBar));
        final selected = tester.getRect(find.byKey(tab.key));
        expect(selected.left, greaterThanOrEqualTo(view.left), reason: '$tab');
        expect(selected.right, lessThanOrEqualTo(view.right), reason: '$tab');
      }

      // Budget, the first tab: nothing before it, more after.
      expectSelectedInView(PlanTab.budget);
      expect((fade().fadeStart, fade().fadeEnd), (false, true));

      // Tools, the last tab: more before it, nothing after.
      bar.controller!.animateTo(PlanTab.tools.index);
      await tester.pumpAndSettle();
      expectSelectedInView(PlanTab.tools);
      expect((fade().fadeStart, fade().fadeEnd), (true, false));
    });

    testWidgets('at 2× no label is cut short; tabs stay 48 dp', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, textScale: 2);

      expect(tester.takeException(), isNull);
      expectLabelsWhole(tester);
      for (final t in PlanTab.values) {
        expect(
          tester.getSize(find.byKey(t.key)).height,
          greaterThanOrEqualTo(48),
        );
      }
    });
  });

  TabController tabs(WidgetTester tester) =>
      tester.widget<TabBar>(find.byType(TabBar)).controller!;

  testWidgets('app bar "Plan" with a Settings gear', (tester) async {
    await pump(tester);

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Plan')),
      findsOneWidget,
    );
    final title = tester.widget<Text>(
      find.descendant(of: find.byType(AppBar), matching: find.text('Plan')),
    );
    expect(title.style?.fontSize, 22);
    expect(title.style?.fontWeight, FontWeight.w700);

    final gear = find.byKey(const Key('planSettings'));
    expect(gear, findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);
    final size = tester.getSize(gear);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(gear);
    await tester.pumpAndSettle();
    expect(find.text('settings page'), findsOneWidget);
  });

  testWidgets('four 48 dp tabs: Budget | Bills | Pay later | Tools', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    for (final tab in PlanTab.values) {
      expect(find.byKey(tab.key), findsOneWidget);
      expect(tester.getSize(find.byKey(tab.key)).height, 48);
    }
    expect(
      [for (final t in PlanTab.values) t.label],
      ['Budget', 'Bills', 'Pay later', 'Tools'],
    );
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    expect(find.text('Pay later'), findsOneWidget);
    expect(find.byKey(const Key('planTab_tools')), findsOneWidget);

    // Real tabs: the selected one says so.
    final budget = tester.getSemantics(find.byKey(PlanTab.budget.key));
    expect(budget.hasFlag(SemanticsFlag.isSelected), isTrue);
    final bills = tester.getSemantics(find.byKey(PlanTab.bills.key));
    expect(bills.hasFlag(SemanticsFlag.isSelected), isFalse);
    handle.dispose();
  });

  testWidgets('selected tab is fg 700 over a 4 dp brand bar inset 20 %', (
    tester,
  ) async {
    await pump(tester);

    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.labelColor, AppTheme.lightTheme.colorScheme.onSurface);
    expect(
      bar.unselectedLabelColor,
      AppTheme.lightTheme.colorScheme.onSurfaceVariant,
    );
    expect(bar.labelStyle?.fontWeight, FontWeight.w700);
    expect(bar.unselectedLabelStyle?.fontWeight, FontWeight.w600);
    final indicator = bar.indicator! as PlanTabIndicator;
    expect(indicator.color, line.brand);
    expect(indicator.thickness, 4);
    expect(indicator.inset, 0.2);
    expect(bar.indicatorSize, TabBarIndicatorSize.tab);

    // The bar sits on the tab's foot, 60 % of its width, centred.
    const tabRect = Rect.fromLTWH(0, 0, 100, 48);
    final r = indicator.barRect(tabRect, TextDirection.ltr);
    expect(r, const Rect.fromLTRB(20, 44, 80, 48));
  });

  testWidgets('opens on the tab in the link', (tester) async {
    await pump(tester, location: PlanTab.payLater.location);
    expect(tabs(tester).index, PlanTab.payLater.index);
    expect(find.text('payLater body'), findsOneWidget);
  });

  testWidgets('/app/plan?tab=tools opens the Tools tab', (tester) async {
    expect(PlanTab.tools.location, '/app/plan?tab=tools');
    expect(PlanTab.fromQuery('tools'), PlanTab.tools);
    await pump(tester, location: '/app/plan?tab=tools');
    expect(tabs(tester).index, PlanTab.tools.index);
    expect(find.text('tools body'), findsOneWidget);
  });

  testWidgets('a new link moves to its tab', (tester) async {
    await pump(tester);
    expect(tabs(tester).index, 0);

    router.go(PlanTab.bills.location);
    await tester.pumpAndSettle();
    expect(tabs(tester).index, PlanTab.bills.index);
    expect(find.text('bills body'), findsOneWidget);
  });

  testWidgets('choosing a tab updates the link', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(PlanTab.payLater.key));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      PlanTab.payLater.location,
    );
    expect(find.text('payLater body'), findsOneWidget);
  });

  testWidgets('the Bills explainer is in the app bar on Bills only', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    final info = find.byKey(const Key('planBillsInfo'));
    final tooltip = 'About ${BillsListScreen.info.title}';

    // Budget: no explainer.
    expect(info, findsNothing);
    expect(find.byTooltip(tooltip), findsNothing);

    // Bills: before the gear, at least 48 dp, with its own label.
    await tester.tap(find.byKey(PlanTab.bills.key));
    await tester.pumpAndSettle();
    expect(info, findsOneWidget);
    expect(find.byTooltip(tooltip), findsOneWidget);
    final size = tester.getSize(info);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(
      tester.getCenter(info).dx,
      lessThan(tester.getCenter(find.byKey(const Key('planSettings'))).dx),
    );

    // It opens the "Bills & reminders" explainer.
    await tester.tap(info);
    await tester.pumpAndSettle();
    expect(find.text('Bills & reminders'), findsOneWidget);
    expect(
      find.textContaining('Due soon: unpaid and due today'),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Pay later: gone again.
    await tester.tap(find.byKey(PlanTab.payLater.key));
    await tester.pumpAndSettle();
    expect(info, findsNothing);
    handle.dispose();
  });

  testWidgets('a link straight to Bills shows the explainer', (tester) async {
    await pump(tester, location: PlanTab.bills.location);
    expect(find.byKey(const Key('planBillsInfo')), findsOneWidget);
  });

  group('the real Pay later body', () {
    late List<PayLaterTab> payLaterTabs;

    setUp(() {
      payLaterTabs = [payLaterTab('t1')];
      final now = DateTime(2026, 11, 2, 10);
      final getTabs = FakeGetTabsUseCase(payLaterTabs);
      final ledger = FakeGetTabLedgerUseCase(
        tabs: payLaterTabs,
        clock: () => now,
      );
      ledger.purchases['t1'] = [
        payLaterExpense('a', amount: 3).copyWith(
          date: DateTime(2026, 11, 1),
          time: DateTime(2026, 11, 1, 12),
        ),
      ];
      getIt.registerFactory<PayLaterOverviewBloc>(
        () => PayLaterOverviewBloc(
          getOverview: GetPayLaterOverviewUseCase(
            getTabs: getTabs,
            getLedger: ledger,
            clock: () => now,
          ),
        ),
      );
    });

    tearDown(() => getIt.unregister<PayLaterOverviewBloc>());

    testWidgets('pay_later_in_two_taps: its totals show, with no second app '
        'bar', (tester) async {
      await pump(
        tester,
        location: PlanTab.payLater.location,
        bodyBuilder: null,
      );

      expect(find.byType(PayLaterOverviewScreen), findsOneWidget);
      // Spec §3.6: "… owed on 1 tab", then the line of tabs.
      expect(find.byType(PayLaterHeadline), findsOneWidget);
      expect(
        find.textContaining('owed on 1 tab', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(TabBranchLine), findsOneWidget);
      // One filled action per screen: no floating button in the tab.
      expect(find.byType(FloatingActionButton), findsNothing);
      // Plan's app bar is the only one.
      expect(find.byType(AppBar), findsOneWidget);
    });
  });
}
