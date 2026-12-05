import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/info_icon.dart';
import '../../../bills/presentation/bloc/bill_bloc.dart';
import '../../../bills/presentation/pages/bills_list_screen.dart';
import '../../../budget/presentation/pages/budget_tab_screen.dart';
import '../../../currency_converter/presentation/bloc/currency_converter_bloc.dart';
import '../../../pay_later/presentation/bloc/pay_later_overview_bloc.dart';
import '../../../pay_later/presentation/pages/pay_later_overview_screen.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../plan_tab.dart';
import 'tools_tab_screen.dart';

/// Builds the body of one Plan tab.
typedef PlanBodyBuilder = Widget Function(BuildContext context, PlanTab tab);

/// Plan, the dock's fourth tab (decision D3; spec §3.5 item 1): the app
/// bar "Plan" with a "Settings" gear, then the tabs Budget | Bills |
/// Pay later | Tools.
///
/// The tabs are real tabs, 48 dp tall; the selected one is `fg` 700 over a
/// 4 dp `brand` bar inset 20 % ([PlanTabIndicator]), the others `muted`
/// 600. Their bodies are the existing screens without their own app bars:
/// the active budget's period ([BudgetTabScreen]), the bills list and the
/// Pay later overview, and the Tools tab ([ToolsTabScreen]).
///
/// [initialTab] comes from the link (`/app/plan?tab=…`). A new link moves to
/// its tab, and choosing a tab updates the link, so a second link to the
/// same tab still opens it after the user has moved away.
class PlanScreen extends StatefulWidget {
  final PlanTab initialTab;

  /// The tab bodies; null for the app's own screens ([defaultBody]).
  final PlanBodyBuilder? bodyBuilder;

  const PlanScreen({
    super.key,
    this.initialTab = PlanTab.budget,
    this.bodyBuilder,
  });

  /// How long the tab bar and the pages take to follow a tapped tab:
  /// frequent motion, so 200 ms or less.
  static const Duration tabSwitch = Duration(milliseconds: 200);

  /// Room each side of a tab's label while the tabs share the bar: tight
  /// enough that four labels fit 360 dp at 100 % text.
  static const double labelPadding = 8;

  /// Room each side of a label once the tabs scroll (large text), so more
  /// of the next label shows and fewer labels reach the edge.
  static const double scrollLabelPadding = 8;

  /// Whether every tab's label, at its selected weight and the current text
  /// size, fits its share of [width] with [labelPadding] each side.
  static bool labelsFit(BuildContext context, TextStyle style, double width) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final each = width / PlanTab.values.length;
    for (final tab in PlanTab.values) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label, style: base),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      if (w + labelPadding * 2 > each) return false;
    }
    return true;
  }

  /// The app's body for [tab].
  static Widget defaultBody(BuildContext context, PlanTab tab) => switch (tab) {
    PlanTab.budget => const BudgetTabScreen(embedded: true),
    PlanTab.bills => BlocProvider(
      create: (_) => getIt<BillBloc>(),
      child: const BillsListScreen(embedded: true),
    ),
    PlanTab.payLater => BlocProvider(
      create: (_) => getIt<PayLaterOverviewBloc>(),
      child: const PayLaterOverviewScreen(embedded: true),
    ),
    PlanTab.tools => MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              getIt<CurrencyConverterBloc>()
                ..add(const CurrencyConverterStarted()),
        ),
        BlocProvider(
          create: (_) => getIt<SettingsBloc>()..add(const SettingsLoadEvent()),
        ),
      ],
      child: const ToolsTabScreen(),
    ),
  };

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> with TickerProviderStateMixin {
  TabController? _tabs;
  bool? _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion makes a tapped tab jump; the controller carries the
    // duration, so a change of setting brings a new one.
    final reduced = AppMotion.isReduced(context);
    if (reduced == _reduced) return;
    _reduced = reduced;
    final old = _tabs;
    _tabs = TabController(
      length: PlanTab.values.length,
      vsync: this,
      initialIndex: old?.index ?? widget.initialTab.index,
      animationDuration: reduced ? Duration.zero : PlanScreen.tabSwitch,
    )..addListener(_onTabChanged);
    old?.removeListener(_onTabChanged);
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void didUpdateWidget(covariant PlanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tabs = _tabs!;
    if (widget.initialTab != oldWidget.initialTab &&
        tabs.index != widget.initialTab.index) {
      tabs.animateTo(widget.initialTab.index);
    }
  }

  /// Keeps the link on the tab in view, once the tab has settled.
  void _onTabChanged() {
    final tabs = _tabs!;
    if (tabs.indexIsChanging) return;
    final tab = PlanTab.values[tabs.index];
    if (tab == widget.initialTab) return;
    GoRouter.maybeOf(context)?.go(tab.location);
  }

  @override
  void dispose() {
    _tabs?.removeListener(_onTabChanged);
    _tabs?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = context.line;
    final body = widget.bodyBuilder ?? PlanScreen.defaultBody;
    final label = (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
      fontSize: 15,
      letterSpacing: 0,
    );
    final fits = PlanScreen.labelsFit(
      context,
      label.copyWith(fontWeight: FontWeight.w700),
      MediaQuery.sizeOf(context).width - 24,
    );

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 60,
        titleSpacing: 20,
        centerTitle: false,
        title: Semantics(
          header: true,
          child: Text(
            'Plan',
            style: (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.02 * 22,
              color: scheme.onSurface,
            ),
          ),
        ),
        actions: [
          // The bills list's explainer lives in its app bar, which the
          // embedded list doesn't have: it shows here while Bills is open.
          ListenableBuilder(
            listenable: _tabs!,
            builder: (context, _) => _tabs!.index == PlanTab.bills.index
                ? const InfoIcon(
                    key: Key('planBillsInfo'),
                    content: BillsListScreen.info,
                  )
                : const SizedBox.shrink(),
          ),
          IconButton(
            key: const Key('planSettings'),
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, size: 22),
            onPressed: () => context.pushUnique(AppRouter.settingsPath),
          ),
          const SizedBox(width: 8),
        ],
        bottom: _scrollingTabs(
          fits: fits,
          divider: line.hair,
          bar: TabBar(
            controller: _tabs,
            // Equal tabs while every label fits; at large text sizes
            // the tabs take their labels' width instead and scroll, with
            // tighter padding and faded edges ([PlanTabEdgeFade]), so a label
            // running off an edge reads as "more this way", never a cut word.
            // The selected tab is scrolled fully into view by the TabBar.
            isScrollable: !fits,
            tabAlignment: fits ? TabAlignment.fill : TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            labelPadding: EdgeInsets.symmetric(
              horizontal: fits
                  ? PlanScreen.labelPadding
                  : PlanScreen.scrollLabelPadding,
            ),
            indicator: PlanTabIndicator(color: line.brand),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: line.hair,
            // Scrolling, the hairline is drawn under the fade instead, so it
            // stays whole edge to edge.
            dividerHeight: fits ? 1 : 0,
            labelColor: scheme.onSurface,
            unselectedLabelColor: scheme.onSurfaceVariant,
            labelStyle: label.copyWith(fontWeight: FontWeight.w700),
            unselectedLabelStyle: label.copyWith(fontWeight: FontWeight.w600),
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.pressed)
                  ? line.raised
                  : Colors.transparent,
            ),
            tabs: [
              for (final tab in PlanTab.values)
                Tab(key: tab.key, height: 48, text: tab.label),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          for (final tab in PlanTab.values)
            KeyedSubtree(key: ValueKey(tab), child: body(context, tab)),
        ],
      ),
    );
  }

  /// [bar] as it is while the labels fit; once they scroll, inside a
  /// [PlanTabEdgeFade] over a 1 dp [divider] hairline.
  static PreferredSizeWidget _scrollingTabs({
    required bool fits,
    required Color divider,
    required TabBar bar,
  }) {
    if (fits) return bar;
    return PreferredSize(
      preferredSize: Size.fromHeight(bar.preferredSize.height + 1),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: divider)),
        ),
        child: PlanTabEdgeFade(child: bar),
      ),
    );
  }
}

