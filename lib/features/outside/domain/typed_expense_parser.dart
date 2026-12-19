/// Reads a typed notification reply ("90 chai and samosa") into an
/// expense, or says why it won't save one. Nothing is ever guessed or
/// converted.
///
/// ```dart
/// final parse = TypedExpenseParser.parse('90 chai and samosa', currency: 'INR');
/// if (parse case TypedAmount()) {
///   final r = TypedExpenseParser.resolve(parse, past: past, ranked: ranked);
/// }
/// ```
///
/// The rules (IMPLEMENT.md §3.2.6, notification A's parser, which B's New
/// reuses):
/// 1. One number is the amount. The budget's currency decides the
///    separators (₹: "1,200" and "1,20,000" are thousands, "." is the
///    decimal; a comma-decimal currency reads "12,50" as 12.50) and the
///    decimals (2, or 3 for OMR, KWD, BHD; none for JPY).
/// 2. No number: nothing is saved ([TypedNoAmount]).
/// 3. Another currency's sign or code: nothing is saved, nothing is
///    converted ([TypedOtherCurrency]).
/// 4. Two numbers: nothing is saved; Check opens Quick add with the last
///    number and the other words ([TypedTwoNumbers]).
/// 5. The words matched to a past description without case
///    (`RankDescriptionsByUseUseCase.exact`) save as that description in its
///    last category ([TypedKnown]); a new word asks its category once, with
///    the two most used and Other ([TypedNewWord]).
library;

import '../../../core/currency/currency_formatter.dart';
import '../../expenses/domain/entities/expense_category.dart';
import '../../expenses/domain/usecases/rank_descriptions_by_use_usecase.dart';

/// What a typed reply holds.
sealed class TypedParse {
  /// The reply as typed, trimmed.
  final String text;
  const TypedParse(this.text);
}

/// One amount in the budget's currency, and the words around it ("" when
/// there are none).
final class TypedAmount extends TypedParse {
  final double amount;
  final String words;
  const TypedAmount(super.text, {required this.amount, required this.words});
}

/// No number at all ("lunch").
final class TypedNoAmount extends TypedParse {
  const TypedNoAmount(super.text);
}

/// An amount in another currency ("$5 coffee" against a ₹ budget).
final class TypedOtherCurrency extends TypedParse {
  /// The amount with its sign, as typed ("$5").
  final String typed;

  /// The ISO code of that sign ("USD").
  final String code;

  /// The number as typed ("5"), for the converter.
  final String digits;

  const TypedOtherCurrency(
    super.text, {
    required this.typed,
    required this.code,
    required this.digits,
  });
}

/// More than one number ("2 chai 40"). [amount] is the last one and
/// [words] the rest, for Check to fill Quick add with.
final class TypedTwoNumbers extends TypedParse {
  final double? amount;
  final String words;
  const TypedTwoNumbers(super.text, {this.amount, required this.words});
}

/// An amount with more decimals than the currency has ("120.505" in ₹).
final class TypedTooPrecise extends TypedParse {
  final int decimals;
  const TypedTooPrecise(super.text, {required this.decimals});
}

/// Where a [TypedAmount] goes.
sealed class TypedResolution {
  const TypedResolution();
}

/// The words are a description used before: saved as [title] (its stored
/// wording) in [categoryId].
final class TypedKnown extends TypedResolution {
  final String title;
  final String categoryId;
  const TypedKnown(this.title, this.categoryId);
}

/// A word never seen (or none): its category is asked once, from
/// [choices] (the two most used) and Other. [title] is the words with a
/// capital first letter ("Parking"), "" when there were none.
final class TypedNewWord extends TypedResolution {
  final String title;
  final List<ExpenseCategory> choices;
  const TypedNewWord(this.title, this.choices);
}

abstract final class TypedExpenseParser {
  /// Currencies whose decimal mark is a comma ("12,50"). Of the app's
  /// currencies only the euro; every other one uses a point.
  static const Set<String> commaDecimal = {'EUR'};

  /// How many categories a new word is offered (then Other).
  static const int choices = 2;

