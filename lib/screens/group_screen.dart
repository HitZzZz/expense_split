import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/balances.dart';
import '../logic/categories.dart';
import '../logic/money.dart';
import '../logic/phone.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../services/repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'activity_screen.dart' show DayHeader, dayLabel;
import 'add_expense_screen.dart';

/// One group: its expenses and who owes whom. Both tabs update live as
/// anyone in the group adds, edits or deletes something.
class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) {
    final repo = Repo.instance;
    return StreamBuilder<Group?>(
      stream: repo.group(groupId),
      builder: (context, groupSnap) {
        final group = groupSnap.data;
        if (groupSnap.hasError || group == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
                child: groupSnap.hasError
                    ? Text('Error: ${groupSnap.error}')
                    : const CircularProgressIndicator()),
          );
        }
        return StreamBuilder<List<Expense>>(
          stream: repo.expenses(groupId),
          builder: (context, expSnap) {
            final expenses = expSnap.data ?? const <Expense>[];
            final net = computeNet(expenses, members: group.members.keys);
            return DefaultTabController(
              length: 2,
              child: Scaffold(
                appBar: AppBar(
                  titleSpacing: 0,
                  title: Row(children: [
                    Hero(
                      tag: 'group-${group.id}',
                      child: IconTile(
                          color: colorFor(group.id),
                          text: initialsOf(group.name).characters.first,
                          size: 36),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(group.name,
                            overflow: TextOverflow.ellipsis)),
                  ]),
                  actions: [
                    IconButton(
                      tooltip: 'Invite',
                      icon: const Icon(Icons.person_add_alt_1_outlined),
                      onPressed: () => showInvite(context, group),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded),
                      onSelected: (v) async {
                        if (v == 'members') showMembers(context, group);
                        if (v == 'rename') {
                          final name = await askText(context,
                              title: 'Rename group',
                              label: 'Group name',
                              initial: group.name);
                          if (name != null) {
                            await repo.renameGroup(group.id, name);
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'members',
                            child: ListTile(
                                leading: Icon(Icons.group_outlined),
                                title: Text('Members'),
                                contentPadding: EdgeInsets.zero)),
                        PopupMenuItem(
                            value: 'rename',
                            child: ListTile(
                                leading: Icon(Icons.edit_outlined),
                                title: Text('Rename group'),
                                contentPadding: EdgeInsets.zero)),
                      ],
                    ),
                  ],
                ),
                body: expSnap.hasError
                    ? Center(child: Text('Error: ${expSnap.error}'))
                    : !expSnap.hasData
                        ? const Center(child: CircularProgressIndicator())
                        : NestedScrollView(
                            headerSliverBuilder: (context, _) => [
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 4, 16, 14),
                                  child: _GroupHeader(
                                      group: group,
                                      expenses: expenses,
                                      myNet: net[repo.uid] ?? 0),
                                ),
                              ),
                              SliverPersistentHeader(
                                  pinned: true, delegate: _TabsHeader(context)),
                            ],
                            body: TabBarView(children: [
                              _ExpensesTab(group: group, expenses: expenses),
                              _BalancesTab(group: group, net: net),
                            ]),
                          ),
                floatingActionButton: FloatingActionButton.extended(
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add expense'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => AddExpenseScreen(group: group)),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(
      {required this.group, required this.expenses, required this.myNet});
  final Group group;
  final List<Expense> expenses;
  final int myNet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spent = expenses.where((e) => !e.isSettlement).toList();
    final total = spent.fold<int>(0, (sum, e) => sum + e.amount);
    final myShare = spent.fold<int>(
        0, (sum, e) => sum + (e.shares[Repo.instance.uid] ?? 0));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Expanded(child: _stat(context, 'Total spent',
                formatMoney(total, group.currency))),
            Container(width: 1, height: 36, color: c.border),
            const SizedBox(width: 16),
            Expanded(child: _stat(context, 'Your share',
                formatMoney(myShare, group.currency))),
            BalanceLabel(myNet, group.currency),
          ]),
          const SizedBox(height: 14),
          Divider(color: c.border),
          const SizedBox(height: 6),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showMembers(context, group),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                AvatarStack(group.members.values.toList(), size: 30, max: 5),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${group.members.length} members',
                      style: TextStyle(
                          color: c.muted, fontWeight: FontWeight.w500)),
                ),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: context.colors.muted, fontSize: 12)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
          ),
        ],
      );
}

/// Pill-style tabs that stay pinned while scrolling.
class _TabsHeader extends SliverPersistentHeaderDelegate {
  _TabsHeader(this.context);
  final BuildContext context;