/// Fades the [width] dp at each edge of a horizontally scrolling [child]
/// that has more to scroll that way, so a label running off reads as
/// "more this way". An edge with nothing beyond it stays sharp.
class PlanTabEdgeFade extends StatefulWidget {
  final Widget child;
  final double width;

  const PlanTabEdgeFade({super.key, required this.child, this.width = 24});

  @override
  State<PlanTabEdgeFade> createState() => PlanTabEdgeFadeState();
}

@visibleForTesting
class PlanTabEdgeFadeState extends State<PlanTabEdgeFade> {
  /// Whether there is more to scroll before / after the visible part.
  bool fadeStart = false;
  bool fadeEnd = false;

  bool _onMetrics(ScrollMetrics m) {
    if (m.axis != Axis.horizontal) return false;
    final start = m.extentBefore > 0.5;
    final end = m.extentAfter > 0.5;
    if (start != fadeStart || end != fadeEnd) {
      setState(() {
        fadeStart = start;
        fadeEnd = end;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => n.depth == 0 && _onMetrics(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => n.depth == 0 && _onMetrics(n.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) {
            final stop = bounds.width <= 0
                ? 0.0
                : (widget.width / bounds.width).clamp(0.0, 0.5);
            const shown = Color(0xFF000000);
            const gone = Color(0x00000000);
            return LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                fadeStart ? gone : shown,
                shown,
                shown,
                fadeEnd ? gone : shown,
              ],
              stops: [0, stop, 1 - stop, 1],
            ).createShader(bounds, textDirection: direction);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Plan's selected-tab mark (spec §3.5): a [thickness] dp bar of [color]
/// at the tab's foot, [inset] of the tab's width in from each side, with
/// rounded top corners.
class PlanTabIndicator extends Decoration {
  final Color color;
  final double thickness;

  /// Fraction of the tab's width left clear on each side.
  final double inset;

  const PlanTabIndicator({
    required this.color,
    this.thickness = 4,
    this.inset = 0.2,
  });

  /// Where the bar sits in a tab occupying [rect].
  Rect barRect(Rect rect, TextDirection textDirection) {
    final dx = rect.width * inset;
    return Rect.fromLTRB(
      rect.left + dx,
      rect.bottom - thickness,
      rect.right - dx,
      rect.bottom,
    );
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _PlanTabIndicatorPainter(this, onChanged);

  @override
  bool operator ==(Object other) =>
      other is PlanTabIndicator &&
      other.color == color &&
      other.thickness == thickness &&
      other.inset == inset;

  @override
  int get hashCode => Object.hash(color, thickness, inset);
}

class _PlanTabIndicatorPainter extends BoxPainter {
  final PlanTabIndicator decoration;

  _PlanTabIndicatorPainter(this.decoration, super.onChanged);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final bar = decoration.barRect(
      offset & size,
      configuration.textDirection ?? TextDirection.ltr,
    );
    final radius = Radius.circular(decoration.thickness);
    canvas.drawRRect(
      RRect.fromRectAndCorners(bar, topLeft: radius, topRight: radius),
      Paint()..color = decoration.color,
    );
  }
}
