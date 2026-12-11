import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/pasted_amount.dart';

void main() {
  PastedAmount? read(String text, [String currency = 'INR']) =>
      PastedAmount.read(text, currency: currency);

  test('a plain number is left to the separator rules', () {
    expect(read('1,200.50'), isNull);
    expect(read('1 250'), isNull);
  });

  group('one amount goes straight in', () {
    for (final text in [
      '₹1,200.50',
      'Rs. 1,200.50',
      'Rs.1,200.50',
      'INR 1,200.50',
    ]) {
      test(text, () {
        final result = read(text);
        expect(result, isA<PastedOne>());
        expect((result! as PastedOne).digits, '1,200.50');
      });
    }

    test('the field’s own currency: OMR 7.125', () {
      final result = read('OMR 7.125', 'OMR');
      expect((result! as PastedOne).digits, '7.125');
    });

    test('a sentence with one plain amount', () {
      expect((read('Paid 250 for lunch')! as PastedOne).digits, '250');
    });

    test('an account number glued to letters is not an amount', () {
      final result = read('A/c XX1234 debited by Rs. 1,200.50');
      expect((result! as PastedOne).digits, '1,200.50');
    });
  });

  test('a bank SMS with the debit and the balance offers both, by the SMS’s '
      'words', () {
    final result = read(
      'Your A/c XX1234 is debited Rs. 1,200.50 on 05-12. Avl bal Rs. '
      '48,210.00',
    );
    expect(result, isA<PastedChoices>());
    final choices = (result! as PastedChoices).choices;
    expect([for (final c in choices) c.digits], ['1,200.50', '48,210.00']);
    expect([for (final c in choices) c.word], ['debited', 'balance']);
  });

  test('another currency is never put in as rupees', () {
    expect((read(r'$12.50')! as PastedOtherCurrency).name, 'dollars');
    expect((read('USD 12.50')! as PastedOtherCurrency).name, 'USD');
    expect((read('12.50 USD')! as PastedOtherCurrency).name, 'USD');
    // Rupees in an OMR field are another currency too.
    expect(read('Rs. 1,200', 'OMR'), isA<PastedOtherCurrency>());
  });

  test('another currency keeps its number and code, to be converted', () {
    final dollars = read(r'$1,212.50')! as PastedOtherCurrency;
    expect((dollars.digits, dollars.code), ('1,212.50', 'USD'));
    final euros = read('€9')! as PastedOtherCurrency;
    expect((euros.digits, euros.code), ('9', 'EUR'));
    expect((read('12.50 SGD')! as PastedOtherCurrency).code, 'SGD');
    expect((read('Rs. 1,200', 'OMR')! as PastedOtherCurrency).code, 'INR');
    // A sign it can't name has no code.
    expect((read('#500')! as PastedOtherCurrency).code, isNull);
  });

  test('no amount, or too many', () {
    expect(read('Paid to SWIGGY via UPI'), isA<PastedNothing>());
    expect(read('₹1 ₹2 ₹3 ₹4'), isA<PastedTooMany>());
  });
}
