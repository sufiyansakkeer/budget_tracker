import 'package:flutter/foundation.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import '../bloc/onboarding_state.dart';

/// The sample budget Welcome explains the daily figure with (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.1 "Sample figures"): the
/// region currency's typical budget over the [days] days from today,
/// worked out by the dashboard's engine through
/// [OnboardingState.safeToSpendPreview], so the daily figure is the one
/// Home would show. Only Welcome shows it; it is never offered as a
/// suggestion elsewhere.
@immutable
class WelcomeSample {
  /// ISO code of the sample's currency.
  final String currency;

  /// The sample budget, a whole amount.
  final double total;

  /// Days in the sample period, both ends counted (the engine's count).
  final int days;

  /// The daily amount, unrounded, as the engine gives it.
  final double daily;

  const WelcomeSample._({
    required this.currency,
    required this.total,
    required this.days,
    required this.daily,
  });

  /// Each region currency's sample budget (the spec's table).
  static const Map<String, double> totals = {
    'INR': 30000,
    'USD': 1500,
    'EUR': 1400,
    'AED': 6000,
    'OMR': 600,
    'GBP': 1200,
    'CAD': 2000,
    'AUD': 2200,
    'JPY': 200000,
    'SGD': 2000,
  };

  /// The sample period: today to today + 30.
  static const int periodDays = 31;

  /// A currency with no sample of its own shows the default one.
  static const CurrencyEntity _fallback = CurrencyEntity(
    code: 'INR',
    symbol: '₹',
    name: 'Indian Rupee',
  );

  /// The sample for [currency] over [periodDays] days from [today].
  factory WelcomeSample.of(CurrencyEntity currency, DateTime today) {
    final shown = totals.containsKey(currency.code) ? currency : _fallback;
    final total = totals[shown.code]!;
    final day = today.dateOnly;
    final preview = OnboardingState(
      startDate: day,
      endDate: day.addDays(periodDays - 1),
      selectedCurrency: shown,
      monthlyBudgetInput: total.toStringAsFixed(0),
      parsedBudget: total,
    ).safeToSpendPreview(day)!;
    return WelcomeSample._(
      currency: shown.code,
      total: total,
      days: preview.totalDays,
      daily: preview.dailySafeToSpend,
    );
  }

  /// "₹30,000".
  String get totalText => AppMoney.format(total, currency: currency);

  /// "₹967.74": the daily amount, floored to the digits shown.
  String get dailyText =>
      AppMoney.format(daily, currency: currency, floored: true);
}
