import 'package:equatable/equatable.dart';

import '../entities/expense_category.dart';
import '../entities/expense_entity.dart';

/// A description used before, with the category it was last saved in.
class PastDescription extends Equatable {
  final String text;
  final String categoryId;

  const PastDescription(this.text, this.categoryId);

  @override
  List<Object?> get props => [text, categoryId];
}

/// The descriptions written before, most used first, for the New expense
/// sheet's suggestions.
///
/// Read-only. Descriptions are matched without case and trimmed; each keeps
/// the wording and the category of its most recent use. A tie in use goes
/// to the most recent. Bill payments are left out (their note follows the
/// bill), and so are notes longer than [maxLength] or over more than one
/// line: those are notes, not names for a purchase. A description whose
/// latest category is archived or unknown is not offered.
class RankDescriptionsByUseUseCase {
  const RankDescriptionsByUseUseCase();

  /// Longer than this, a note is not offered back.
  static const int maxLength = 40;

  List<PastDescription> call({
    required List<ExpenseCategory> categories,
    required List<ExpenseEntity> expenses,
    int limit = 50,
  }) {
    final usable = {
      for (final c in categories)
        if (!c.isArchived) c.id,
    };
    final counts = <String, int>{};
    final latest = <String, ExpenseEntity>{};
    for (final e in expenses) {
      final text = e.note?.trim() ?? '';
      if (e.billId != null ||
          text.isEmpty ||
          text.length > maxLength ||
          text.contains('\n')) {
        continue;
      }
      final key = text.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
      final previous = latest[key];
      if (previous == null || e.time.isAfter(previous.time)) latest[key] = e;
    }
    final keys =
        [
          for (final k in counts.keys)
            if (usable.contains(latest[k]!.categoryId)) k,
        ]..sort((a, b) {
          final byCount = counts[b]!.compareTo(counts[a]!);
          if (byCount != 0) return byCount;
          return latest[b]!.time.compareTo(latest[a]!.time);
        });
    return List.unmodifiable([
      for (final k in keys.take(limit))
        PastDescription(latest[k]!.note!.trim(), latest[k]!.categoryId),
    ]);
  }

  /// The ones [query] points to, in [past]'s order: those it starts, then,
  /// from two letters, those with a later word it starts ("ca" finds "Cab
  /// to office" and "Taxi cab"). The one [query] already is is left out.
  static List<PastDescription> matches(
    List<PastDescription> past,
    String query, {
    int limit = 3,
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return past.take(limit).toList();
    return [
      for (final p in past)
        if (matchAt(p.text, q) >= 0 && p.text.toLowerCase() != q) p,
    ].take(limit).toList();
  }

  /// Where [query] matches in [text] (see [matches]); -1 when it doesn't.
  static int matchAt(String text, String query) {
    final t = text.toLowerCase();
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return -1;
    if (t.startsWith(q)) return 0;
    if (q.length < 2) return -1;
    var at = 0;
    for (final word in t.split(' ')) {
      if (at > 0 && word.startsWith(q)) return at;
      at += word.length + 1;
    }
    return -1;
  }

  /// The one [words] spell exactly (case and outer spaces aside), if any.
  static PastDescription? exact(List<PastDescription> past, String words) {
    final q = words.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final p in past) {
      if (p.text.toLowerCase() == q) return p;
    }
    return null;
  }
}
