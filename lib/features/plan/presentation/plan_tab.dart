import 'package:flutter/widgets.dart';

import '../../../l10n/l10n.dart';

/// The tabs of Plan (decision D3), in their order on screen.
///
/// Each one has a link of its own, `/app/plan?tab=<id>`, so the old tab
/// roots (`/app/budgets`, `/app/bills`, `/app/pay-later`) and anything that
/// wants to open a tab can say which. The old Tools tab's link leads to
/// Settings, which holds what it held.
enum PlanTab {
  budget('budget'),
  bills('bills'),
  payLater('payLater'),
  loans('loans');

  const PlanTab(this.id);

  /// The `tab` query value and the key suffix (`planTab_<id>`).
  final String id;

  /// The tab's visible name, in the app's language.
  String get label => switch (this) {
    budget => L10n.current.commonBudget,
    bills => L10n.current.commonBills,
    payLater => L10n.current.planTabPayLater,
    loans => L10n.current.loansTab,
  };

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
