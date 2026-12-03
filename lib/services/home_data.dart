import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logic/balances.dart';
import '../models/expense.dart';
import '../models/group.dart';
import 'repo.dart';

/// Live view of all my groups and their expenses, shared by the Groups and
/// Activity tabs. Listens to Firestore and notifies on every change.
class HomeData extends ChangeNotifier {
  HomeData() {
    _groupsSub = repo.myGroups().listen((groups) {
      this.groups = groups;
      _syncExpenseListeners(groups);
      notifyListeners();
    }, onError: (Object e) {
      error = e;
      notifyListeners();
    });
  }

  final repo = Repo.instance;
  StreamSubscription? _groupsSub;
  final _expenseSubs = <String, StreamSubscription>{};

  List<Group>? groups;
  Object? error;
  final expenses = <String, List<Expense>>{};

  /// My net balance in a group (positive = I'm owed).
  int myNet(String groupId) =>
      computeNet(expenses[groupId] ?? const [])[repo.uid] ?? 0;

  /// Every expense across my groups, newest first.
  List<(Group, Expense)> get activity {
    final byId = {for (final g in groups ?? <Group>[]) g.id: g};
    final all = <(Group, Expense)>[
      for (final e in expenses.entries)
        if (byId[e.key] != null)
          for (final x in e.value) (byId[e.key]!, x),
    ];
    all.sort((a, b) {
      final da = a.$2.createdAt, db = b.$2.createdAt;
      if (da == null) return -1; // pending writes = newest
      if (db == null) return 1;
      return db.compareTo(da);
    });
    return all;
  }

  void _syncExpenseListeners(List<Group> groups) {
    final ids = groups.map((g) => g.id).toSet();
    for (final id in _expenseSubs.keys.toList()) {
      if (!ids.contains(id)) {
        _expenseSubs.remove(id)!.cancel();
        expenses.remove(id);
      }
    }
    for (final id in ids) {
      _expenseSubs.putIfAbsent(
        id,
        () => repo.expenses(id).listen((list) {
          expenses[id] = list;
          notifyListeners();
        }, onError: (_) {}),
      );
    }
  }

  @override
  void dispose() {
    _groupsSub?.cancel();
    for (final s in _expenseSubs.values) {
      s.cancel();
    }
    super.dispose();
  }
}
