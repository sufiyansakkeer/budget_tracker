import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../features/currency_converter/presentation/widgets/convert_sheet.dart';
import '../../features/expenses/presentation/quick_add/quick_add_sheet.dart';
import '../constants/app_motion.dart';
import '../feedback/app_haptics.dart';
import '../navigation/animated_bottom_navigation.dart';
import '../navigation/app_nav_destinations.dart';
import '../navigation/app_nav_rail.dart';
import '../navigation/nav_add_button.dart';
import '../navigation/tab_back_gesture.dart';
import '../splash/splash_host.dart';
import '../splash/splash_timeline.dart';
import '../widgets/app_window.dart';

/// The main application shell: hosts the dock ([AnimatedBottomNavigation])
/// and preserves each tab's navigation stack via [StatefulShellRoute].
///
/// From 600 dp ([WindowWidth.medium]) the dock becomes a navigation rail
/// ([AppNavRail]) along the start edge, with the + on top. The pages beside
/// it see the room they really have ([AppPaneMedia]) and the window's
/// width class ([AppWindowScope]).
///
/// Tabs (see [appNavDestinations]): Today, Spending, [+], Plan, Settings.
/// Tab i opens branch i ([AppShellBranch]).
///
/// The shell is only responsible for navigation. Re-selecting the current
/// tab pops that branch back to its root, or, at its root, scrolls its page
/// to the top. The + opens New expense
/// ([QuickAddSheet], decision D4); holding it opens "Convert a price"
/// ([ConvertSheet]), a shortcut only.
///
/// Back on the root of Spending, Plan or Settings goes to Today; Back on
/// Today leaves the app. The guard is a [PopScope] on the shell's route, so
/// Android's predictive back knows ahead of time which one Back will do.
///
/// On those roots the shell also claims Android's predictive back gesture
/// and reports it through [TabBackGesture]: the page shrinks over Today
/// and the dock's pill reaches toward Today with the thumb. Letting go
/// goes to Today from that shape; sliding back eases the preview away over
/// [backSettle]. The shell leaves the gesture to the system (a plain
/// Back, through the [PopScope]) with reduced motion, while a page is
/// pushed on the tab or a sheet covers the shell, and while the app is
/// hidden behind the lock screen.
class AppShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  /// Tap on +: New expense, unless a test counts taps.
  final ValueChanged<BuildContext> onAdd;

  /// The back gesture the shell reports to; the app's own by default.
  final TabBackGesture? backGesture;

  const AppShell({
    super.key,
    required this.navigationShell,
    this.onAdd = QuickAddSheet.show,
    this.backGesture,
  });

  /// How long a cancelled back preview takes to ease away.
  static const Duration backSettle = Duration(milliseconds: 160);

  /// How long re-selecting a tab at its root takes to scroll it to the top.
  static const Duration scrollToTop = Duration(milliseconds: 250);

  /// Today, the tab Back returns to before leaving the app.
  static const int homeBranch = 0;

  /// Scrolls every vertical scroll view on the branch's root page back to
  /// its start: over [scrollToTop] on [AppMotion.lineOut], or a jump under
  /// reduced motion.
  static void _scrollToTop(BuildContext branch) {
    final reduced = AppMotion.isReduced(branch);
    void visit(Element element) {
      if (element is StatefulElement && element.state is ScrollableState) {
        final position = (element.state as ScrollableState).position;
        if (position.axis == Axis.vertical &&
            position.hasContentDimensions &&
            position.pixels > position.minScrollExtent) {
          if (reduced) {
            position.jumpTo(position.minScrollExtent);
          } else {
            position.animateTo(
              position.minScrollExtent,
              duration: AppShell.scrollToTop,
              curve: AppMotion.lineOut,
            );
          }
        }
      }
      element.visitChildren(visit);
    }

    branch.visitChildElements(visit);
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  StatefulNavigationShell get navigationShell => widget.navigationShell;

  TabBackGesture get _gesture => widget.backGesture ?? TabBackGesture.instance;

  /// Whether this shell owns the back gesture in progress.
  bool _claimed = false;

  /// Eases a cancelled preview back to 0 from [_settleFrom].
  late final AnimationController _settle;
  double _settleFrom = 0;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(vsync: this, duration: AppShell.backSettle)
      ..addListener(_onSettle);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The switch home after a commit has been built: the dock and the page
    // container have picked up the preview's shape.
    if (_gesture.committed &&
        navigationShell.currentIndex == AppShell.homeBranch) {
      final gesture = _gesture;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => gesture.consumeCommit(),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_claimed || _gesture.previewing) _gesture.end();
    _settle.dispose();
    super.dispose();
  }

  bool get _canPreview {
    if (!mounted) return false;
    if (navigationShell.currentIndex == AppShell.homeBranch) return false;
    if (AppMotion.isReduced(context)) return false;
    // Hidden behind the lock screen, or covered by a sheet or a page.
    if (!TickerMode.of(context)) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    final navigator = navigationShell
        .route
        .branches[navigationShell.currentIndex]
        .navigatorKey
        .currentState;
    return navigator != null && !navigator.canPop();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (!_canPreview) return false;
    _settle.stop();
    _claimed = true;
    _gesture
      ..start(fromLeft: backEvent.swipeEdge == SwipeEdge.left)
      ..update(backEvent.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (_claimed) _gesture.update(backEvent.progress);
  }

  @override
  void handleCommitBackGesture() {
    if (!_claimed) return;
    _claimed = false;
    AppHaptics.confirm();
    _gesture.commit();
    navigationShell.goBranch(AppShell.homeBranch);
  }

  @override
  void handleCancelBackGesture() {
    if (!_claimed) return;
    _claimed = false;
    _settleFrom = _gesture.progress;
    _gesture.settle();
    _settle.forward(from: 0).whenCompleteOrCancel(() {
      if (_gesture.phase == TabBackPhase.settling) _gesture.end();
    });
  }

  void _onSettle() {
    if (_gesture.phase != TabBackPhase.settling) return;
    _gesture.update(
      _settleFrom * (1 - AppMotion.lineOut.transform(_settle.value)),
    );
  }

  void _onDestinationSelected(int branch) {
    final again = branch == navigationShell.currentIndex;
    final navigator =
        navigationShell.route.branches[branch].navigatorKey.currentState;
    // Re-selecting the current tab pops it back to its root; at its root,
    // it scrolls the page to the top instead.
    final atRoot = again && navigator != null && !navigator.canPop();
    navigationShell.goBranch(branch, initialLocation: again);
    if (atRoot) AppShell._scrollToTop(navigator.context);
  }

  void _onPopInvoked(bool didPop, Object? result) {
    if (didPop || navigationShell.currentIndex == AppShell.homeBranch) return;
    navigationShell.goBranch(AppShell.homeBranch);
  }

  @override
  Widget build(BuildContext context) {
    final atHome = navigationShell.currentIndex == AppShell.homeBranch;
    return PopScope<Object?>(
      canPop: atHome,
      onPopInvokedWithResult: _onPopInvoked,
      // A tab's own navigator reports "nothing to pop" at its root, which
      // would tell Android that Back leaves the app. Away from Today the
      // shell handles Back, so it says so instead, as a navigator does for
      // the routes it can pop.
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (notification.canHandlePop || atHome) return false;
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: _buildScaffold(),
      ),
    );
  }

  Widget _buildScaffold() {
    return Builder(
      builder: (context) {
        final size = MediaQuery.sizeOf(context);
        final railed = AppWindow.classify(size.width) != WindowWidth.compact;
        // The + in the dock's middle slot or on top of the rail.
        final add = Builder(
          builder: (context) => NavAddButton(
            onPressed: () => widget.onAdd(context),
            // A shortcut to the converter sheet; Spending's Convert and
            // Settings → Tools open it too.
            onLongPress: () => ConvertSheet.show(context),
            longPressHint: ConvertSheet.title,
            docked: !railed,
          ),
        );
        final railWidth = railed ? AppNavRail.widthOf(context) : 0.0;
        // The branches stay in the same place whatever the width, so
        // turning the device keeps every tab's state.
        // A semantics container of their own: a page's modal barrier
        // hides what was painted before it in its container, which beside
        // the rail would hide the rail from screen readers.
        final pages = Semantics(
          container: true,
          child: AppWindowScope(
            windowWidth: size.width,
            child: AppPaneMedia(
              width: size.width - railWidth,
              atStart: !railed,
              child: navigationShell,
            ),
          ),
        );
        return Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (railed)
                // The rail settles in with Today's map at the end of the
                // launch animation, as the dock does.
                SplashSettle(
                  index: SplashTimeline.navIndex,
                  child: AppNavRail(
                    destinations: appNavDestinations,
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _onDestinationSelected,
                    leading: add,
                  ),
                ),
              Expanded(child: pages),
            ],
          ),
          // The dock settles in with Today's map at the end of the launch
          // animation.
          bottomNavigationBar: railed
              ? null
              : SplashSettle(
                  index: SplashTimeline.navIndex,
                  child: AnimatedBottomNavigation(
                    destinations: appNavDestinations,
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _onDestinationSelected,
                    // The + takes the dock's middle slot.
                    center: add,
                    backGesture: widget.backGesture,
                  ),
                ),
        );
      },
    );
  }
}
