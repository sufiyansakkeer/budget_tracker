import 'package:flutter/material.dart';

import 'nav_destination.dart';

/// The four C4 dock tabs, in bar order (spec §3, decision D3). The add
/// button sits between Activity and Reports; it is an action, not a tab.
///
/// The spec names Phosphor icons (path, list-bullets, chart-line-up,
/// map-trifold), bold when idle and filled when selected. The app has no
/// Phosphor set, so these are the closest Material glyphs; where Material
/// has a filled twin (Today, Plan) the selected tab uses it, and the line
/// glyphs (Activity, Reports) have no fill to switch to.
const List<AppNavDestination> appNavDestinations = [
  AppNavDestination(
    id: 'today',
    label: 'Today',
    icon: Icons.route_outlined,
    selectedIcon: Icons.route,
  ),
  AppNavDestination(
    id: 'activity',
    label: 'Activity',
    icon: Icons.format_list_bulleted,
    selectedIcon: Icons.format_list_bulleted,
  ),
  AppNavDestination(
    id: 'reports',
    label: 'Reports',
    icon: Icons.show_chart,
    selectedIcon: Icons.show_chart,
  ),
  AppNavDestination(
    id: 'plan',
    label: 'Plan',
    icon: Icons.map_outlined,
    selectedIcon: Icons.map,
  ),
];

/// The `StatefulShellRoute` branches in `app_router.dart`, in order. Each
/// tab opens the branch of the same index.
abstract final class AppShellBranch {
  static const int today = 0;
  static const int activity = 1;
  static const int reports = 2;
  static const int plan = 3;
}
