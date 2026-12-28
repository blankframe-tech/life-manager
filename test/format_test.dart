import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/util/format.dart';

void main() {
  group('parseAmount', () {
    test('accepts grouped taka amounts and Bangla digits', () {
      for (final input in ['1,500', '1 500', '৳1500', '১৫০০', '  ৳ ১,৫০০  ']) {
        expect(parseAmount(input), 1500, reason: input);
      }
      expect(parseAmount('1,50,000'), 150000);
      expect(parseAmount('1,500,000'), 1500000);
      expect(parseAmount('৳ ১,৫০০.২৫'), 1500.25);
      expect(parseAmount('.50'), 0.5);
      expect(parseAmount('0'), 0);
    });

    test('rejects blanks, malformed groups and non-numeric input', () {
      for (final input in [
        '', '  ', '৳', '60,', '1,,500', '1,50', '1.5k', '1৳2', '1e3',
        'NaN', 'Infinity', '1.2.3', '9' * 400,
      ]) {
        expect(parseAmount(input), isNull, reason: input);
      }
    });
  });

  group('parseLeadingAmount', () {
    test('parses "k" shorthand', () {
      expect(parseLeadingAmount('Rent 10k (utilities 2k)'), 10000);
      expect(parseLeadingAmount('Loan 33k - 600 fee'), 33000);
      expect(parseLeadingAmount('Buying a powerbank 1.5k'), 1500);
    });

    test('parses plain 3+ digit numbers', () {
      expect(parseLeadingAmount('Sim 800 (family plan)'), 800);
      expect(parseLeadingAmount('Jane Doe 400'), 400);
    });

    test('returns null when no amount is present', () {
      expect(parseLeadingAmount('Fix guitars must.'), isNull);
      expect(parseLeadingAmount('Airtags'), isNull);
    });
  });

  group('money / moneyK', () {
    test('money formats with thousands separators and ৳', () {
      expect(money(40000), '৳40,000');
      expect(money(800), '৳800');
      expect(money(null), '');
    });

    test('moneyK compacts round thousands', () {
      expect(moneyK(33000), '৳33k');
      expect(moneyK(1500), '৳1.5k');
      expect(moneyK(400), '৳400');
    });
  });
}
