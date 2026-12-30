import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/info_icon.dart';
import '../../../bills/presentation/bloc/bill_bloc.dart';
import '../../../bills/presentation/pages/bills_list_screen.dart';
import '../../../budget/presentation/pages/budget_tab_screen.dart';
import '../../../loans/domain/entities/loan.dart';
import '../../../loans/presentation/bloc/loans_cubit.dart';
import '../../../loans/presentation/bloc/loans_state.dart';
import '../../../loans/presentation/loan_routes.dart';
import '../../../loans/presentation/pages/loans_overview_screen.dart';
import '../../../pay_later/presentation/bloc/pay_later_overview_bloc.dart';
import '../../../pay_later/presentation/pages/pay_later_overview_screen.dart';
import '../../../../l10n/l10n.dart';
import '../plan_tab.dart';

/// Builds the body of one Plan tab.
typedef PlanBodyBuilder = Widget Function(BuildContext context, PlanTab tab);

/// Plan, the dock's third tab (decision D3; spec §3.5 item 1): the app
/// bar "Plan", then the tabs Budget | Bills | Pay later | Loans. Settings is
/// a dock tab of its own.
///
/// The tabs are real tabs, 48 dp tall; the selected one is `fg` 700 over a
/// 4 dp `brand` bar inset 20 % ([PlanTabIndicator]), the others `muted`
/// 600. Their bodies are the existing screens without their own app bars:
/// the active budget's period ([BudgetTabScreen]), the bills list, the Pay
/// later overview and the loans.
///
/// [initialTab] comes from the link (`/app/plan?tab=…`). A new link moves to
/// its tab, and choosing a tab updates the link, so a second link to the
/// same tab still opens it after the user has moved away.
class PlanScreen extends StatefulWidget {
  final PlanTab initialTab;

  /// The side of the Loans tab the link asks for (`&side=borrowed`).
  final LoanDirection? loansSide;

  /// The tab bodies; null for the app's own screens ([defaultBody]).
  final PlanBodyBuilder? bodyBuilder;

  const PlanScreen({
    super.key,
    this.initialTab = PlanTab.budget,
    this.loansSide,
    this.bodyBuilder,
  });

  /// How long the tab bar and the pages take to follow a tapped tab:
  /// frequent motion, so 200 ms or less.
  static const Duration tabSwitch = Duration(milliseconds: 200);

  /// How long the Bills explainer in the app bar takes to fade in or out
  /// as its tab is chosen or left.
  static const Duration infoFade = AppMotion.micro;

  /// Room each side of a tab's label while the tabs share the bar: tight
  /// enough that the labels fit 360 dp at 100 % text.
  static const double labelPadding = 8;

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
    // Its cubit is Plan's own: the app bar's search reads it too.
    PlanTab.loans => const LoansOverviewScreen(),
  };

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> with TickerProviderStateMixin {
  TabController? _tabs;
  LoansCubit? _loans;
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
    if (_loans case final loans?) _showSide(loans);
  }

  LoansCubit _createLoans() {
    final loans = _loans = getIt<LoansCubit>();
    _showSide(loans);
    return loans;
  }

  /// Shows the side the link asks for, then drops it from the link, so the
  /// same link works again after another side was chosen.
  void _showSide(LoansCubit loans) {
    final side = widget.loansSide;
    if (side == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      loans.showAdded(side);
      GoRouter.maybeOf(context)?.go(PlanTab.loans.location);
    });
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

    final hasLoans = getIt.isRegistered<LoansCubit>();

    final page = Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 60,
        titleSpacing: 20,
        centerTitle: false,
        title: Semantics(
          header: true,
          child: Text(
            context.l10n.commonPlan,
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
          // embedded list doesn't have: it shows here while Bills is open,
          // fading in and out with the tab (120 ms).
          ListenableBuilder(
            listenable: _tabs!,
            builder: (context, _) => AnimatedSwitcher(
              duration: AppMotion.respectReducedMotion(
                context,
                PlanScreen.infoFade,
              ),
              switchInCurve: AppMotion.lineOut,
              switchOutCurve: AppMotion.lineIn,
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              // The leaving icon is out of reach and unread as it fades.
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.center,
                children: [
                  for (final child in previous)
                    IgnorePointer(child: ExcludeSemantics(child: child)),
                  ?current,
                ],
              ),
              child: switch (PlanTab.values[_tabs!.index]) {
                PlanTab.bills => InfoIcon(
                  key: const Key('planBillsInfo'),
                  content: BillsListScreen.info,
                ),
                PlanTab.loans when hasLoans => const _LoansSearchButton(),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
          const SizedBox(width: 8),
        ],
        // Equal tabs while every label fits; at large text sizes the tabs
        // sit in rows of two, so none scrolls off and no label is
        // cut (the spec, Plan tabs at 200 %).
        bottom: fits
            ? TabBar(
                controller: _tabs,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                labelPadding: const EdgeInsets.symmetric(
                  horizontal: PlanScreen.labelPadding,
                ),
                indicator: PlanTabIndicator(color: line.brand),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: line.hair,
                dividerHeight: 1,
                labelColor: scheme.onSurface,
                unselectedLabelColor: scheme.onSurfaceVariant,
                labelStyle: label.copyWith(fontWeight: FontWeight.w700),
                unselectedLabelStyle: label.copyWith(
                  fontWeight: FontWeight.w600,
                ),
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
              )
            : PlanTabGrid(
                controller: _tabs!,
                labelStyle: label,
                rowHeight: PlanTabGrid.rowHeightFor(
                  context,
                  label.copyWith(fontWeight: FontWeight.w700),
                  MediaQuery.sizeOf(context).width,
                ),
              ),
      ),
      // Each tab stays alive once built, so its bloc, scroll position and
      // entrance are kept: coming back to a tab shows it as it was, with no
      // second load and no replayed entrance. The blocs refresh themselves
      // from the change buses while the tab is out of view.
      body: TabBarView(
        controller: _tabs,
        children: [
          for (final tab in PlanTab.values)
            PlanTabKeepAlive(key: ValueKey(tab), child: body(context, tab)),
        ],
      ),
    );
    return hasLoans
        ? BlocProvider(create: (_) => _createLoans(), child: page)
        : page;
  }
}

