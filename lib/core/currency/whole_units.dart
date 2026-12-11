import 'dart:math' as math;

import 'currency_formatter.dart';
import 'money_math.dart';

/// Moves an amount saved with a fraction in a currency that has none (yen)
/// to whole units, the way that never makes Free to spend look bigger: the
/// spending side rounds up (as the converter's "Use" does), the budget's
/// amount rounds down.
///
/// Amounts were stored at two decimals for every currency before typed
/// fields took the currency's own decimals, so a ¥1,500.75 bill could be
/// saved; it becomes ¥1,501 everywhere.
abstract final class WholeUnits {
  /// Whether [currency] takes no minor units (JPY).
  static bool applies(String? currency) =>
      currency != null &&
      currency.isNotEmpty &&
      CurrencyFormatter.decimalDigitsFor(currency) == 0;

  /// A spending-side amount (an expense, bill, payment, Kept aside, a
  /// savings goal) up to whole units; anything above 0 and under 1 becomes
  /// 1, never 0.
  static double up(double amount) {
    final cents = _cents(amount);
    if (cents <= 0) return amount;
    return math.max(1, (cents + 99) ~/ 100).toDouble();
  }

  /// A budget's amount down to whole units.
  static double down(double amount) {
    final cents = _cents(amount);
    if (cents <= 0) return amount;
    return (cents ~/ 100).toDouble();
  }

  /// A payment's allocations in whole units: each rounds [up], then the
  /// last ones are trimmed so together they are no more than [payment]
  /// (already whole) and none goes below 0.
  static List<double> allocations(List<double> amounts, double payment) {
    final rounded = [for (final a in amounts) up(a)];
    var over = rounded.fold<double>(0, (sum, a) => sum + a) - payment;
    for (var i = rounded.length - 1; i >= 0 && over > 0; i--) {
      final cut = math.min(over, rounded[i]);
      rounded[i] -= cut;
      over -= cut;
    }
    return rounded;
  }

  /// [amount] in hundredths, exactly (1500.75 → 150075).
  static int _cents(double amount) => _math.toUnits(amount);

  static final MoneyMath _math = MoneyMath.forCurrency('JPY');
}
