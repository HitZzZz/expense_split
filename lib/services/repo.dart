import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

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

  // ---------- auth: Google Sign-In (free) ----------
  //
  // emails/{email} -> { uid, name } lets friends add you to a group by your
  // Gmail address. Firebase allows one account per Google account.

  /// My Google account email, lower-case.
  String? get myEmail => _auth.currentUser?.email?.toLowerCase();

  final _google = GoogleSignIn(scopes: ['email']);

  /// Opens the Google account picker and signs in. Returns false if the user
  /// closed the picker.
  ///
  /// Android/iOS use the phone's own account picker (google_sign_in), so no
  /// browser opens. Web uses a Firebase popup.
  Future<bool> signInWithGoogle() async {
    try {
      final UserCredential cred;
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..setCustomParameters({'prompt': 'select_account'});
        cred = await _auth.signInWithPopup(provider);
      } else {
        final account = await _google.signIn();
        if (account == null) return false; // picker closed
        final tokens = await account.authentication;
        cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(
            idToken: tokens.idToken, accessToken: tokens.accessToken));
      }
      final user = cred.user!;
      await _saveProfile(user.uid, user.email, user.displayName);
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'web-context-canceled' ||
          e.code == 'popup-closed-by-user' ||
          e.code == 'canceled' ||
          e.code == 'cancelled-popup-request') {
        return false;
      }
      rethrow;
    }
  }

  Future<void> _saveProfile(String uid, String? email, String? name) async {
    if (email == null || email.isEmpty) return;
    await _db.collection('emails').doc(email.toLowerCase()).set(
        {'uid': uid, if ((name ?? '').isNotEmpty) 'name': name},
        SetOptions(merge: true));
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await _google.signOut(); // so the account picker shows next time
      } catch (_) {}
    }
    await _auth.signOut();
  }

  /// Updates my display name everywhere: auth profile, my email record and
  /// each of my groups.
  Future<void> setMyName(String name) async {
    await _auth.currentUser!.updateDisplayName(name);
    final batch = _db.batch();
    final email = myEmail;
    if (email != null && email.isNotEmpty) {
      batch.set(_db.collection('emails').doc(email), {'uid': uid, 'name': name},
          SetOptions(merge: true));
    }
    final groups = await _groups.where('memberIds', arrayContains: uid).get();
    for (final g in groups.docs) {
      batch.update(g.reference, {'members.$uid': name});
    }
    await batch.commit();
    await _auth.currentUser!.reload();
  }

  /// Adds a Hisaab user to a group by their Google email. Returns their name.
  Future<String> addMemberByEmail(String groupId, String email) async {
    final key = email.trim().toLowerCase();
    final snap = await _db.collection('emails').doc(key).get();
    if (!snap.exists) {
      throw Exception('No one has signed in to Hisaab with this email yet. '
          'Ask them to install the app, or add them without the app.');
    }
    final memberUid = snap.data()!['uid'] as String;
    final name = snap.data()!['name'] as String? ?? key.split('@').first;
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
