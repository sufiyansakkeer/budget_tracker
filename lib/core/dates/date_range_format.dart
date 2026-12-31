import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';

/// Every date and time the app shows, in one order: day, month, year
/// ("5 Nov 2026"), never the US "Nov 5, 2026".
///
/// Short forms drop the year only when the date is in the current year
/// ([now] defaults to the clock), so a date from another year is never
/// ambiguous. Times follow the device's 12/24-hour setting through
/// [TimeOfDay.format].
///
/// Machine formats (`yyyy-MM-dd` payloads, file names, CSV) are not here:
/// they are data, not display.
abstract final class AppDates {
  // Each format is made for the language on screen ([L10n.current]): month
  // and day names follow it ("5 نوفمبر", "5 नव॰"), digits stay Western in
  // every language, like the amounts (lib/l10n/README.md). English uses
  // intl's default locale, so its output is exactly what it always was.
  static DateFormat get _d => _format('d MMM');
  static DateFormat get _dy => _format('d MMM yyyy');
  static DateFormat get _wd => _format('EEE d MMM');
  static DateFormat get _wdy => _format('EEE d MMM yyyy');
  static DateFormat get _long => _format('d MMMM yyyy');
  static DateFormat get _spoken => _format('d MMMM');
  static DateFormat get _longWeekday => _format('EEEE d MMMM');
  static DateFormat get _longWeekdayYear => _format('EEEE d MMMM yyyy');
  static DateFormat get _weekdayName => _format('EEEE');
  static DateFormat get _weekdayShort => _format('E');
  static DateFormat get _wdDay => _format('EEE d');
  static DateFormat get _month => _format('MMM');
  static DateFormat get _monthName => _format('MMMM');
  static DateFormat get _monthNameYear => _format('MMMM yyyy');
  static DateFormat get _monthYear => _format('MMM yyyy');
  static DateFormat get _monthShortYear => _format("MMM ''yy");

  static final Map<String, DateFormat> _cache = {};

  static bool _namesLoaded = false;

  /// The locale dates are written in: the language on screen, or intl's
  /// default (English) for English.
  ///
  /// The month and day names come from flutter_localizations, which loads
  /// them (for every language at once, synchronously) when MaterialApp
  /// first loads its strings. A background engine (the widget, a
  /// notification) has no MaterialApp, so they are loaded here the same
  /// way the first time another language needs them.
  static String? get _locale {
    final name = L10n.current.localeName;
    if (name == 'en') return null;
    if (!_namesLoaded) {
      _namesLoaded = true;
      GlobalMaterialLocalizations.delegate.load(const Locale('en'));
    }
    try {
      return DateFormat.localeExists(name) ? name : null;
    } on Exception {
      return null;
    }
  }

  static DateFormat _format(String pattern) {
    final locale = _locale;
    return _cache.putIfAbsent(
      '${locale ?? ''}|$pattern',
      () => DateFormat(pattern, locale)..useNativeDigits = false,
    );
  }

  /// Where "the current year" comes from when a caller passes no `now`.
  /// Tests set it, so their dates read the same in any real year.
  @visibleForTesting
  static DateTime Function() yearClock = DateTime.now;

  static bool _thisYear(DateTime d, DateTime? now) =>
      d.year == (now ?? yearClock()).year;

  /// "5 Nov", or "5 Nov 2025" outside the current year.
  static String day(DateTime d, {DateTime? now}) =>
      (_thisYear(d, now) ? _d : _dy).format(d);

  /// "5 Nov", never with the year: only for labels inside a period that
  /// already states its year (chart axes and bars).
  static String dayMonth(DateTime d) => _d.format(d);

  /// "Thu 5 Nov", never with the year; see [dayMonth].
  static String weekdayMonth(DateTime d) => _wd.format(d);

  /// "5 Nov 2026", always with the year.
  static String dayWithYear(DateTime d) => _dy.format(d);

  /// "Thu 5 Nov", or "Thu 5 Nov 2025" outside the current year.
  static String weekday(DateTime d, {DateTime? now}) =>
      (_thisYear(d, now) ? _wd : _wdy).format(d);

  /// "Thu 5 Nov 2026", always with the year (details and form fields).
  static String fullDay(DateTime d) => _wdy.format(d);

