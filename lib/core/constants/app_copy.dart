import '../currency/money_math.dart';
import '../../l10n/l10n.dart';

/// Words the app uses on more than one screen, so a figure or a state is
/// always called the same thing (UX-092). Sentence case throughout.
abstract final class AppTerms {
  /// The money a budget has left: budget amount minus what was spent.
  static String get remainingBudget => L10n.current.termsRemainingBudget;

  /// A budget whose period hasn't begun.
  static String get notStarted => L10n.current.termsNotStarted;

  /// Making a budget the one Home, quick add and Reports use.
  static String get makeActive => L10n.current.termsMakeActive;

  /// A domain label shown in sentence case: "This Week" → "This week".
  /// Domain enums keep their own labels; screens show them through this.
  static String sentenceCase(String label) => label.isEmpty
      ? label
      : label[0].toUpperCase() + label.substring(1).toLowerCase();
}

/// Field errors, worded the same way on every form: what to do, as a
/// sentence ending with a full stop.
abstract final class ValidationCopy {
  static AppLocalizations get _t => L10n.current;

  static String get amountEmpty => _t.validationAmountEmpty;
  static String get amountInvalid => _t.validationAmountInvalid;
  static String get amountNotPositive => _t.validationAmountNotPositive;

  /// "Enter an amount less than 1,000,000,000,000."
  static String get amountTooLarge =>
      _t.validationAmountTooLarge(MoneyMath.maxAmountLabel);

  /// "Use up to 2 decimal places."
  static String tooManyDecimals(int allowed) =>
      _t.validationTooManyDecimals(allowed);

  /// "Yen has no decimals." for a currency without minor units.
  static String noDecimals(String currency) =>
      _t.validationNoDecimals(currency);

  /// "Yen has no decimals, so it’s ¥1,501." after a pasted amount with
  /// sen was rounded.
  static String pastedWhole(String currency, String figure) =>
      _t.validationPastedWhole(currency, figure);

  /// A paste with no amount in it.
  static String get pastedNothing => _t.validationPastedNothing;

  /// A paste with more than three amounts in it.
  static String get pastedTooMany => _t.validationPastedTooMany;

  /// "That’s in dollars. Type it in ₹." for an amount in another currency.
  static String pastedOtherCurrency(String name, String own) =>
      _t.validationPastedOtherCurrency(name, own);

  /// "That’s in dollars. Type it in ₹, or" before the "convert it" link.
  static String pastedOtherCurrencyOr(String name, String own) =>
      _t.validationPastedOtherCurrencyOr(name, own);

  /// The link that converts a pasted amount in another currency.
  static String get convertIt => _t.validationConvertIt;

  /// "Convert 12.50 dollars", what a screen reader says for [convertIt].
  static String convertItLabel(String digits, String name) =>
      _t.validationConvertItLabel(digits, name);

  static String get budgetNameEmpty => _t.validationBudgetNameEmpty;
  static String get billNameEmpty => _t.validationBillNameEmpty;

  /// "Keep the name under 100 characters."
  static String nameTooLong(int max) => _t.validationNameTooLong(max);

  /// "Keep the note under 500 characters."
  static String noteTooLong(int max) => _t.validationNoteTooLong(max);

  static String get endBeforeStart => _t.validationEndBeforeStart;
  static String get categoryMissing => _t.validationCategoryMissing;
  static String get dateMissing => _t.validationDateMissing;
  static String get dateInFuture => _t.validationDateInFuture;
}
