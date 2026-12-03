/// One expense (or a settle-up payment) inside a group.
///
/// Amounts are stored as integer minor units (paise/cents) to avoid
/// floating point rounding errors.
class Expense {
  final String id;
  final String title;
  final int amount;
  final String paidBy;

  /// How much each member owes for this expense. Values sum to [amount].
  final Map<String, int> shares;

  /// True when this records a payment between two members ("A paid B").
  /// For a payment, [paidBy] is the payer and [shares] holds the receiver.
  final bool isSettlement;

  /// Category id, see logic/categories.dart.
  final String category;

  final DateTime? createdAt;
  final String createdBy;

  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.paidBy,
    required this.shares,
    this.isSettlement = false,
    this.category = 'other',
    this.createdAt,
    this.createdBy = '',
  });

  factory Expense.fromMap(String id, Map<String, dynamic> data) {
    final ts = data['createdAt'];
    return Expense(
      id: id,
      title: data['title'] as String? ?? '',
      amount: (data['amount'] as num? ?? 0).toInt(),
      paidBy: data['paidBy'] as String? ?? '',
      shares: (data['shares'] as Map? ?? const {})
          .map((k, v) => MapEntry(k as String, (v as num).toInt())),
      isSettlement: data['isSettlement'] as bool? ?? false,
      category: data['category'] as String? ?? 'other',
      // Firestore Timestamp has toDate(); null while a local write is pending.
      createdAt: ts == null ? null : (ts as dynamic).toDate() as DateTime,
      createdBy: data['createdBy'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'amount': amount,
        'paidBy': paidBy,
        'shares': shares,
        'isSettlement': isSettlement,
        'category': category,
        'createdBy': createdBy,
      };
}