  /// Reads [text] typed against a budget in [currency].
  static TypedParse parse(String text, {required String currency}) {
    final typed = text.trim();
    final own = currency.toUpperCase();
    final numbers = <_Number>[];
    for (final m in _number.allMatches(typed)) {
      final before = typed.substring(0, m.start);
      final after = typed.substring(m.end);
      // Glued to letters ("7up", "2kg"): part of the words, not an amount.
      if (_letterEnd.hasMatch(before) || _letterStart.hasMatch(after)) {
        continue;
      }
      final markBefore = _markAt(before, end: true);
      final markAfter = _markAt(after, end: false);
      numbers.add(_Number(m.start, m.end, m[0]!, markBefore, markAfter));
    }
    if (numbers.isEmpty) return TypedNoAmount(typed);

    // Rule 3 before rule 4: another currency is never read as this one.
    for (final n in numbers) {
      for (final mark in [n.before, n.after]) {
        if (mark == null || mark.code == own) continue;
        final sign = mark.text;
        final shown = mark.isBefore
            ? '$sign${mark.gap}${n.raw}'
            : '${n.raw}${mark.gap}$sign';
        return TypedOtherCurrency(
          typed,
          typed: shown,
          code: mark.code,
          digits: n.raw,
        );
      }
    }

    if (numbers.length > 1) {
      // Check's guess: the one with this currency's sign, else the last.
      final pick = numbers.firstWhere(
        (n) => n.before != null || n.after != null,
        orElse: () => numbers.last,
      );
      final value = _read(pick.raw, own);
      return TypedTwoNumbers(
        typed,
        amount: value is double && value > 0 ? value : null,
        words: _without(typed, pick),
      );
    }

    final n = numbers.single;
    final value = _read(n.raw, own);
    if (value is int) return TypedTooPrecise(typed, decimals: value);
    if (value is! double || value <= 0) return TypedNoAmount(typed);
    return TypedAmount(typed, amount: value, words: _without(typed, n));
  }

  /// Where [parsed] goes: a past description it spells (any case), or its
  /// category asked from [ranked]'s first [choices] (most used first).
  static TypedResolution resolve(
    TypedAmount parsed, {
    required List<PastDescription> past,
    required List<ExpenseCategory> ranked,
  }) {
    final known = RankDescriptionsByUseUseCase.exact(past, parsed.words);
    if (known != null) return TypedKnown(known.text, known.categoryId);
    final words = parsed.words.trim();
    final title = words.isEmpty
        ? ''
        : '${words[0].toUpperCase()}${words.substring(1)}';
    return TypedNewWord(title, ranked.take(choices).toList());
  }

  /// A number with grouping or decimal marks ("1,20,000", "12,50").
  static final RegExp _number = RegExp(r'\d[\d,.]*\d|\d');
  static final RegExp _letterEnd = RegExp(r'\p{L}$', unicode: true);
  static final RegExp _letterStart = RegExp(r'^\p{L}', unicode: true);

  /// Signs and codes, longest first so "US$" isn't read as "$".
  static const List<(String, String)> _signs = [
    (r'US$', 'USD'),
    (r'AU$', 'AUD'),
    (r'CA$', 'CAD'),
    (r'SG$', 'SGD'),
    (r'A$', 'AUD'),
    (r'C$', 'CAD'),
    (r'S$', 'SGD'),
    ('Rs.', 'INR'),
    ('ر.ع.', 'OMR'),
    (r'$', 'USD'),
    ('€', 'EUR'),
    ('£', 'GBP'),
    ('¥', 'JPY'),
    ('₹', 'INR'),
    ('⃃', 'AED'),
    ('⃄', 'OMR'),
  ];

  /// Three-letter codes read next to a number (three letters alone could
  /// be a word, so only these).
  static const Set<String> _codes = {
    'INR', 'USD', 'EUR', 'GBP', 'AED', 'OMR', 'SAR', 'QAR', 'KWD', 'BHD', //
    'JPY', 'CNY', 'SGD', 'AUD', 'CAD', 'CHF', 'NZD', 'HKD', 'MYR', 'THB',
    'LKR', 'NPR', 'PKR', 'BDT', 'ZAR', 'TRY', 'EGP',
  };

