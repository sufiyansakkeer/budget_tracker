import 'package:flutter/widgets.dart';

import '../../domain/entities/exchange_rate_failure.dart';
import '../../domain/entities/rate_lookup.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';

/// User-facing wording for the converter, kept in one place so the screen
/// always explains where a rate came from in the same terms.
abstract final class ConverterCopy {
  static AppLocalizations get _t => L10n.current;

  /// Shown when there is no rate at all for the pair.
  static String failureMessage(
    ExchangeRateFailure failure, {
    required String base,
    required String quote,
  }) {
    switch (failure) {
      case ExchangeRateFailure.noConnection:
        return _t.converterNoConnection;
      case ExchangeRateFailure.timeout:
        return _t.converterTimeout;
      case ExchangeRateFailure.unsupportedCurrency:
        return _t.converterUnsupported(base, quote);
      case ExchangeRateFailure.serviceUnavailable:
        return _t.converterServiceDown;
      case ExchangeRateFailure.badResponse:
        return _t.converterBadResponse;
    }
  }

  static String failureTitle(ExchangeRateFailure failure) =>
      failure.isOffline ? _t.converterOfflineTitle : _t.converterFailedTitle;

  /// "Fetched today, 10:42 AM" / "Saved 25 Sep 2025, 18:03": the time in
  /// the device's 12/24-hour format, the year only outside this year.
  static String fetchedLabel(
    BuildContext context,
    RateLookup lookup,
    DateTime now,
  ) {
    final local = lookup.rate.fetchedAt.toLocal();
    final day = _relativeDay(local, now) ?? AppDates.day(local, now: now);
    final time = AppDates.time(context, local);
    return lookup.origin == RateOrigin.online
        ? _t.converterFetchedAt(day, time)
        : _t.converterSavedAt(day, time);
  }

  /// The provider's reference day: "today", "yesterday", "25 Sep" or, in
  /// another year, "25 Sep 2025".
  static String rateDateLabel(DateTime rateDate, DateTime now) =>
      _relativeDay(rateDate, now) ??
      AppDates.day(
        DateTime(rateDate.year, rateDate.month, rateDate.day),
        now: now.toLocal(),
      );

  /// When the rate was fetched, for the Tools tab's small print: "today
  /// 12:00 PM", "yesterday 6:03 PM", or an older rate's date, "3 Dec".
  static String fetchedWhen(
    BuildContext context,
    RateLookup lookup,
    DateTime now,
  ) {
    final local = lookup.rate.fetchedAt.toLocal();
    final relative = _relativeDay(local, now);
    if (relative == null) return AppDates.day(local, now: now);
    return _t.converterDayTime(relative, AppDates.time(context, local));
  }

  /// The currency in a word, for "No dollar rate on this phone yet": the
  /// last word of its name ("US Dollar" → "dollar"), or its code. The
  /// names are English, so another language says the code.
  static String currencyWord(String name, String code) {
    if (_t.localeName != 'en') return code;
    final words = name.trim().split(RegExp(r'\s+'));
    final last = words.isEmpty ? '' : words.last;
    return last.isEmpty ? code : last.toLowerCase();
  }

  /// The currency in a word, for more than one: "rupees", "dollars"; a
  /// word that keeps its form ("yen", "baht") stays as it is.
  static String currencyWords(String name, String code) {
    final word = currencyWord(name, code);
    if (word == code || _sameInPlural.contains(word) || word.endsWith('s')) {
      return word;
    }
    return '${word}s';
  }

  static const Set<String> _sameInPlural = {
    'yen',
    'yuan',
    'won',
    'baht',
    'rand',
    'kip',
    'renminbi',
  };

  /// The rate line under the answer (spec: the rate's own date, when it
  /// was checked, never a bank rate). [rate] is "₹88.42 for $1".
  ///
  /// A fresh rate: "₹88.42 for $1. Reference rate of Tue 8 Dec, checked
  /// today 12:00 PM. Not a bank rate." A saved one used because the
  /// provider couldn't be reached: "Offline. Saved rate of Mon 7 Dec, 2
  /// days old: ₹88.15 for $1. Not a bank rate." [short] is the large-text
  /// form: "Rate of Tue 8 Dec. Not a bank rate." / "Saved rate, Mon 7
  /// Dec, 2 days old."
  static String rateLine(
    BuildContext context,
    RateLookup lookup, {
    required String rate,
    required DateTime now,
    bool short = false,
  }) {
    if (lookup.origin == RateOrigin.identity) return _t.converterSameCurrency;
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    final rd = lookup.rate.rateDate;
    final rateDay = DateTime(rd.year, rd.month, rd.day);
    final day = AppDates.weekday(rateDay, now: local);
    final reason = lookup.fallbackReason;
    if (reason != null) {
      final age = calendarDaysBetween(rateDay, today);
      if (short) {
        return age <= 0
            ? _t.converterSavedShort(day)
            : _t.converterSavedShortOld(age, day);
      }
      final lead = reason.isOffline
          ? _t.converterLeadOffline
          : _t.converterLeadFailed;
      return age <= 0
          ? _t.converterSavedLong(lead, day, rate)
          : _t.converterSavedLongOld(age, lead, day, rate);
    }
    if (short) return _t.converterRateShort(day);
    return _t.converterRateLong(rate, day, fetchedWhen(context, lookup, now));
  }

  static String noRateTitle(String name, String code) =>
      _t.converterNoRateTitle(currencyWord(name, code));

  static String get noRateBody => _t.converterNoRateBody;

  /// "today" / "yesterday" relative to the user's calendar day, reading
  /// [day]'s own calendar fields (a UTC reference day keeps its date).
  static String? _relativeDay(DateTime day, DateTime now) {
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    final diff = calendarDaysBetween(day, today);
    if (diff == 0) return _t.converterToday;
    if (diff == 1) return _t.converterYesterday;
    return null;
  }
}
