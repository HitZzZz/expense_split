/// A group of people sharing expenses (a trip, a flat, a dinner...).
class Group {
  final String id;
  final String name;
  final String joinCode;
  final String currency;
  final String createdBy;

  /// Signed-in app users who can see this group (used for access control).
  final List<String> memberIds;

  /// Everyone who can take part in expenses: app users AND guests
  /// (people without the app). Maps member id -> display name.
  final Map<String, String> members;

  const Group({
    required this.id,
    required this.name,
    required this.joinCode,
    required this.currency,
    required this.createdBy,
    required this.memberIds,
    required this.members,
  });

  factory Group.fromMap(String id, Map<String, dynamic> data) => Group(
        id: id,
        name: data['name'] as String? ?? 'Group',
        joinCode: data['joinCode'] as String? ?? '',
        currency: data['currency'] as String? ?? '₹',
        createdBy: data['createdBy'] as String? ?? '',
        memberIds: List<String>.from(data['memberIds'] as List? ?? const []),
        members: Map<String, String>.from(data['members'] as Map? ?? const {}),
      );

  String nameOf(String memberId) => members[memberId] ?? 'Unknown';

  bool isGuest(String memberId) => memberId.startsWith('guest_');
}
