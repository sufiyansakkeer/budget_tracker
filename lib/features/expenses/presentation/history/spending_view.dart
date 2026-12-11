/// The two ways Spending groups the same expenses, in tab order.
///
/// By day is the list under its days, with the day-by-day chart folded
/// above it. By category ranks where the money went, each category with
/// its expenses under it. `/app/expenses?view=<id>` opens one.
enum SpendingView {
  byDay('day', 'By day'),
  byCategory('category', 'By category');

  const SpendingView(this.id, this.label);

  /// The `view` query value and the key suffix (`spendingTab_<id>`).
  final String id;

  /// The tab's visible name.
  final String label;

  /// The view named by a `view` query value; By day for anything else.
  static SpendingView fromQuery(String? id) =>
      values.firstWhere((v) => v.id == id, orElse: () => byDay);
}
