import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/ads.dart';
import '../services/home_data.dart';
import '../services/repo.dart';
import 'account_screen.dart';
import 'activity_screen.dart';
import 'groups_screen.dart';

/// App shell with bottom navigation: Groups, Activity, Account.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _data = HomeData();
  int _tab = 0;
  // Rebuild when my name changes so headers show the new name.
  late final StreamSubscription _userSub =
      FirebaseAuth.instance.userChanges().listen((_) {
    if (mounted) setState(() {});
  });

  @override
  void initState() {
    super.initState();
    _userSub; // start listening
  }

  @override
  void dispose() {
    _userSub.cancel();
    _data.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        GroupsTab(data: _data),
        ActivityTab(data: _data),
        AccountTab(name: Repo.instance.myName),
      ]),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add_rounded),
              label: const Text('New group'),
              onPressed: () => createGroup(context),
            )
          : null,
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        const BannerAdBox(),
        DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
              top: BorderSide(color: Theme.of(context).dividerTheme.color!)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups_rounded),
                label: 'Groups'),
            NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Activity'),
            NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Account'),
          ],
        ),
      ),
      ]),
    );
  }
}
