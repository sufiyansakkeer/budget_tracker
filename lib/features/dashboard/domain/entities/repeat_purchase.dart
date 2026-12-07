import 'package:equatable/equatable.dart';

import '../../../../core/dates/calendar_dates.dart';
import 'recent_expense_entity.dart';

/// Something bought again and again, as Home's "Record again" offers it:
/// one tap records it once more, for its newest amount, in its newest
/// category and on the Pay later tab it was last bought on.
class RepeatPurchase extends Equatable {
  /// What the row calls it: the note, else the category's name.
  final String title;
  final double amount;
  final String categoryId;

  /// The note to save with it; null when [title] is the category's name.
  final String? note;

  /// The Pay later tab it was last bought on, when that tab is still open.
  final String? tabId;
  final String? tabName;

  /// How many times it was recorded today already.
  final int today;

  const RepeatPurchase({
    required this.title,
    required this.amount,
    required this.categoryId,
    this.note,
    this.tabId,
    this.tabName,
    this.today = 0,
  });

  /// How many earlier days are looked at, today not included.
  static const int window = 14;

  /// How many are offered at most.
  static const int most = 3;

  /// The purchases [before] (the [window] days before today, any order)
  /// recorded on at least two different days, most days first, then the
  /// most recent; at most [most]. Bill payments are left out. [todays] are
  /// today's expenses, which only count towards [today]: the list and its
  /// order are worked out from the days before, so they stay the same all
  /// day and a second tap in the same place records the same thing.
  /// [tabOf] gives the open tab an expense was bought on, or null.
  static List<RepeatPurchase> pick({
    required List<RecentExpenseEntity> before,
    required List<RecentExpenseEntity> todays,
    required ({String id, String name})? Function(String expenseId) tabOf,
  }) {
    final byTitle = <String, _Seen>{};
    for (final e in before) {
      if (e.billId != null) continue;
      final title = titleOf(e);
      final seen = byTitle.putIfAbsent(title.toLowerCase(), _Seen.new);
      seen.days.add(e.date.dateOnly);
      final last = seen.last;
      if (last == null || _newer(e, last)) seen.last = e;
    }
    final picked =
        byTitle.values.where((s) => s.days.length >= 2).toList()..sort((a, b) {
          final byDays = b.days.length.compareTo(a.days.length);
          if (byDays != 0) return byDays;
          return _newer(a.last!, b.last!) ? -1 : 1;
        });
    return [
      for (final s in picked.take(most))
        () {
          final e = s.last!;
          final title = titleOf(e);
          final tab = tabOf(e.id);
          final note = e.note?.trim();
          return RepeatPurchase(
            title: title,
            amount: e.amount,
            categoryId: e.categoryId,
            note: note == null || note.isEmpty ? null : note,
            tabId: tab?.id,
            tabName: tab?.name,
            today: todays
                .where(
                  (t) =>
                      t.billId == null &&
                      titleOf(t).toLowerCase() == title.toLowerCase(),
                )
                .length,
          );
        }(),
    ];
  }

  /// The note, else the category's name (as Home's rows name an expense).
  static String titleOf(RecentExpenseEntity e) {
    final note = e.note?.trim();
    return note == null || note.isEmpty ? e.categoryName : note;
  }

  /// [a] was recorded after [b]: by day and time, then when it was saved.
  static bool _newer(RecentExpenseEntity a, RecentExpenseEntity b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate > 0;
    return a.createdAt.isAfter(b.createdAt);
  }

  @override
  List<Object?> get props => [
    title,
    amount,
    categoryId,
    note,
    tabId,
    tabName,
    today,
  ];
}

class _Seen {
  final Set<DateTime> days = {};
  RecentExpenseEntity? last;
}
