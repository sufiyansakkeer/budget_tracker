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

  /// Short label for the source chip.
  static String sourceLabel(RateLookup lookup) {
    if (lookup.fallbackReason != null) {
      return lookup.fallbackReason!.isOffline ? 'Offline' : "Couldn't update";
    }
    switch (lookup.origin) {
      case RateOrigin.online:
        return 'Online rate';
      case RateOrigin.cached:
        return 'Saved rate';
      case RateOrigin.identity:
        return 'Same currency';
    }
  }

  /// The sentence under the rate that says how it was obtained.
  static String sourceDetail(RateLookup lookup, DateTime now) {
    final rateDay = rateDateLabel(lookup.rate.rateDate, now);
    if (lookup.fallbackReason != null) {
      return lookup.fallbackReason!.isOffline
          ? 'Offline — using saved rate from $rateDay'
          : "Couldn't update. Using saved rate from $rateDay";
    }
    switch (lookup.origin) {
      case RateOrigin.online:
        return 'Updated ${_relativeDay(lookup.rate.rateDate, now) ?? rateDay}';
      case RateOrigin.cached:
        return 'Saved rate from $rateDay';
      case RateOrigin.identity:
        return 'No conversion needed';
    }
  }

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

  static String noRateTitle(String name, String code) =>
      'No ${currencyWord(name, code)} rate on this phone yet';

  static const String noRateBody =
      "Connect once to get today's rate. It is kept for when you are "
      'offline; an older rate shows its date.';

  static String derivedNote(RateLookup lookup) =>
      'Calculated from the ${lookup.rate.quoteCurrency} → '
      '${lookup.rate.baseCurrency} rate';

  static const String disclaimer =
      'Daily reference rates from central banks and official sources via '
      'Frankfurter. Not a live market or bank rate.';

  static const String refreshFailed = "Couldn't update. Using saved rate.";
  static const String refreshSucceeded = 'Rate updated';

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
