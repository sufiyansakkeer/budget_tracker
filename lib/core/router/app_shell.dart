import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigation/animated_bottom_navigation.dart';
import '../navigation/app_nav_destinations.dart';
import '../navigation/nav_add_button.dart';

/// The main application shell: hosts the dock ([AnimatedBottomNavigation])
/// and preserves each tab's navigation stack via [StatefulShellRoute].
///
/// Tabs (see [appNavDestinations]): Today, Activity, [+], Reports, Plan.
/// Tab i opens branch i ([AppShellBranch]).
///
/// The shell is only responsible for navigation. Re-selecting the current
/// tab pops that branch back to its root. What the add button opens comes
/// from the router ([onAdd], [onAddHold]).
class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  /// Tap on +.
  final ValueChanged<BuildContext> onAdd;

  /// Press and hold on +.
  final ValueChanged<BuildContext> onAddHold;

  const AppShell({
    super.key,
    required this.navigationShell,
    required this.onAdd,
    required this.onAddHold,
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
      bottomNavigationBar: AnimatedBottomNavigation(
        destinations: appNavDestinations,
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onDestinationSelected,
        // The + takes the dock's middle slot.
        center: Builder(
          builder: (context) => NavAddButton(
            onPressed: () => onAdd(context),
            onLongPress: () => onAddHold(context),
          ),
        ),
      ),
    );
  }
}
