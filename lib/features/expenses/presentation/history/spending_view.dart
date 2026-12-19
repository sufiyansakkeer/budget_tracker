import '../../../../l10n/l10n.dart';

/// The two ways Spending groups the same expenses, in tab order.
///
/// By day is the list under its days, with the day-by-day chart folded
/// above it. By category ranks where the money went, each category with
/// its expenses under it. `/app/expenses?view=<id>` opens one.
enum SpendingView {
  byDay('day'),
  byCategory('category');

  const SpendingView(this.id);

  /// The `view` query value and the key suffix (`spendingTab_<id>`).
  final String id;

  /// The tab's visible name.
  String get label => switch (this) {
    byDay => L10n.current.spendingByDay,
    byCategory => L10n.current.spendingByCategory,
  };

  /// The view named by a `view` query value; By day for anything else.
  static SpendingView fromQuery(String? id) =>
      values.firstWhere((v) => v.id == id, orElse: () => byDay);
}
