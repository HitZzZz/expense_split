import 'package:expense_split/logic/categories.dart';
import 'package:expense_split/logic/phone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes Indian numbers', () {
    expect(normalizePhone('+91', '98765 43210'), '+919876543210');
    expect(normalizePhone('+91', '09876543210'), '+919876543210');
    expect(normalizePhone('+91', '919876543210'), '+919876543210');
    expect(normalizePhone('91', '9876543210'), '+919876543210');
  });

  test('rejects invalid numbers', () {
    expect(normalizePhone('+91', '12345'), isNull);
    expect(normalizePhone('+91', '1234567890'), isNull); // must start 6-9
    expect(normalizePhone('+91', ''), isNull);
  });

  test('other countries', () {
    expect(normalizePhone('+1', '650-555-1234'), '+16505551234');
  });

  test('pretty print', () {
    expect(prettyPhone('+919876543210'), '+91 98765 43210');
    expect(prettyPhone('+16505551234'), '+16505551234');
  });

  test('category guessing', () {
    expect(guessCategory('Uber to airport'), 'travel');
    expect(guessCategory('Dinner at Toit'), 'food');
    expect(guessCategory('June rent'), 'home');
    expect(guessCategory('xyz'), isNull);
  });
}