  /// The sign or code right before ([end]) or right after a number, with
  /// the spaces between.
  static _Mark? _markAt(String side, {required bool end}) {
    final m = end
        ? RegExp(r'(\S+)(\s*)$').firstMatch(side)
        : RegExp(r'^(\s*)(\S+)').firstMatch(side);
    if (m == null) return null;
    final token = end ? m[1]! : m[2]!;
    final gap = end ? m[2]! : m[1]!;
    // A sign next to the number ("$5", "5 €"), never one ending a word
    // ("lunch$5").
    for (final (sign, code) in _signs) {
      if (end) {
        if (!token.endsWith(sign)) continue;
        final rest = token.substring(0, token.length - sign.length);
        if (_letterEnd.hasMatch(rest)) continue;
      } else {
        if (!token.startsWith(sign)) continue;
        final rest = token.substring(sign.length);
        if (_letterStart.hasMatch(rest)) continue;
      }
      return _Mark(sign, code, gap, isBefore: end);
    }
    final word = token.replaceAll(RegExp(r'[.,:;]+$'), '');
    if (word.toLowerCase() == 'rs') {
      return _Mark(word, 'INR', gap, isBefore: end);
    }
    final upper = word.toUpperCase();
    if (word.length == 3 && _codes.contains(upper)) {
      return _Mark(word, upper, gap, isBefore: end);
    }
    return null;
  }

  /// [raw] as an amount in [currency]: a double, or an int (the currency's
  /// decimals) when it has more decimals than that, or null when it isn't
  /// a number.
  static Object? _read(String raw, String currency) {
    final decimals = CurrencyFormatter.decimalDigitsFor(currency);
    final commaIsPoint = commaDecimal.contains(currency);
    final commas = ','.allMatches(raw).length;
    final points = '.'.allMatches(raw).length;
    String digits;
    if (commas > 0 && points > 0) {
      // Both: the last one is the decimal mark.
      final point = raw.lastIndexOf('.') > raw.lastIndexOf(',') ? '.' : ',';
      final group = point == '.' ? ',' : '.';
      if (point.allMatches(raw).length > 1) return null;
      digits = raw.replaceAll(group, '').replaceAll(point, '.');
    } else if (commas + points > 1) {
      // One mark, more than once: it groups thousands ("1,20,000").
      digits = raw.replaceAll(RegExp('[,.]'), '');
    } else if (commas == 1) {
      digits = commaIsPoint
          ? raw.replaceAll(',', '.')
          : raw.replaceAll(',', '');
    } else if (points == 1) {
      final after = raw.length - raw.indexOf('.') - 1;
      // In a comma-decimal currency "1.200" groups; "12.5" is still 12.5.
      digits = commaIsPoint && after == 3 ? raw.replaceAll('.', '') : raw;
    } else {
      digits = raw;
    }
    final value = double.tryParse(digits);
    if (value == null || !value.isFinite) return null;
    final point = digits.indexOf('.');
    final places = point < 0 ? 0 : digits.length - point - 1;
    if (places > decimals) return decimals;
    return value;
  }

  /// [text] without [n] and its own sign: the words.
  static String _without(String text, _Number n) {
    var start = n.start;
    var end = n.end;
    final before = n.before;
    final after = n.after;
    if (before != null) start -= before.text.length + before.gap.length;
    if (after != null) end += after.gap.length + after.text.length;
    final rest = '${text.substring(0, start)} ${text.substring(end)}';
    return rest
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^[-–:,@·]+\s*|\s*[-–:,@·]+$'), '')
        .trim();
  }
}

class _Number {
  final int start;
  final int end;
  final String raw;
  final _Mark? before;
  final _Mark? after;
  const _Number(this.start, this.end, this.raw, this.before, this.after);
}

class _Mark {
  /// As typed ("$", "Rs", "usd").
  final String text;
  final String code;

  /// The spaces between it and the number.
  final String gap;
  final bool isBefore;
  const _Mark(this.text, this.code, this.gap, {required this.isBefore});
}
