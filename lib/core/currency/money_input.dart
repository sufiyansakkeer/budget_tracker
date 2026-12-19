import 'currency_formatter.dart';
import 'exact_decimal.dart';
import 'money_math.dart';
import '../constants/app_copy.dart';
import '../../l10n/l10n.dart';

/// How precisely an amount may be typed, shared by every money field and
/// the validators behind them, so a form never rejects what its field let
/// through.
///
/// An amount may have as many decimals as its currency's minor units, as
/// the amount pads allow: OMR 7.125, INR 249.50, JPY whole yen. Each fits
/// [MoneyMath]'s unit, so whatever is entered is summed and compared
/// without being rounded.
abstract final class MoneyInput {
  /// Decimals allowed for an amount in [currency] (OMR 3, INR 2, JPY 0).
  /// An unknown or missing currency gets two.
  static int maxDecimals(String? currency) =>
      currency == null || currency.isEmpty
      ? 2
      : CurrencyFormatter.decimalDigitsFor(currency);

  /// The most decimals any supported currency takes, for fields that are
  /// not tied to one currency (such as a filter across budgets).
  static const int anyCurrencyDecimals = 3;

  /// What a field accepts while typing: digits, one point and at most
  /// [decimals] digits after it.
  static RegExp pattern(int decimals) =>
      decimals <= 0 ? RegExp(r'^\d*') : RegExp('^\\d*\\.?\\d{0,$decimals}');

  /// The decimals in [input] beyond what [currency] allows ("Use up to 3
  /// decimal places."); null when the input is within it or is not a
  /// decimal number.
  static String? decimalsError(String input, String? currency) {
    final parts = input.trim().split('.');
    final allowed = maxDecimals(currency);
    if (parts.length > 1 && parts[1].length > allowed) {
      return allowed == 0
          ? ValidationCopy.noDecimals(wholeName(currency))
          : ValidationCopy.tooManyDecimals(allowed);
    }
    return null;
  }

  /// What a currency with no decimals is called in a sentence: "Yen";
  /// another one by its code.
  static String wholeName(String? currency) => currency?.toUpperCase() == 'JPY'
      ? L10n.current.coreCurrencyYenName
      : (currency ?? '');

  /// [amount] as text to edit, with every decimal it has and none it does
  /// not: 250 → "250", 12.5 → "12.5", OMR 7.125 → "7.125". Never rounds a
  /// stored amount to fewer places than it was saved with (up to
  /// [anyCurrencyDecimals]).
  static String forInput(double amount) {
    final fixed = ExactDecimal.fromNum(
      amount,
    ).toStringAsFixed(anyCurrencyDecimals);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// The currency's own minor units, for an amount pad that should only
  /// offer what the currency uses (JPY none, OMR three).
  static int padDecimals(String? currency) =>
      CurrencyFormatter.decimalDigitsFor(currency ?? '');
}
