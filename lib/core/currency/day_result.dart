import 'currency_formatter.dart';
import 'money_math.dart';

/// A day's result as it is shown (spec §8, "Per-day targets"): the day's
/// target floored to the digits shown, and that shown target − what was
/// spent. One rule for Activity's day headers and Reports' Day by day, so
/// "₹285.21 under" reads the same on both. It only rounds the engine's
/// figures for display; nothing is worked out again.
class DayResult {
  /// The target floored to [currency]'s digits.
  final double shownTarget;

  /// [shownTarget] − spent, at the currency's precision: left (today) or
  /// under when ≥ 0, over by its magnitude when < 0.
  final double difference;

  const DayResult._(this.shownTarget, this.difference);

  factory DayResult.of({
    required double target,
    required double spent,
    required String currency,
  }) {
    final shown = CurrencyFormatter.floorForDisplay(
      target,
      code: currency,
    ).amount;
    return DayResult._(
      shown,
      MoneyMath.forCurrency(currency).subtract(shown, spent),
    );
  }

  bool get over => difference < 0;
}
