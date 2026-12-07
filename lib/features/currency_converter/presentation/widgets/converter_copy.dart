import 'package:flutter/widgets.dart';

import '../../domain/entities/exchange_rate_failure.dart';
import '../../domain/entities/rate_lookup.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';

/// User-facing wording for the converter, kept in one place so the screen
/// always explains where a rate came from in the same terms.
abstract final class ConverterCopy {
  /// Shown when there is no rate at all for the pair.
  static String failureMessage(
    ExchangeRateFailure failure, {
    required String base,
    required String quote,
  }) {
    switch (failure) {
      case ExchangeRateFailure.noConnection:
        return 'An internet connection is required to get the exchange rate '
            'for this currency pair.';
      case ExchangeRateFailure.timeout:
        return 'The exchange-rate service took too long to respond. Check '
            'your connection and try again.';
      case ExchangeRateFailure.unsupportedCurrency:
        return "The rate provider doesn't publish a rate for $base → $quote. "
            'Try a different currency.';
      case ExchangeRateFailure.serviceUnavailable:
        return 'The exchange-rate service is temporarily unavailable. Please '
            'try again in a few minutes.';
      case ExchangeRateFailure.badResponse:
        return 'The exchange-rate service sent an unexpected response. Please '
            'try again later.';
    }
  }

  static String failureTitle(ExchangeRateFailure failure) =>
      failure.isOffline ? "You're offline" : "Couldn't get the rate";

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
    final verb = lookup.origin == RateOrigin.online ? 'Fetched' : 'Saved';
    return '$verb $day, $time';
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
    return '$relative ${AppDates.time(context, local)}';
  }

  /// The currency in a word, for "No dollar rate on this phone yet": the
  /// last word of its name ("US Dollar" → "dollar"), or its code.
  static String currencyWord(String name, String code) {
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
    if (lookup.origin == RateOrigin.identity) return 'Same currency.';
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    final rd = lookup.rate.rateDate;
    final rateDay = DateTime(rd.year, rd.month, rd.day);
    final day = AppDates.weekday(rateDay, now: local);
    final reason = lookup.fallbackReason;
    if (reason != null) {
      final age = calendarDaysBetween(rateDay, today);
      final old = age <= 0 ? '' : ', ${age == 1 ? '1 day' : '$age days'} old';
      if (short) return 'Saved rate, $day$old.';
      final lead = reason.isOffline ? 'Offline' : "Couldn't update";
      return '$lead. Saved rate of $day$old: $rate. Not a bank rate.';
    }
    if (short) return 'Rate of $day. Not a bank rate.';
    return '$rate. Reference rate of $day, checked '
        '${fetchedWhen(context, lookup, now)}. Not a bank rate.';
  }

  static String noRateTitle(String name, String code) =>
      'No ${currencyWord(name, code)} rate on this phone yet';

  static const String noRateBody =
      "Connect once to get today's rate. It is kept for when you are "
      'offline; an older rate shows its date.';

  /// "today" / "yesterday" relative to the user's calendar day, reading
  /// [day]'s own calendar fields (a UTC reference day keeps its date).
  static String? _relativeDay(DateTime day, DateTime now) {
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    final diff = calendarDaysBetween(day, today);
    if (diff == 0) return 'today';
    if (diff == 1) return 'yesterday';
    return null;
  }
}