/// Finds a loan by name; there once there is one to find.
class _LoansSearchButton extends StatelessWidget {
  const _LoansSearchButton();

  @override
  Widget build(BuildContext context) =>
      BlocSelector<LoansCubit, LoansState, bool>(
        selector: (state) => state.loans.isNotEmpty,
        builder: (context, any) => any
            ? IconButton(
                key: const Key('loansSearch'),
                icon: const Icon(Icons.search_rounded),
                tooltip: context.l10n.loansSearch,
                onPressed: () => LoanRoutes.search(context),
              )
            : const SizedBox.shrink(),
      );
}

/// Keeps a Plan tab's body alive while [TabBarView] pages it out of view.
class PlanTabKeepAlive extends StatefulWidget {
  final Widget child;

  const PlanTabKeepAlive({super.key, required this.child});

  @override
  State<PlanTabKeepAlive> createState() => _PlanTabKeepAliveState();
}

class _PlanTabKeepAliveState extends State<PlanTabKeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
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

/// The Plan tabs at large text sizes: rows of two, each tab at least
/// 48 dp tall, its label whole (wrapping inside its half if it must). The
/// selected tab is `fg` 700 over the same 4 dp `brand` bar; the others
/// `muted` 600. Follows and drives [controller] like a [TabBar].
class PlanTabGrid extends StatelessWidget implements PreferredSizeWidget {
  final TabController controller;
  final TextStyle labelStyle;

  /// Each row's height ([rowHeightFor]).
  final double rowHeight;

  const PlanTabGrid({
    super.key,
    required this.controller,
    required this.labelStyle,
    this.rowHeight = 48,
  });

  /// Above and below a label.
  static const double _top = 6;
  static const double _bottom = 10;

  /// How tall a row must be for the tallest label at the current text size
  /// in half of [width] (wrapped if it must), and never under 48 dp.
  static double rowHeightFor(
    BuildContext context,
    TextStyle style,
    double width,
  ) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final cell = (width - 24) / 2 - PlanScreen.labelPadding * 2;
    var tallest = 0.0;
    for (final tab in PlanTab.values) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label, style: base),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        textAlign: TextAlign.center,
      )..layout(maxWidth: cell < 1 ? 1 : cell);
      tallest = tallest < painter.height ? painter.height : tallest;
      painter.dispose();
    }
    final h = tallest + _top + _bottom;
    return h < 48 ? 48 : h.ceilToDouble();
  }

  @override
  Size get preferredSize => Size.fromHeight(2 * rowHeight + 1);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = context.line;
    final localizations = MaterialLocalizations.of(context);
    final count = PlanTab.values.length;
    Widget cell(PlanTab tab) {
      final i = tab.index;
      return Expanded(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final on = controller.index == i;
            return Semantics(
              selected: on,
              button: true,
              hint: localizations.tabLabel(tabIndex: i + 1, tabCount: count),
              child: InkWell(
                key: tab.key,
                onTap: () => controller.animateTo(i),
                splashFactory: NoSplash.splashFactory,
                highlightColor: line.raised,
                child: SizedBox(
                  height: rowHeight,
                  child: DecoratedBox(
                    decoration: on
                        ? PlanTabIndicator(color: line.brand)
                        : const BoxDecoration(),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        PlanScreen.labelPadding,
                        _top,
                        PlanScreen.labelPadding,
                        _bottom,
                      ),
                      child: Center(
                        child: Text(
                          tab.label,
                          textAlign: TextAlign.center,
                          style: labelStyle.copyWith(
                            fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                            color: on
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    final tabs = PlanTab.values;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: line.hair)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < tabs.length; r += 2)
              Row(
                children: [
                  cell(tabs[r]),
                  if (r + 1 < tabs.length)
                    cell(tabs[r + 1])
                  else
                    const Spacer(),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
