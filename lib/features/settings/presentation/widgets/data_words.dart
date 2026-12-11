import '../../../../core/dates/date_range_format.dart';

/// The small pieces of wording the data sheets share (Restore, the
/// spreadsheet preview, an import's result).
abstract final class DataWords {
  /// "1 expense", "12 expenses"; [many] for an irregular plural.
  static String count(int n, String one, [String? many]) =>
      '$n ${n == 1 ? one : (many ?? '${one}s')}';

  /// "a", "a and b", "a, b and c".
  static String and(List<String> items) => switch (items.length) {
    0 => '',
    1 => items.single,
    _ => '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}',
  };

  /// The days some records fall on: "Tue 8 Dec" (one day), "Fri 4 and Sat
  /// 5 Dec" (two), "Wed 2 to Tue 8 Dec" (more). The year shows outside the
  /// current one.
  static String days(Iterable<DateTime> dates, {DateTime? now}) {
    final days = {
      for (final d in dates) DateTime(d.year, d.month, d.day),
    }.toList()..sort();
    if (days.isEmpty) return '';
    final first = days.first;
    final last = days.last;
    final end = AppDates.weekday(last, now: now);
    if (days.length == 1) return end;
    final start = first.year == last.year && first.month == last.month
        ? '${AppDates.weekdayShort(first)} ${first.day}'
        : AppDates.weekday(first, now: now);
    return '$start ${days.length == 2 ? 'and' : 'to'} $end';
  }

  /// "row 15", "rows 4 and 9", "rows 4, 7, 9, 11, 12 and 3 more".
  static String rows(List<int> numbers) {
    if (numbers.length == 1) return 'row ${numbers.single}';
    const shown = 5;
    if (numbers.length <= shown + 1) {
      return 'rows ${and([for (final n in numbers) '$n'])}';
    }
    return 'rows ${numbers.take(shown).join(', ')} and '
        '${numbers.length - shown} more';
  }
}
