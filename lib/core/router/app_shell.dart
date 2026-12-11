import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/currency_converter/presentation/widgets/convert_sheet.dart';
import '../../features/expenses/presentation/quick_add/quick_add_sheet.dart';
import '../constants/app_motion.dart';
import '../navigation/animated_bottom_navigation.dart';
import '../navigation/app_nav_destinations.dart';
import '../navigation/app_nav_rail.dart';
import '../navigation/nav_add_button.dart';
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
/// Tabs (see [appNavDestinations]): Today, Activity, [+], Reports, Plan.
/// Tab i opens branch i ([AppShellBranch]).
///
/// The shell is only responsible for navigation. Re-selecting the current
/// tab pops that branch back to its root, or, at its root, scrolls its page
/// to the top. The + opens New expense
/// ([QuickAddSheet], decision D4); holding it opens "Convert a price"
/// ([ConvertSheet]), a shortcut only.
///
/// Back on the root of Activity, Reports or Plan goes to Today; Back on
/// Today leaves the app. The guard is a [PopScope] on the shell's route, so
/// Android's predictive back knows ahead of time which one Back will do.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  /// Tap on +: New expense, unless a test counts taps.
  final ValueChanged<BuildContext> onAdd;

  const AppShell({
    super.key,
    required this.navigationShell,
    this.onAdd = QuickAddSheet.show,
  });

  /// How long re-selecting a tab at its root takes to scroll it to the top.
  static const Duration scrollToTop = Duration(milliseconds: 250);

  void _onDestinationSelected(int branch) {
    final again = branch == navigationShell.currentIndex;
    final navigator =
        navigationShell.route.branches[branch].navigatorKey.currentState;
    // Re-selecting the current tab pops it back to its root; at its root,
    // it scrolls the page to the top instead.
    final atRoot = again && navigator != null && !navigator.canPop();
    navigationShell.goBranch(branch, initialLocation: again);
    if (atRoot) _scrollToTop(navigator.context);
  }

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
              duration: scrollToTop,
              curve: AppMotion.lineOut,
            );
          }
        }
      }
      element.visitChildren(visit);
    }

    branch.visitChildElements(visit);
  }

  /// Today, the tab Back returns to before leaving the app.
  static const int homeBranch = 0;

  void _onPopInvoked(bool didPop, Object? result) {
    if (didPop || navigationShell.currentIndex == homeBranch) return;
    navigationShell.goBranch(homeBranch);
  }

  @override
  Widget build(BuildContext context) {
    final atHome = navigationShell.currentIndex == homeBranch;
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
            onPressed: () => onAdd(context),
            // A shortcut to the converter sheet; Activity and Plan →
            // Tools open it too.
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
                  ),
                ),
        );
      },
    );
  }
}