  /// "5 November 2026".
  static String longDay(DateTime d) => _long.format(d);

  /// "5 November", or "5 November 2025" outside the current year: the
  /// spoken form of [day] for screen readers.
  static String spokenDay(DateTime d, {DateTime? now}) =>
      (_thisYear(d, now) ? _spoken : _long).format(d);

  /// "Thursday 5 November", for today in a greeting.
  static String longWeekday(DateTime d) => _longWeekday.format(d);

  /// "Thursday".
  static String weekdayName(DateTime d) => _weekdayName.format(d);

  /// "Thu", for chart axes.
  static String weekdayShort(DateTime d) => _weekdayShort.format(d);

  /// "Nov", or with [withYear] "Nov 2026".
  static String month(DateTime d, {bool withYear = false}) =>
      (withYear ? _monthYear : _month).format(d);

  /// "Nov '26", for chart axes that span years.
  static String monthShortYear(DateTime d) => _monthShortYear.format(d);

  /// "November".
  static String monthName(DateTime d) => _monthName.format(d);

  /// "November 2026".
  static String monthNameYear(DateTime d) => _monthNameYear.format(d);

  /// "Thursday 5 November 2026".
  static String longWeekdayYear(DateTime d) => _longWeekdayYear.format(d);

  /// "Thu 5", for a day inside a month that is already named.
  static String weekdayDay(DateTime d) => _wdDay.format(d);

  /// "5 November", never with the year: the spoken form of [dayMonth].
  static String spokenDayMonth(DateTime d) => _spoken.format(d);

  /// The time of day without a [BuildContext] ("9:00 PM"), for text built
  /// outside the widget tree; prefer [time], which follows the device's
  /// 12/24-hour setting.
  static String clock(DateTime t) => _format('jm').format(t);

  static final RegExp _dayMonth = RegExp(r'\b(\d{1,2}) ([A-Z][a-z]{2})\b');
  static final RegExp _weekdayDay = RegExp(r'\b([A-Z][a-z]{2}) (\d{1,2} )');
  static final RegExp _inDays = RegExp(r'\bin (\d+) (days?|weeks?|months?)\b');

  /// [text] with each date and "in 3 days" held together by no-break
  /// spaces ("Mon 28 Dec", "28 Dec", "in 12 days"), so large text breaks a
  /// line between them, never inside one. Everything else wraps as before.
  static String keepTogether(String text) => text
      .replaceAllMapped(_dayMonth, (m) => '${m[1]} ${m[2]}')
      .replaceAllMapped(_weekdayDay, (m) => '${m[1]} ${m[2]}')
      .replaceAllMapped(_inDays, (m) => 'in ${m[1]} ${m[2]}');

  /// The time of day in the device's 12- or 24-hour format ("9:00 AM" or
  /// "09:00").
  static String time(BuildContext context, DateTime t) =>
      TimeOfDay.fromDateTime(t).format(context);

  /// "5 Nov 2026, 9:00 AM" (or "…, 09:00" on a 24-hour device).
  static String dateTime(BuildContext context, DateTime t) =>
      '${dayWithYear(t)}, ${time(context, t)}';

  /// "1 Aug – 31 Aug 2026"; the start keeps its year when the years differ.
  static String range(DateTime start, DateTime end) {
    final startFmt = start.year == end.year ? _d : _dy;
    return '${startFmt.format(start)} – ${_dy.format(end)}';
  }

  /// The compact form: "30 Sep" (one day), "22 – 30 Sep" (one month),
  /// "28 Sep – 4 Oct". Outside the current year the year is added
  /// ("22 – 30 Sep 2025", "20 Dec 2025 – 19 Jan 2026"); [withYear] adds it
  /// always, for a document read later (the PDF report).
  static String span(
    DateTime start,
    DateTime end, {
    DateTime? now,
    bool withYear = false,
  }) {
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    final year = withYear || !_thisYear(start, now) || !_thisYear(end, now);
    if (sameDay) return (year ? _dy : _d).format(start);
    if (start.year != end.year) {
      return '${_dy.format(start)} – ${_dy.format(end)}';
    }
    final endText = (year ? _dy : _d).format(end);
    if (start.month == end.month) return '${start.day} – $endText';
    return '${_d.format(start)} – $endText';
  }
}
