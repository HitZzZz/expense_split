import '../models/expense.dart';

/// A suggested payment that settles debts: [from] pays [to] [amount].
class Transfer {
  final String from;
  final String to;
  final int amount;
  const Transfer(this.from, this.to, this.amount);

  @override
  String toString() => '$from -> $to: $amount';
}

/// Net balance per member: positive = is owed money, negative = owes money.
Map<String, int> computeNet(Iterable<Expense> expenses,
    {Iterable<String> members = const []}) {
  final net = <String, int>{for (final m in members) m: 0};
  for (final e in expenses) {
    net[e.paidBy] = (net[e.paidBy] ?? 0) + e.amount;
    e.shares.forEach((member, share) {
      net[member] = (net[member] ?? 0) - share;
    });
  }
  return net;
}

/// Turns net balances into a short list of payments that settles everyone.
/// Greedy: repeatedly match the biggest debtor with the biggest creditor,
/// which gives at most (n - 1) transfers.
List<Transfer> settleUp(Map<String, int> net) {
  final debtors = <MapEntry<String, int>>[];
  final creditors = <MapEntry<String, int>>[];
  net.forEach((m, v) {
    if (v < 0) debtors.add(MapEntry(m, -v));
    if (v > 0) creditors.add(MapEntry(m, v));
  });
  debtors.sort((a, b) => b.value.compareTo(a.value));
  creditors.sort((a, b) => b.value.compareTo(a.value));

  final result = <Transfer>[];
  var i = 0, j = 0;
  final owe = debtors.map((e) => e.value).toList();
  final get = creditors.map((e) => e.value).toList();
  while (i < debtors.length && j < creditors.length) {
    final pay = owe[i] < get[j] ? owe[i] : get[j];
    if (pay > 0) result.add(Transfer(debtors[i].key, creditors[j].key, pay));
    owe[i] -= pay;
    get[j] -= pay;
    if (owe[i] == 0) i++;
    if (get[j] == 0) j++;
  }
  return result;
}

/// Splits [total] minor units equally between [memberIds]. Leftover
/// paise/cents go one each to the first members, so shares always add up.
Map<String, int> splitEqually(int total, List<String> memberIds) {
  if (memberIds.isEmpty) return {};
  final base = total ~/ memberIds.length;
  var rest = total - base * memberIds.length;
  final shares = <String, int>{};
  for (final m in memberIds) {
    shares[m] = base + (rest > 0 ? 1 : 0);
    if (rest > 0) rest--;
  }
  return shares;
}
