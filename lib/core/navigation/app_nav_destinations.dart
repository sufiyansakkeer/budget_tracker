import 'package:flutter/material.dart';

import 'nav_destination.dart';

/// The four dock tabs, in bar order (spec §3). The add button sits
/// between Spending and Plan; it is an action, not a tab.
///
/// Spending holds what was Activity and Reports: the expenses, by day or
/// by category. Settings is a tab of its own, so the app's options are one
/// tap from anywhere.
///
/// The spec names Phosphor icons, bold when idle and filled when selected.
/// The app has no Phosphor set, so these are the closest Material glyphs,
/// each with a filled twin for the selected tab.
const List<AppNavDestination> appNavDestinations = [
  AppNavDestination(
    id: 'today',
    label: 'Today',
    icon: Icons.route_outlined,
    selectedIcon: Icons.route,
  ),
  AppNavDestination(
    id: 'spending',
    label: 'Spending',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
  ),
  AppNavDestination(
    id: 'plan',
    label: 'Plan',
    icon: Icons.map_outlined,
    selectedIcon: Icons.map,
  ),
  AppNavDestination(
    id: 'settings',
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  ),
];

/// The `StatefulShellRoute` branches in `app_router.dart`, in order. Each
/// tab opens the branch of the same index.
abstract final class AppShellBranch {
  static const int today = 0;
  static const int spending = 1;
  static const int plan = 2;
  static const int settings = 3;
}
