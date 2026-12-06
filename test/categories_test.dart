import 'package:expense_split/logic/categories.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('category guessing', () {
    expect(guessCategory('Uber to airport'), 'travel');
    expect(guessCategory('Dinner at Toit'), 'food');
    expect(guessCategory('June rent'), 'home');
    expect(guessCategory('xyz'), isNull);
  });
}
