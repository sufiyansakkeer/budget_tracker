/// What every surface outside the app shows, read once per refresh.
///
/// [OutsideSnapshot] is built by `GetOutsideSnapshotUseCase` and handed to
/// every surface: the widget's `monivo_outside` payload, the notification,
/// the shortcuts and the tile. They all read the same [OutsideSnapshot.items]
/// in the same order (`RepeatPurchase.pick`'s), so they always agree.
library;

import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../dashboard/domain/entities/repeat_purchase.dart';

/// Whether today's figures exist, and if not, why.
enum OutsideState {
  /// The active budget runs today: [OutsideSnapshot.today] is set.
  ready,

  /// No budget is active.
  noBudget,

  /// The active budget starts later.
  notStarted,

  /// The active budget has ended (or is archived).
  ended,

  /// The figures couldn't be read.
  error,
}

/// One Record again purchase, with what a surface needs to draw it.
class OutsideItem {
  /// Where it sits: 0 first. Pick's order, never re-sorted.
  final int slot;
  final RepeatPurchase purchase;

  /// Its category's name and icon key ("Travel", "flight"): what the
  /// surfaces show instead of [RepeatPurchase.title] while App lock is on.
  final String categoryName;
  final String categoryIcon;

  /// Today's figures once it is recorded
  /// (`SafeToSpendCalculator.preview(input, draftToday: amount)`, Quick
  /// add's preview); null for tomorrow's list.
  final SafeToSpendEntity? after;

  const OutsideItem({
    required this.slot,
    required this.purchase,
    required this.categoryName,
    required this.categoryIcon,
    this.after,
  });
}

/// Today's newest save in the running budget, from any surface or the app:
/// a newer one replaces the notification's last result.
class OutsideSave {
  final String expenseId;

  /// What Record again calls it (`RepeatPurchase.titleOf`).
  final String title;
  final double amount;
  final String category;
  final DateTime createdAt;

  /// How many of today's purchases share [title], this one included.
  final int today;

  const OutsideSave({
    required this.expenseId,
    required this.title,
    required this.amount,
    required this.category,
    required this.createdAt,
    this.today = 1,
  });
}

class OutsideSnapshot {
  /// When it was read, and its calendar day.
  final DateTime now;
  final DateTime day;

  final OutsideState state;

  /// The active budget's figures today; null unless [state] is ready.
  final SafeToSpendEntity? today;

  /// The active budget, when there is one (for not started / ended words).
  final String? budgetName;
  final DateTime? budgetStart;
  final DateTime? budgetEnd;

  /// Record again, in `RepeatPurchase.pick`'s order; empty unless ready.
  final List<OutsideItem> items;

  /// Tomorrow's Record again (today's purchases counted, today's counts
  /// back at 0), for the shortcuts' republish at midnight.
  final List<OutsideItem> tomorrow;

  /// App lock is on: surfaces show categories, never names or history.
  final bool locked;

  /// The text scale last seen in the app (a background engine has none of
  /// its own).
  final double textScale;

  /// More than one budget runs today: results say where they went ("To
  /// December").
  final bool severalRunning;

  /// Today's newest save; null when nothing is recorded today (or unread).
  final OutsideSave? latestSave;

  const OutsideSnapshot({
    required this.now,
    required this.day,
    required this.state,
    this.today,
    this.budgetName,
    this.budgetStart,
    this.budgetEnd,
    this.items = const [],
    this.tomorrow = const [],
    this.locked = false,
    this.textScale = 1,
    this.severalRunning = false,
    this.latestSave,
  });

  /// From this text scale on, surfaces use their large-text layout (one
  /// Record again button; the notification's plain template). The
  /// notification's 1.3 cut-off, used for every surface so they switch
  /// together.
  static const double largeTextFrom = 1.3;

  bool get largeText => textScale >= largeTextFrom;
}