  @override
  double get minExtent => 60;
  @override
  double get maxExtent => 60;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: context.colors.subtle,
          borderRadius: BorderRadius.circular(14),
        ),
        child: TabBar(
          indicatorSize: TabBarIndicatorSize.tab,
          splashBorderRadius: BorderRadius.circular(10),
          indicator: BoxDecoration(
            color: dark ? theme.colorScheme.surfaceContainerHighest : Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: dark
                ? null
                : [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2)),
                  ],
          ),
          tabs: const [Tab(text: 'Expenses'), Tab(text: 'Balances')],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabsHeader old) => true;
}

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab({required this.group, required this.expenses});
  final Group group;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) {
      return const SingleChildScrollView(
        child: EmptyState(
          icon: Icons.receipt_long_rounded,
          title: 'No expenses yet',
          message: 'Tap "Add expense" to record the first bill. '
              'Everyone in the group sees it instantly.',
        ),
      );
    }
    final children = <Widget>[];
    String? lastDay;
    for (final e in expenses) {
      final day = dayLabel(e.createdAt);
      if (day != lastDay) {
        children.add(DayHeader(day));
        lastDay = day;
      }
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _ExpenseCard(group: group, expense: e),
      ));
    }
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 110), children: children);
  }
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({required this.group, required this.expense});
  final Group group;
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final e = expense;
    final me = Repo.instance.uid;
    final c = context.colors;
    final cat = categoryOf(e.category);

    final String title, subtitle;
    Widget trailing;
    if (e.isSettlement) {
      final to = e.shares.keys.first;
      title = '${_who(e.paidBy, me)} paid ${_who(to, me, object: true)}';
      subtitle = 'Settlement';
      trailing = Text(formatMoney(e.amount, group.currency),
          style: TextStyle(fontWeight: FontWeight.w700, color: c.positive));
    } else {
      title = e.title;
      subtitle = '${_who(e.paidBy, me)} paid '
          '${formatMoney(e.amount, group.currency)}';
      final paid = e.paidBy == me ? e.amount : 0;
      final effect = paid - (e.shares[me] ?? 0);
      trailing = effect == 0
          ? Pill(text: 'not involved', color: c.muted)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(effect > 0 ? 'you lent' : 'you borrowed',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: effect > 0 ? c.positive : c.negative)),
                Text(formatMoney(effect.abs(), group.currency),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: effect > 0 ? c.positive : c.negative)),
              ],
            );
    }

    return Dismissible(
      key: ValueKey(e.id),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          color: c.negative.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('Delete',
              style: TextStyle(color: c.negative, fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          Icon(Icons.delete_outline_rounded, color: c.negative),
        ]),
      ),
      confirmDismiss: (_) => confirm(context,
          title: 'Delete expense?',
          message: '"$title" will be removed for everyone in the group.',
          confirmText: 'Delete',
          destructive: true),
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        Repo.instance.deleteExpense(group.id, e.id);
      },
      child: TapCard(
        padding: 12,
        onTap: e.isSettlement
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          AddExpenseScreen(group: group, existing: e)),
                ),
        child: Row(children: [
          e.isSettlement
              ? IconTile(color: c.positive, icon: Icons.handshake_rounded)
              : IconTile(color: cat.color, icon: cat.icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 3),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.muted, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ]),
      ),
    );
  }

  String _who(String id, String me, {bool object = false}) =>
      id == me ? (object ? 'you' : 'You') : group.nameOf(id);
}

class _BalancesTab extends StatelessWidget {
  const _BalancesTab({required this.group, required this.net});
  final Group group;
  final Map<String, int> net;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final transfers = settleUp(net);
    final me = Repo.instance.uid;
    final ids = net.keys.toList()
      ..sort((a, b) => a == me
          ? -1
          : b == me
              ? 1
              : group.nameOf(a).compareTo(group.nameOf(b)));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
      children: [
        const SectionTitle('Settle up'),
        if (transfers.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                IconTile(
                    color: c.positive,
                    icon: Icons.celebration_rounded,
                    size: 42),
                const SizedBox(width: 14),
                const Expanded(
                    child: Text('Everyone is settled up!',
                        style: TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
        for (final t in transfers)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _TransferCard(group: group, transfer: t, me: me),
          ),
        const SectionTitle('Member balances'),
        Card(
          child: Column(children: [
            for (var i = 0; i < ids.length; i++) ...[
              if (i > 0) const Divider(indent: 68),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  MemberAvatar(group.nameOf(ids[i])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                        ids[i] == me
                            ? '${group.nameOf(ids[i])} (you)'
                            : group.nameOf(ids[i]),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  _netText(context, net[ids[i]]!),
                ]),
              ),
            ],
          ]),
        ),
      ],
    );
  }

  Widget _netText(BuildContext context, int v) {
    final c = context.colors;
    if (v == 0) return Pill(text: 'settled', color: c.muted);
    final color = v > 0 ? c.positive : c.negative;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(v > 0 ? 'gets back' : 'owes',
            style: TextStyle(color: color, fontSize: 11.5)),
        Text(formatMoney(v.abs(), group.currency),
            style: TextStyle(color: color, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard(
      {required this.group, required this.transfer, required this.me});
  final Group group;
  final Transfer transfer;
  final String me;

  @override
  Widget build(BuildContext context) {
    final t = transfer;
    final c = context.colors;
    final from = t.from == me ? 'You' : group.nameOf(t.from);
    final to = t.to == me ? 'you' : group.nameOf(t.to);
    final involvesMe = t.from == me || t.to == me;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          SizedBox(
            width: 70,
            height: 40,
            child: Stack(children: [
              MemberAvatar(group.nameOf(t.from), size: 40),
              Positioned(
                  left: 30,
                  child: MemberAvatar(group.nameOf(t.to),
                      size: 40,
                      ring: Theme.of(context).cardTheme.color)),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$from → $to',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.muted, fontSize: 12.5)),
                const SizedBox(height: 2),
                Text(formatMoney(t.amount, group.currency),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        letterSpacing: -0.3,
                        color: t.from == me ? c.negative : null)),
              ],
            ),
          ),
          involvesMe
              ? FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 18)),
                  onPressed: () => _settle(context),
                  child: const Text('Settle'))
              : OutlinedButton(
                  onPressed: () => _settle(context),
                  child: const Text('Settle')),
        ]),
      ),
    );
  }

  Future<void> _settle(BuildContext context) async {
    final t = transfer;
    if (await confirm(context,
        title: 'Record payment',
        message: '${group.nameOf(t.from)} paid ${group.nameOf(t.to)} '
            '${formatMoney(t.amount, group.currency)}?',
        confirmText: 'Record')) {
      HapticFeedback.mediumImpact();
      await Repo.instance.recordPayment(group.id, t.from, t.to, t.amount);
      showMessage('Payment recorded', icon: Icons.check_circle_rounded);
    }
  }
}

