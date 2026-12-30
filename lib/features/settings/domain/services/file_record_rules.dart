import '../../../../core/constants/app_copy.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/currency/money_math.dart';
import '../../../expenses/domain/validators/expense_validator.dart';
import '../../../loans/domain/entities/loan.dart';
import '../../../loans/domain/entities/loan_entry.dart';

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

  /// What is wrong with a file's loans, each as (field, message): a loan
  /// needs a known person and direction and exactly one original amount;
  /// each movement a known kind and an amount its currency allows; and what
  /// was repaid and let go can't pass the original amount. Empty for a file
  /// from before loans.
  static List<(String, String)> loans(Map<String, Object?> data) {
    final errors = <(String, String)>[];
    List<Object?> rows(String key) => (data[key] as List?) ?? const [];
    final people = {
      for (final p in rows('loanPeople'))
        if (p is Map) p['id'],
    };
    final currencies = <Object?, String>{};
    for (final (i, l) in rows('loans').indexed) {
      if (l is! Map ||
          l['currency'] is! String ||
          LoanDirection.fromKey(l['direction']) == null ||
          !people.contains(l['personId'])) {
        errors.add(('loans[$i]', 'Loan has missing or unknown details.'));
        continue;
      }
      currencies[l['id']] = l['currency'] as String;
    }
    final original = <Object?, int>{};
    final settled = <Object?, int>{};
    for (final (i, e) in rows('loanEntries').indexed) {
      final currency = e is Map ? currencies[e['loanId']] : null;
      final kind = e is Map ? LoanEntryKind.fromKey(e['kind']) : null;
      if (e is! Map || currency == null || kind == null) {
        errors.add(('loanEntries[$i]', 'Loan record points at no loan.'));
        continue;
      }
      if (amount(e['amount'], currency: currency) != null) {
        errors.add((
          'loanEntries[$i].amount',
          'Loan record has invalid amount: ${e['amount']}.',
        ));
        continue;
      }
      final units = MoneyMath.forCurrency(
        currency,
      ).toUnits((e['amount'] as num).toDouble());
      if (kind != LoanEntryKind.principal) {
        settled.update(e['loanId'], (u) => u + units, ifAbsent: () => units);
      } else if (original.containsKey(e['loanId'])) {
        errors.add(('loanEntries[$i]', 'Loan has two original amounts.'));
      } else {
        original[e['loanId']] = units;
      }
    }
    if (errors.isNotEmpty) return errors;
    for (final id in currencies.keys) {
      if (!original.containsKey(id)) {
        errors.add(('loans', 'Loan $id has no original amount.'));
      } else if ((settled[id] ?? 0) > original[id]!) {
        errors.add(('loans', 'Loan $id is repaid past its amount.'));
      }
    }
    return errors;
  }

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
