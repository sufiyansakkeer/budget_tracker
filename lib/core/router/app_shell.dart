import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/expenses/presentation/quick_add/quick_add_sheet.dart';
import '../navigation/animated_bottom_navigation.dart';
import '../navigation/app_nav_destinations.dart';
import '../navigation/nav_add_button.dart';
import '../splash/splash_host.dart';
import '../splash/splash_timeline.dart';

/// The main application shell: hosts the dock ([AnimatedBottomNavigation])
/// and preserves each tab's navigation stack via [StatefulShellRoute].
///
/// Tabs (see [appNavDestinations]): Today, Activity, [+], Reports, Plan.
/// Tab i opens branch i ([AppShellBranch]).
///
/// The shell is only responsible for navigation. Re-selecting the current
/// tab pops that branch back to its root. The + opens New expense
/// ([QuickAddSheet], decision D4); there is no press-and-hold.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  /// Tap on +: New expense, unless a test counts taps.
  final ValueChanged<BuildContext> onAdd;

  const AppShell({
    super.key,
    required this.navigationShell,
    this.onAdd = QuickAddSheet.show,
  });

  void _onDestinationSelected(int branch) {
    navigationShell.goBranch(
      branch,
      // Re-selecting the current tab pops it back to its root.
      initialLocation: branch == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      // The dock settles in with Today's map at the end of the launch
      // animation.
      bottomNavigationBar: SplashSettle(
        index: SplashTimeline.navIndex,
        child: AnimatedBottomNavigation(
          destinations: appNavDestinations,
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onDestinationSelected,
          // The + takes the dock's middle slot.
          center: Builder(
            builder: (context) => NavAddButton(onPressed: () => onAdd(context)),
          ),
        ),
      ),
    );
  }
}
