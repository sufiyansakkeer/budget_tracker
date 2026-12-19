import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/usecases/rank_descriptions_by_use_usecase.dart';
import 'package:monivo/features/outside/domain/typed_expense_parser.dart';

/// The typed reply's five rules (IMPLEMENT.md §3.2.6), the separators of
/// each currency and what is refused.
void main() {
  TypedParse inr(String text) =>
      TypedExpenseParser.parse(text, currency: 'INR');

  void amount(TypedParse p, double value, String words) {
    expect(p, isA<TypedAmount>(), reason: p.text);
    p as TypedAmount;
    expect(p.amount, value, reason: p.text);
    expect(p.words, words, reason: p.text);
  }

  group('rule 1: one number is the amount', () {
    test('amount, then what (the design’s replies)', () {
      amount(inr('90 chai and samosa'), 90, 'chai and samosa');
      amount(inr('120 lunch'), 120, 'lunch');
      amount(inr('60 parking'), 60, 'parking');
      amount(inr('700 dinner out'), 700, 'dinner out');
    });

    test('what, then the amount, and the amount alone', () {
      amount(inr('lunch 120'), 120, 'lunch');
      amount(inr('  Lunch   120  '), 120, 'Lunch');
      amount(inr('120'), 120, '');
      amount(inr('lunch - 120'), 120, 'lunch');
    });

    test('the budget’s own sign or code is read, not refused', () {
      amount(inr('₹120 lunch'), 120, 'lunch');
      amount(inr('₹ 120 lunch'), 120, 'lunch');
      amount(inr('Rs. 120 lunch'), 120, 'lunch');
      amount(inr('Rs 120 lunch'), 120, 'lunch');
      amount(inr('120 INR lunch'), 120, 'lunch');
      amount(
        TypedExpenseParser.parse(r'$5 coffee', currency: 'USD'),
        5,
        'coffee',
      );
    });

    test('₹ grouping: "1,200" and "1,20,000" are thousands, "." the '
        'decimal', () {
      amount(inr('1,200 rent share'), 1200, 'rent share');
      amount(inr('1,20,000 laptop'), 120000, 'laptop');
      amount(inr('1,200.50 groceries'), 1200.5, 'groceries');
      amount(inr('249.5 snacks'), 249.5, 'snacks');
      // A lone comma groups in a decimal-point currency.
      amount(inr('12,50 tea'), 1250, 'tea');
    });

    test('OMR takes 3 decimals; a fourth is refused', () {
      amount(
        TypedExpenseParser.parse('7.125 taxi', currency: 'OMR'),
        7.125,
        'taxi',
      );
      final p = TypedExpenseParser.parse('7.1255 taxi', currency: 'OMR');
      expect(p, isA<TypedTooPrecise>());
      expect((p as TypedTooPrecise).decimals, 3);
    });

    test('a comma-decimal currency reads "12,50" as 12.50', () {
      TypedParse eur(String t) => TypedExpenseParser.parse(t, currency: 'EUR');
      amount(eur('12,50 lunch'), 12.5, 'lunch');
      amount(eur('1.200,50 rent'), 1200.5, 'rent');
      amount(eur('1.200 rent'), 1200, 'rent');
      amount(eur('12.5 lunch'), 12.5, 'lunch');
    });

    test('more decimals than the currency has is refused, never rounded', () {
      expect(inr('120.505 lunch'), isA<TypedTooPrecise>());
      final yen = TypedExpenseParser.parse('120.5 ramen', currency: 'JPY');
      expect((yen as TypedTooPrecise).decimals, 0);
      amount(
        TypedExpenseParser.parse('1,200 ramen', currency: 'JPY'),
        1200,
        'ramen',
      );
    });

    test('a number glued to letters is part of the words', () {
      amount(inr('40 7up'), 40, '7up');
      amount(inr('2kg rice 90'), 90, '2kg rice');
    });
  });

  group('rule 2: no number saves nothing', () {
    test('words alone, nothing, or zero', () {
      expect(inr('lunch'), isA<TypedNoAmount>());
      expect(inr(''), isA<TypedNoAmount>());
      expect(inr('0 lunch'), isA<TypedNoAmount>());
      expect(inr('lunch').text, 'lunch');
    });
  });

  group('rule 3: another currency saves nothing and converts nothing', () {
    test(r'"$5 coffee" against a ₹ budget', () {
      final p = inr(r'$5 coffee');
      expect(p, isA<TypedOtherCurrency>());
      p as TypedOtherCurrency;
      expect(p.typed, r'$5');
      expect(p.code, 'USD');
      expect(p.digits, '5');
    });

    test('signs after the number, codes, and the longer dollar signs', () {
      expect((inr('5 € coffee') as TypedOtherCurrency).code, 'EUR');
      expect((inr('5€ coffee') as TypedOtherCurrency).typed, '5€');
      expect((inr('12 usd lunch') as TypedOtherCurrency).code, 'USD');
      expect((inr(r'A$12 lunch') as TypedOtherCurrency).code, 'AUD');
      expect((inr(r'US$12 lunch') as TypedOtherCurrency).code, 'USD');
      expect((inr('£3 tea') as TypedOtherCurrency).code, 'GBP');
      expect(
        (TypedExpenseParser.parse('₹120 lunch', currency: 'USD')
                as TypedOtherCurrency)
            .code,
        'INR',
      );
    });

    test('another currency wins over two numbers', () {
      expect(inr(r'2 coffees $5'), isA<TypedOtherCurrency>());
    });

    test(r'a "$" ending a word is not a sign', () {
      amount(inr(r'lunch$ 120'), 120, r'lunch$');
    });
  });

  group('rule 4: two numbers save nothing; Check gets a guess', () {
    test('"2 chai 40": ₹40 and "2 chai"', () {
      final p = inr('2 chai 40');
      expect(p, isA<TypedTwoNumbers>());
      p as TypedTwoNumbers;
      expect(p.amount, 40);
      expect(p.words, '2 chai');
    });

    test('the one with the budget’s sign is the guess', () {
      final p = inr('₹40 2 chai') as TypedTwoNumbers;
      expect(p.amount, 40);
      expect(p.words, '2 chai');
    });
  });

  group('rule 5: the words, matched without case', () {
    const food = ExpenseCategory(
      id: 'food',
      name: 'Food',
      icon: 'restaurant',
      colorHex: '#FF7043',
    );
    const travel = ExpenseCategory(
      id: 'travel',
      name: 'Travel',
      icon: 'flight',
      colorHex: '#42A5F5',
    );
    const grocery = ExpenseCategory(
      id: 'grocery',
      name: 'Grocery',
      icon: 'cart',
      colorHex: '#66BB6A',
    );
    const past = [
      PastDescription('Lunch', 'food'),
      PastDescription('Chai and samosa', 'food'),
      PastDescription('Auto to office', 'travel'),
    ];
    const ranked = [food, travel, grocery];

    TypedResolution resolve(String text) => TypedExpenseParser.resolve(
      inr(text) as TypedAmount,
      past: past,
      ranked: ranked,
    );

    test('"lunch" saves as the stored "Lunch" in its last category', () {
      final r = resolve('120 lunch') as TypedKnown;
      expect(r.title, 'Lunch');
      expect(r.categoryId, 'food');
      expect(
        (resolve('90 CHAI AND SAMOSA') as TypedKnown).title,
        'Chai and samosa',
      );
    });

    test('a new word asks once: the two most used, then Other', () {
      final r = resolve('60 parking') as TypedNewWord;
      expect(r.title, 'Parking');
      expect(r.choices.map((c) => c.name), ['Food', 'Travel']);
    });

    test('no words: the category is asked, with no title', () {
      final r = resolve('120') as TypedNewWord;
      expect(r.title, '');
      expect(r.choices, hasLength(2));
    });
  });
}
