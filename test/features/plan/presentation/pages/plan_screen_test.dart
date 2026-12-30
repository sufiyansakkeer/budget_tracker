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

/// Plan (spec §3.5 item 1): app bar "Plan", then Budget | Bills | Pay later
/// tabs, 48 dp, the selected one `fg` 700 over a 4 dp `brand` bar inset
/// 20 %. Settings is a dock tab of its own, so there is no gear.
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
    testWidgets('while the labels fit, the tabs share the bar', (tester) async {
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

    testWidgets('at 2× the tabs sit in rows of two, so none scrolls off '
        'the bar', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, textScale: 2);

      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(PlanTabGrid), findsOneWidget);
      final budget = tester.getRect(find.byKey(PlanTab.budget.key));
      final bills = tester.getRect(find.byKey(PlanTab.bills.key));
      final payLater = tester.getRect(find.byKey(PlanTab.payLater.key));
      final loans = tester.getRect(find.byKey(PlanTab.loans.key));
      expect(bills.top, budget.top);
      expect(payLater.top, greaterThanOrEqualTo(budget.bottom));
      expect(payLater.left, budget.left);
      expect(loans.top, payLater.top);
      expect(loans.left, bills.left);
      for (final r in [budget, bills, payLater, loans]) {
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(360));
      }

      // Tapping a tab moves to it and marks it selected.
      await tester.tap(find.byKey(PlanTab.payLater.key));
      await tester.pumpAndSettle();
      final grid = tester.widget<PlanTabGrid>(find.byType(PlanTabGrid));
      expect(grid.controller.index, PlanTab.payLater.index);
    });

    testWidgets('at 2× no label is cut short; tabs stay 48 dp', (tester) async {
      // The test font's square glyphs make "Budget" 180 dp wide at 2×, wider
      // than half of 360 dp; with Bricolage it fits there with room.
      tester.view.physicalSize = const Size(420, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, textScale: 2);

      expect(tester.takeException(), isNull);
      // In the grid a long label may wrap between words, never mid-word
      // and never cut.
      for (final tab in PlanTab.values) {
        final label = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(tab.key),
            matching: find.text(tab.label),
          ),
        );
        expect(
          label.size.width,
          greaterThanOrEqualTo(
            label.getMinIntrinsicWidth(double.infinity) - 0.5,
          ),
          reason: tab.label,
        );
        expect(label.didExceedMaxLines, isFalse, reason: tab.label);
        expect(
          label.size.height,
          greaterThanOrEqualTo(
            label.getMaxIntrinsicHeight(label.size.width) - 0.5,
          ),
          reason: tab.label,
        );
      }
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

  testWidgets('app bar "Plan", with no Settings gear', (tester) async {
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

    // Settings is the dock's fourth tab.
    expect(find.byKey(const Key('planSettings')), findsNothing);
    expect(find.byTooltip('Settings'), findsNothing);
  });

  testWidgets('four 48 dp tabs: Budget | Bills | Pay later | Loans', (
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
      ['Budget', 'Bills', 'Pay later', 'Loans'],
    );
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    expect(find.text('Pay later'), findsOneWidget);
    expect(find.text('Loans'), findsOneWidget);
    expect(find.byKey(const Key('planTab_tools')), findsNothing);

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

  // The app's router sends `?tab=tools` to Settings first
  // (AppRouter.legacyToolsRedirect); Plan itself reads it as Budget.
  testWidgets('Plan reads the old Tools tab as Budget', (tester) async {
    expect(PlanTab.fromQuery('tools'), PlanTab.budget);
    await pump(tester, location: '/app/plan?tab=tools');
    expect(tabs(tester).index, PlanTab.budget.index);
    expect(find.text('budget body'), findsOneWidget);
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

  testWidgets('a tab is kept alive: coming back mounts nothing new', (
    tester,
  ) async {
    final mounts = <PlanTab, int>{};
    await pump(
      tester,
      bodyBuilder: (_, tab) => _CountMounts(
        onMount: () => mounts[tab] = (mounts[tab] ?? 0) + 1,
        child: Center(child: Text('${tab.id} body')),
      ),
    );
    expect(mounts[PlanTab.budget], 1);

    for (final tab in [PlanTab.payLater, PlanTab.budget, PlanTab.payLater]) {
      await tester.tap(find.byKey(tab.key));
      await tester.pumpAndSettle();
    }
    expect(mounts[PlanTab.budget], 1);
    expect(mounts[PlanTab.payLater], 1);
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

    // Bills: at the end of the app bar, at least 48 dp, with its own label.
    await tester.tap(find.byKey(PlanTab.bills.key));
    await tester.pumpAndSettle();
    expect(info, findsOneWidget);
    expect(find.byTooltip(tooltip), findsOneWidget);
    final size = tester.getSize(info);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    // It opens the "Bills & reminders" explainer.
    await tester.tap(info);
    await tester.pumpAndSettle();
    expect(find.text('Bills & reminders'), findsOneWidget);
    expect(
      find.textContaining('Due by its end: unpaid bills due on or before'),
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

  group('the Bills explainer fades with its tab', () {
    double infoOpacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byKey(const Key('planBillsInfo')),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testWidgets('in and out over 120 ms', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(PlanTab.bills.key));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 50));
      expect(infoOpacity(tester), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 80));
      expect(infoOpacity(tester), 1);
      await tester.pumpAndSettle();
      // Arrived, it takes taps.
      expect(
        tester
            .widgetList<IgnorePointer>(
              find.ancestor(
                of: find.byKey(const Key('planBillsInfo')),
                matching: find.byType(IgnorePointer),
              ),
            )
            .any((w) => w.ignoring),
        isFalse,
      );

      await tester.tap(find.byKey(PlanTab.payLater.key));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 50));
      expect(infoOpacity(tester), inExclusiveRange(0, 1));
      // Leaving, it is out of reach and unread.
      final info = find.byKey(const Key('planBillsInfo'));
      expect(
        tester
            .widgetList<IgnorePointer>(
              find.ancestor(of: info, matching: find.byType(IgnorePointer)),
            )
            .any((w) => w.ignoring),
        isTrue,
      );
      expect(
        tester
            .widgetList<ExcludeSemantics>(
              find.ancestor(of: info, matching: find.byType(ExcludeSemantics)),
            )
            .any((w) => w.excluding),
        isTrue,
      );
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byKey(const Key('planBillsInfo')), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('at once with reduced motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester);
      await tester.tap(find.byKey(PlanTab.bills.key));
      await tester.pump();
      await tester.pump();
      expect(infoOpacity(tester), 1);

      await tester.tap(find.byKey(PlanTab.payLater.key));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('planBillsInfo')), findsNothing);
    });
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

/// Calls [onMount] once per mount of its element.
class _CountMounts extends StatefulWidget {
  final VoidCallback onMount;
  final Widget child;

  const _CountMounts({required this.onMount, required this.child});

  @override
  State<_CountMounts> createState() => _CountMountsState();
}

class _CountMountsState extends State<_CountMounts> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