// ---------- members & invites ----------

void showInvite(BuildContext context, Group group) {
  showModalBottomSheet(
    context: context,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Invite friends',
              style: context.text.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            'Friends install the app, tap the join button on the home '
            'screen and enter this code.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.muted),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: context.colors.subtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.colors.border),
            ),
            child: SelectableText(group.joinCode,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 34,
                    letterSpacing: 10,
                    fontWeight: FontWeight.w800,
                    color: context.scheme.primary)),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(
                  text: 'Join my group "${group.name}" on Expense Split '
                      'with code ${group.joinCode}'));
              Navigator.pop(sheet);
              showMessage('Invite copied — paste it in WhatsApp or SMS',
                  icon: Icons.copy_rounded);
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy invite message'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(sheet);
              _addByPhone(context, group);
            },
            icon: const Icon(Icons.phone_iphone_rounded),
            label: const Text('Add a registered user by mobile number'),
          ),
        ]),
      ),
    ),
  );
}

void showMembers(BuildContext context, Group group) {
  final me = Repo.instance.uid;
  final ids = group.members.keys.toList()
    ..sort((a, b) => group.nameOf(a).compareTo(group.nameOf(b)));
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheet).size.height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Text('Members · ${ids.length}',
                  style: context.text.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
            for (final id in ids)
              ListTile(
                leading: MemberAvatar(group.nameOf(id)),
                title: Text(group.nameOf(id) + (id == me ? ' (you)' : '')),
                trailing: group.isGuest(id)
                    ? Pill(text: 'no app', color: context.colors.muted)
                    : null,
              ),
            const SizedBox(height: 8),
            Divider(color: context.colors.border),
            const SizedBox(height: 8),
            _sheetAction(context, Icons.phone_iphone_rounded,
                'Add by mobile number', 'For people who use the app', () {
              Navigator.pop(sheet);
              _addByPhone(context, group);
            }),
            _sheetAction(context, Icons.person_add_alt_outlined,
                'Add without the app', 'Just a name — you track for them',
                () async {
              Navigator.pop(sheet);
              final name = await askText(context,
                  title: 'Add member', label: 'Name', confirmText: 'Add');
              if (name != null) {
                await Repo.instance.addGuest(group.id, name);
                showMessage('$name added', icon: Icons.check_circle_rounded);
              }
            }),
            _sheetAction(context, Icons.qr_code_rounded, 'Share invite code',
                null, () {
              Navigator.pop(sheet);
              showInvite(context, group);
            }),
          ],
        ),
      ),
    ),
  );
}

Widget _sheetAction(BuildContext context, IconData icon, String title,
        String? subtitle, VoidCallback onTap) =>
    ListTile(
      leading: IconTile(color: context.scheme.primary, icon: icon, size: 40),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: onTap,
    );

Future<void> _addByPhone(BuildContext context, Group group) async {
  final input = await askText(context,
      title: 'Add by mobile number',
      label: 'Mobile number',
      prefix: '+91 ',
      confirmText: 'Add',
      keyboard: TextInputType.phone);
  if (input == null) return;
  final phone = input.trim().startsWith('+')
      ? '+${input.replaceAll(RegExp(r'[^0-9]'), '')}'
      : normalizePhone('+91', input);
  if (phone == null) {
    showMessage('That mobile number is not valid',
        icon: Icons.error_outline_rounded);
    return;
  }
  try {
    final name = await Repo.instance.addMemberByPhone(group.id, phone);
    showMessage('$name added to ${group.name}',
        icon: Icons.check_circle_rounded);
  } catch (e) {
    showMessage(e.toString().replaceFirst('Exception: ', ''),
        icon: Icons.error_outline_rounded);
  }
}
