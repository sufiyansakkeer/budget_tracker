import 'package:flutter/widgets.dart';

/// The tabs of Plan (decision D3), in their order on screen.
///
/// Each one has a link of its own, `/app/plan?tab=<id>`, so the old tab
/// roots (`/app/budgets`, `/app/bills`, `/app/pay-later`) and anything that
/// wants to open a tab can say which. Tools holds the converter and the
/// phone-level features (widget, app lock, backup, export).
enum PlanTab {
  budget('budget', 'Budget'),
  bills('bills', 'Bills'),
  payLater('payLater', 'Pay later'),
  tools('tools', 'Tools');

  const PlanTab(this.id, this.label);

  /// The `tab` query value and the key suffix (`planTab_<id>`).
  final String id;

  /// The tab's visible name.
  final String label;

  /// Plan's own path.
  static const String path = '/app/plan';

  /// The link that opens Plan on this tab.
  String get location => '$path?tab=$id';

  /// Key of this tab in Plan's tab bar.
  Key get key => Key('planTab_$id');

  /// The tab named by a `tab` query value; Budget for anything else.
  static PlanTab fromQuery(String? id) =>
      values.firstWhere((t) => t.id == id, orElse: () => budget);
}
