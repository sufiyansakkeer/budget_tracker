import '../../../../core/constants/app_copy.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/currency/money_math.dart';
import '../../../expenses/domain/validators/expense_validator.dart';

/// The rules the app's forms apply, for records read from a file (CSV or
/// JSON import, restore): a file may hold only what the app itself could
/// have saved. Each rule returns null when the value passes, otherwise the
/// reason.
abstract final class FileRecordRules {
  /// An expense, bill or payment amount: finite, above zero, below
  /// [MoneyMath.maxAmount], and no finer than [currency]'s unit (OMR
  /// 0.001, INR 0.01). Without a currency it may have as many decimals as
  /// any currency takes.
  static String? amount(Object? amount, {String? currency}) {
    final value = amount is num ? amount.toDouble() : null;
    return ExpenseValidator.validateAmountValue(value) ??
        _decimals(value!, currency);
  }

  /// A budget's amount: zero or more, finite, below [MoneyMath.maxAmount].
  static String? budgetAmount(Object? amount) {
    final value = amount is num ? amount.toDouble() : null;
    if (value == null || !value.isFinite || value < 0) {
      return ValidationCopy.amountInvalid;
    }
    if (!MoneyMath.isWithinLimit(value)) return ValidationCopy.amountTooLarge;
    return null;
  }

  /// A spending date no later than tomorrow: the forms refuse future
  /// dates, and the one day of slack covers a file written in a time zone
  /// ahead of this device.
  static String? date(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final tomorrow = DateTime(
      reference.year,
      reference.month,
      reference.day + 1,
    );
    final day = DateTime(date.year, date.month, date.day);
    return day.isAfter(tomorrow) ? ValidationCopy.dateInFuture : null;
  }

  /// A period that ends on or after the day it starts.
  static String? period(DateTime start, DateTime end) =>
      end.isBefore(start) ? 'It ends before it starts.' : null;

  static String? _decimals(double value, String? currency) {
    // The precision amounts are stored at, not typed at: a file written
    // before schema 12 can hold yen with sen, which the import then moves
    // to whole yen ([AppDatabase.moveToWholeUnits]).
    final allowed = currency == null
        ? MoneyInput.anyCurrencyDecimals
        : MoneyMath.forCurrency(currency).digits;
    // Dart writes a double in its shortest exact form. Below 0.000001 that
    // form uses an exponent (1e-7), which is finer than any currency.
    final text = value.toString();
    if (text.contains('e')) return ValidationCopy.tooManyDecimals(allowed);
    final point = text.indexOf('.');
    final places = point == -1 ? 0 : text.length - point - 1;
    return places > allowed ? ValidationCopy.tooManyDecimals(allowed) : null;
  }
}
