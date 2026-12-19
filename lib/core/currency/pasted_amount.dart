import 'currency_formatter.dart';
import '../../l10n/l10n.dart';

/// What a paste into a money field holds, read before the separator rules
/// (a bank SMS, "Rs. 1,200.50", "OMR 7.125", "$12.50").
sealed class PastedAmount {
  const PastedAmount();

  /// Reads [text] pasted into a field in [currency]. Amounts count when a
  /// sign or code of the field's own currency stands next to them (₹, Rs.,
  /// INR in a rupee field; its sign or code otherwise), or when the text
  /// holds one plain number. Null when [text] is a plain number (digits,
  /// separators and spaces), which the separator rules read as before.
  static PastedAmount? read(String text, {required String? currency}) {
    if (!text.contains(_notNumber)) return null;
    final own = _ownMarks(currency);
    final mine = <PastedChoice>[];
    final others = <(String, String)>[];
    final plain = <String>[];
    for (final m in _number.allMatches(text)) {
      final before = text.substring(0, m.start);
      final after = text.substring(m.end);
      // Glued to letters ("XX1234", "A1"): a reference, not an amount.
      if (RegExp(r'[A-Za-z]$').hasMatch(before) ||
          RegExp(r'^[A-Za-z]').hasMatch(after)) {
        continue;
      }
      final mark = _markBefore(before) ?? _codeAfter(after);
      final digits = m[0]!.trim();
      if (mark == null) {
        plain.add(digits);
      } else if (own.contains(mark.toUpperCase())) {
        mine.add(PastedChoice(digits, _wordNear(before, after)));
      } else {
        others.add((mark, digits));
      }
    }
    if (mine.length == 1) return PastedOne(mine.single.digits);
    if (mine.length > 3) return const PastedTooMany();
    if (mine.length > 1) return PastedChoices(mine);
    if (others.isNotEmpty) {
      final (mark, digits) = others.first;
      return PastedOtherCurrency(
        _nameOf(mark),
        digits: digits,
        code: _codeOf(mark),
      );
    }
    if (plain.length == 1) return PastedOne(plain.single);
    if (plain.length > 1) return const PastedTooMany();
    return const PastedNothing();
  }

  static final RegExp _notNumber = RegExp(r'[^\d,.\s]');

  /// A number with its grouping and decimal marks ("1,200.50", "7.125").
  static final RegExp _number = RegExp(r'\d[\d,.]*\d|\d');

  /// A sign or code just before a number ("Rs. ", "₹", "USD ").
  static String? _markBefore(String before) {
    final m = RegExp(
      r'(Rs\.?|US\$|[A-Z]{3}|[^\sA-Za-z\d.,:;()\-])\s*$',
    ).firstMatch(before);
    final mark = m?[1];
    if (mark == null || !RegExp(r'^[A-Z]{3}$').hasMatch(mark)) return mark;
    return _codes.contains(mark) ? mark : null;
  }

  /// A code just after a number ("12.50 USD").
  static String? _codeAfter(String after) {
    final code = RegExp(r'^\s*([A-Z]{3})\b').firstMatch(after)?[1];
    return _codes.contains(code) ? code : null;
  }

  /// Currency codes a pasted text may carry (three capitals alone could be
  /// "UPI" or "ATM").
  static const Set<String> _codes = {
    'INR',
    'USD',
    'EUR',
    'GBP',
    'AED',
    'OMR',
    'SAR',
    'QAR',
    'KWD',
    'BHD',
    'JPY',
    'CNY',
    'SGD',
    'AUD',
    'CAD',
    'CHF',
    'NZD',
    'HKD',
    'MYR',
    'THB',
    'IDR',
    'PHP',
    'LKR',
    'NPR',
    'PKR',
    'BDT',
    'ZAR',
    'KRW',
    'TRY',
    'EGP',
  };

  /// The marks of [currency] itself, upper case.
  static Set<String> _ownMarks(String? currency) {
    final code = (currency == null || currency.isEmpty)
        ? 'INR'
        : currency.toUpperCase();
    return {
      code,
      CurrencyFormatter.resolveSymbol(code).toUpperCase(),
      if (code == 'INR') ...{'₹', 'RS', 'RS.'},
      if (code == 'OMR') 'ر.ع.',
    };
  }

  /// The SMS's own word for an amount: "debited", "balance", …
  static String? _wordNear(String before, String after) {
    final next = RegExp(r'^\s*([A-Za-z]+)').firstMatch(after)?[1];
    final prev = RegExp(
      r'([A-Za-z]+)[\s.:]*(?:Rs\.?|INR|[^\sA-Za-z\d.,])?\s*$',
    ).firstMatch(before)?[1];
    for (final word in [next, prev]) {
      final named = _words[word?.toLowerCase()];
      if (named != null) return named;
    }
    return null;
  }

  static const Map<String, String> _words = {
    'debited': 'debited',
    'credited': 'credited',
    'spent': 'spent',
    'paid': 'paid',
    'withdrawn': 'withdrawn',
    'sent': 'sent',
    'received': 'received',
    'refunded': 'refunded',
    'bal': 'balance',
    'balance': 'balance',
  };

  /// "dollars" for $, "USD" for a code.
  static String _nameOf(String mark) => switch (mark) {
    r'$' || r'US$' => L10n.current.coreCurrencyDollars,
    '€' => L10n.current.coreCurrencyEuros,
    '£' => L10n.current.coreCurrencyPounds,
    '¥' => L10n.current.coreCurrencyYen,
    '₹' || 'Rs' || 'Rs.' => L10n.current.coreCurrencyRupees,
    _ => mark.toUpperCase(),
  };

  /// The ISO code of [mark], or null for a sign it can't name ("#").
  static String? _codeOf(String mark) => switch (mark) {
    r'$' || r'US$' => 'USD',
    '€' => 'EUR',
    '£' => 'GBP',
    '¥' => 'JPY',
    '₹' || 'Rs' || 'Rs.' => 'INR',
    _ when _codes.contains(mark.toUpperCase()) => mark.toUpperCase(),
    _ => null,
  };
}

/// One amount: it goes straight in.
final class PastedOne extends PastedAmount {
  final String digits;
  const PastedOne(this.digits);
}

/// Two or three amounts (an SMS's debit and balance): offered, never
/// guessed.
final class PastedChoices extends PastedAmount {
  final List<PastedChoice> choices;
  const PastedChoices(this.choices);
}

/// One of [PastedChoices]: the number as pasted and the SMS's word for it.
final class PastedChoice {
  final String digits;
  final String? word;
  const PastedChoice(this.digits, this.word);
}

/// More than three amounts.
final class PastedTooMany extends PastedAmount {
  const PastedTooMany();
}

/// No amount in the text.
final class PastedNothing extends PastedAmount {
  const PastedNothing();
}

/// An amount in another currency ([name]: "dollars", "USD"), never put in
/// as this one. [digits] is the number as pasted ("12.50") and [code] the
/// currency's ISO code when the sign names one ("USD"), so it can be
/// converted.
final class PastedOtherCurrency extends PastedAmount {
  final String name;
  final String digits;
  final String? code;
  const PastedOtherCurrency(this.name, {this.digits = '', this.code});
}

/// An amount with a fraction in a currency with none (yen), rounded to
/// [digits] by the field's side: a spending up, a budget down.
final class PastedRounded extends PastedAmount {
  final String digits;
  const PastedRounded(this.digits);
}
