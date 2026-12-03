import 'package:expense_split/logic/balances.dart';
import 'package:expense_split/logic/money.dart';
import 'package:expense_split/models/expense.dart';
import 'package:flutter_test/flutter_test.dart';

Expense exp(String paidBy, int amount, Map<String, int> shares) =>
    Expense(id: 'x', title: 't', amount: amount, paidBy: paidBy, shares: shares);

void main() {
  test('equal split distributes leftover paise', () {
    final s = splitEqually(1000, ['a', 'b', 'c']);
    expect(s, {'a': 334, 'b': 333, 'c': 333});
    expect(s.values.reduce((x, y) => x + y), 1000);
  });

  test('net balances and settle up', () {
    // A pays 300 for A,B,C; B pays 90 for B,C.
    final net = computeNet([
      exp('a', 30000, splitEqually(30000, ['a', 'b', 'c'])),
      exp('b', 9000, splitEqually(9000, ['b', 'c'])),
    ]);
    expect(net, {'a': 20000, 'b': -5500, 'c': -14500});
    final t = settleUp(net);
    expect(t.length, 2);
    // Applying the transfers zeroes everyone.
    final after = Map.of(net);
    for (final x in t) {
      after[x.from] = after[x.from]! + x.amount;
      after[x.to] = after[x.to]! - x.amount;
    }
    expect(after.values.every((v) => v == 0), isTrue);
  });

  test('recorded payment clears debt', () {
    final net = computeNet([
      exp('a', 1000, {'a': 500, 'b': 500}),
      const Expense(
          id: 'p',
          title: 'Payment',
          amount: 500,
          paidBy: 'b',
          shares: {'a': 500},
          isSettlement: true),
    ]);
    expect(settleUp(net), isEmpty);
  });

  test('money parse and format', () {
    expect(parseMoney('12'), 1200);
    expect(parseMoney('12.5'), 1250);
    expect(parseMoney('1,200.75'), 120075);
    expect(parseMoney('abc'), isNull);
    expect(parseMoney('0'), isNull);
    expect(formatMoney(123456789, '₹'), '₹1,234,567.89');
    expect(formatMoney(-50, '\$'), '-\$0.50');
  });
}
