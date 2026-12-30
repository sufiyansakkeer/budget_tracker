import 'package:flutter/painting.dart';

import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';

/// The small pieces of wording the data sheets share (Restore, the
/// spreadsheet preview, an import's result), in the app's language.
abstract final class DataWords {
  static AppLocalizations get _t => L10n.current;

  /// "1 expense", "12 expenses".
  static String expenses(int n) => _t.settingsDataExpenses(n);
  static String bills(int n) => _t.settingsDataBills(n);
  static String budgets(int n) => _t.settingsDataBudgets(n);
  static String payLaterTabs(int n) => _t.settingsDataPayLaterTabs(n);
  static String tabs(int n) => _t.settingsDataTabs(n);
  static String loans(int n) => _t.settingsDataLoans(n);
  static String categories(int n) => _t.settingsDataCategories(n);

  /// "1 row", "3 rows".
  static String rowCount(int n) => _t.settingsDataRowCount(n);

  /// "a", "a and b", "a, b and c".
  static String and(List<String> items) => switch (items.length) {
    0 => '',
    1 => items.single,
    _ => _t.settingsDataAnd(
      items.sublist(0, items.length - 1).join(_t.commonListSeparator),
      items.last,
    ),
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
        ? AppDates.weekdayDay(first)
        : AppDates.weekday(first, now: now);
    return days.length == 2
        ? _t.settingsDataDaysTwo(start, end)
        : _t.settingsDataDaysRange(start, end);
  }

  /// "row 15", "rows 4 and 9", "rows 4, 7, 9, 11, 12 and 3 more".
  static String rows(List<int> numbers) {
    if (numbers.length == 1) return _t.settingsDataRow('${numbers.single}');
    const shown = 5;
    if (numbers.length <= shown + 1) {
      return _t.settingsDataRows(and([for (final n in numbers) '$n']));
    }
    return _t.settingsDataRowsMore(
      numbers.take(shown).join(_t.commonListSeparator),
      numbers.length - shown,
    );
  }

  /// A sentence whose [values] (amounts) are set in [style]: [build] makes
  /// the sentence with a stand-in for each value, so the words stay in the
  /// language's own order.
  static TextSpan withValues(
    String Function(List<String> marks) build,
    List<String> values,
    TextStyle style,
  ) {
    final marks = [
      for (var i = 0; i < values.length; i++) String.fromCharCode(0xE000 + i),
    ];
    final text = build(marks);
    final spans = <InlineSpan>[];
    final plain = StringBuffer();
    for (final rune in text.runes) {
      final i = rune - 0xE000;
      if (i >= 0 && i < values.length) {
        if (plain.isNotEmpty) {
          spans.add(TextSpan(text: plain.toString()));
          plain.clear();
        }
        spans.add(TextSpan(text: values[i], style: style));
      } else {
        plain.writeCharCode(rune);
      }
    }
    if (plain.isNotEmpty) spans.add(TextSpan(text: plain.toString()));
    return TextSpan(children: spans);
  }
}
