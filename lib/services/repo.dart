import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/expense.dart';
import '../models/group.dart';

/// All reads/writes to Cloud Firestore. Every screen listens to streams from
/// here, so a change made on one phone shows up on the others instantly.
///
/// Data layout:
///   joinCodes/{CODE}              -> { groupId }
///   groups/{groupId}              -> Group
///   groups/{groupId}/expenses/{id} -> Expense
class Repo {
  Repo._();
  static final instance = Repo._();

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get uid => _auth.currentUser!.uid;
  String get myName => _auth.currentUser?.displayName ?? 'Me';

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('groups');
  CollectionReference<Map<String, dynamic>> _expenses(String groupId) =>
      _groups.doc(groupId).collection('expenses');

  // ---------- groups ----------

  Stream<List<Group>> myGroups() => _groups
      .where('memberIds', arrayContains: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => Group.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));

  Stream<Group?> group(String groupId) => _groups.doc(groupId).snapshots().map(
      (d) => d.exists ? Group.fromMap(d.id, d.data()!) : null);

  /// Creates a group and a unique 6-character join code for it.
  Future<String> createGroup(String name, String currency) async {
    final groupRef = _groups.doc();
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = _randomCode();
      final codeRef = _db.collection('joinCodes').doc(code);
      final created = await _db.runTransaction<bool>((tx) async {
        if ((await tx.get(codeRef)).exists) return false;
        tx.set(codeRef, {'groupId': groupRef.id, 'createdBy': uid});
        tx.set(groupRef, {
          'name': name,
          'currency': currency,
          'joinCode': code,
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
          'memberIds': [uid],
          'members': {uid: myName},
        });
        return true;
      });
      if (created) return groupRef.id;
    }
    throw Exception('Could not create a unique join code, try again.');
  }

  /// Joins the group that owns [code]. Returns the group id.
  Future<String> joinGroup(String code) async {
    final snap = await _db
        .collection('joinCodes')
        .doc(code.trim().toUpperCase())
        .get();
    if (!snap.exists) throw Exception('No group found for code "$code".');
    final groupId = snap.data()!['groupId'] as String;
    await _groups.doc(groupId).update({
      'memberIds': FieldValue.arrayUnion([uid]),
      'members.$uid': myName,
    });
    return groupId;
  }

  /// Adds someone who does not use the app, so they can still be in splits.
  Future<void> addGuest(String groupId, String name) {
    final id = 'guest_${_randomCode(8)}';
    return _groups.doc(groupId).update({'members.$id': name});
  }

  Future<void> renameGroup(String groupId, String name) =>
      _groups.doc(groupId).update({'name': name});

  // ---------- auth: mobile number + password (free) ----------
  //
  // Firebase Email/Password sign-in is free, so each mobile number is turned
  // into a login id like "919876543210@phone.expensesplit.app". Firebase
  // allows only one account per login id, which makes numbers unique.

  static const _loginDomain = 'phone.expensesplit.app';

  static String loginIdFor(String e164) =>
      '${e164.replaceAll('+', '')}@$_loginDomain';

  /// My verified-at-signup number in E.164 form, e.g. "+919876543210".
  String? get myPhone {
    final user = _auth.currentUser;
    if (user == null) return null;
    if ((user.phoneNumber ?? '').isNotEmpty) return user.phoneNumber;
    final email = user.email ?? '';
    return email.endsWith('@$_loginDomain')
        ? '+${email.split('@').first}'
        : null;
  }

  /// Creates a new account. Throws [PhoneTakenException] if the number is
  /// already registered.
  Future<void> register(String phone, String password, String name) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: loginIdFor(phone), password: password);
      await cred.user!.updateDisplayName(name);
      await _db
          .collection('phones')
          .doc(phone)
          .set({'uid': cred.user!.uid, 'name': name});
      await cred.user!.reload();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') throw PhoneTakenException();
      rethrow;
    }
  }

  Future<void> signIn(String phone, String password) =>
      _auth.signInWithEmailAndPassword(
          email: loginIdFor(phone), password: password);

  Future<void> signOut() => _auth.signOut();

  /// Updates my display name everywhere: auth profile, my phone-number
  /// registration and each of my groups.
  ///
  /// phones/{number} is keyed by the verified number, so each number can
  /// belong to only one account (also enforced in firestore.rules).
  Future<void> setMyName(String name) async {
    await _auth.currentUser!.updateDisplayName(name);
    final batch = _db.batch();
    final phone = myPhone;
    if (phone != null && phone.isNotEmpty) {
      batch.set(_db.collection('phones').doc(phone), {'uid': uid, 'name': name},
          SetOptions(merge: true));
    }
    final groups = await _groups.where('memberIds', arrayContains: uid).get();
    for (final g in groups.docs) {
      batch.update(g.reference, {'members.$uid': name});
    }
    await batch.commit();
    await _auth.currentUser!.reload();
  }

  /// Adds a registered user to a group by their mobile number.
  /// Returns their name.
  Future<String> addMemberByPhone(String groupId, String phone) async {
    final snap = await _db.collection('phones').doc(phone).get();
    if (!snap.exists) {
      throw Exception('No one has registered with this number yet. Ask them '
          'to install the app, or add them as a member without the app.');
    }
    final memberUid = snap.data()!['uid'] as String;
    final name = snap.data()!['name'] as String? ?? phone;
    await _groups.doc(groupId).update({
      'memberIds': FieldValue.arrayUnion([memberUid]),
      'members.$memberUid': name,
    });
    return name;
  }

  // ---------- expenses ----------

  Stream<List<Expense>> expenses(String groupId) => _expenses(groupId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Expense.fromMap(d.id, d.data())).toList());

  Future<void> saveExpense(String groupId, Expense e) {
    final data = e.toMap();
    if (e.id.isEmpty) {
      data['createdBy'] = uid;
      data['createdAt'] = FieldValue.serverTimestamp();
      return _expenses(groupId).add(data);
    }
    data.remove('createdBy');
    data['updatedAt'] = FieldValue.serverTimestamp();
    return _expenses(groupId).doc(e.id).update(data);
  }

  Future<void> deleteExpense(String groupId, String expenseId) =>
      _expenses(groupId).doc(expenseId).delete();

  /// Records that [from] paid [to] back [amount].
  Future<void> recordPayment(
          String groupId, String from, String to, int amount) =>
      saveExpense(
        groupId,
        Expense(
          id: '',
          title: 'Payment',
          amount: amount,
          paidBy: from,
          shares: {to: amount},
          isSettlement: true,
        ),
      );

  // No 0/O/1/I so codes are easy to read out loud.
  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final _rng = Random.secure();
  String _randomCode([int length = 6]) => List.generate(
      length, (_) => _alphabet[_rng.nextInt(_alphabet.length)]).join();
}

class PhoneTakenException implements Exception {
  @override
  String toString() => 'This mobile number is already registered. '
      'Please sign in instead.';
}
