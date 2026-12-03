import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/money.dart';
import '../models/group.dart';
import '../services/home_data.dart';
import '../services/repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'group_screen.dart';

/// Home tab: overall balance and your groups, all updating live.
class GroupsTab extends StatelessWidget {
  const GroupsTab({super.key, required this.data});
  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final repo = Repo.instance;
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final groups = data.groups;
        final firstName = repo.myName.split(' ').first;
        return SafeArea(
          bottom: false,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: PageHeader(
                title: 'Hi, $firstName 👋',
                subtitle: 'Here\'s where you stand',
                trailing: IconButton.filledTonal(
                  tooltip: 'Join a group',
                  onPressed: () => joinGroup(context),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                ),
              ),
            ),
            if (data.error != null)
              SliverFillRemaining(
                  child: Center(child: Text('Error: ${data.error}')))
            else if (groups == null)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()))
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                    child: _BalanceHero(groups: groups, data: data)),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: SectionTitle('Your groups',
                      trailing: groups.isEmpty
                          ? null
                          : Text('${groups.length}',
                              style: TextStyle(
                                  color: context.colors.muted,
                                  fontWeight: FontWeight.w600))),
                ),
              ),
              if (groups.isEmpty)
                SliverPadding(
                    // Leave room so the "New group" button never covers it.
                    padding: const EdgeInsets.only(bottom: 110),
                    sliver: SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.groups_rounded,
                        title: 'No groups yet',
                        message: 'Create a group for a trip, your flat or a '
                            'dinner, or join a friend\'s group with their code.',
                        action: OutlinedButton.icon(
                          onPressed: () => joinGroup(context),
                          icon: const Icon(Icons.login_rounded),
                          label: const Text('Join with a code'),
                        ),
                      ),
                    ))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                  sliver: SliverList.separated(
                    itemCount: groups.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _GroupCard(
                        group: groups[i], myNet: data.myNet(groups[i].id)),
                  ),
                ),
            ],
          ]),
        );
      },
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.groups, required this.data});
  final List<Group> groups;
  final HomeData data;

  @override
  Widget build(BuildContext context) {
    // Totals per currency (groups may use different currencies).
    final owe = <String, int>{}, owed = <String, int>{};
    for (final g in groups) {
      final n = data.myNet(g.id);
      if (n > 0) owed[g.currency] = (owed[g.currency] ?? 0) + n;
      if (n < 0) owe[g.currency] = (owe[g.currency] ?? 0) - n;
    }
    final fallback = groups.isEmpty ? '₹' : groups.first.currency;
    String fmt(Map<String, int> m) => m.isEmpty
        ? formatMoney(0, fallback)
        : m.entries.map((e) => formatMoney(e.value, e.key)).join(' + ');

    final currencies = {...owe.keys, ...owed.keys};
    String headline;
    String caption;
    if (currencies.isEmpty) {
      headline = 'All settled up';
      caption = 'You don\'t owe anyone and nobody owes you';
    } else if (currencies.length > 1) {
      headline = 'Multiple currencies';
      caption = 'See each group for details';
    } else {
      final c = currencies.first;
      final net = (owed[c] ?? 0) - (owe[c] ?? 0);
      headline = formatMoney(net.abs(), c);
      caption = net == 0
          ? 'You\'re even overall'
          : net > 0
              ? 'Overall, you are owed'
              : 'Overall, you owe';
    }
    final grad = context.colors.heroGradient;
    final upFront = currencies.length == 1 && headline != 'All settled up';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
            colors: grad, begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [
          BoxShadow(
              color: grad.first.withOpacity(
                  Theme.of(context).brightness == Brightness.dark ? 0.15 : 0.3),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(children: [
          // Soft decorative circles.
          Positioned(
              right: -40,
              top: -50,
              child: _circle(160, Colors.white.withOpacity(0.08))),
          Positioned(
              right: 50,
              bottom: -70,
              child: _circle(140, Colors.white.withOpacity(0.06))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(upFront ? caption : 'Overall balance',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                Text(headline,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1)),
                if (!upFront) ...[
                  const SizedBox(height: 2),
                  Text(caption,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8), fontSize: 13)),
                ],
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                      child: _miniStat(
                          'You owe', fmt(owe), Icons.arrow_outward_rounded)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _miniStat(
                          'You are owed', fmt(owed), Icons.south_west_rounded)),
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  Widget _miniStat(String label, String value, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18), shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.8), fontSize: 11.5)),
                Text(value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
              ],
            ),
          ),
        ]),
      );
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.myNet});
  final Group group;
  final int myNet;

  @override
  Widget build(BuildContext context) {
    final g = group;
    final names = g.members.values.toList();
    return TapCard(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => GroupScreen(groupId: g.id))),
      child: Row(children: [
        Hero(
          tag: 'group-${g.id}',
          child: IconTile(
              color: colorFor(g.id),
              text: initialsOf(g.name).characters.first,
              size: 52),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(g.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2)),
              const SizedBox(height: 7),
              Row(children: [
                AvatarStack(names, size: 22),
                const SizedBox(width: 7),
                Text('${names.length} member${names.length == 1 ? '' : 's'}',
                    style:
                        TextStyle(fontSize: 12.5, color: context.colors.muted)),
              ]),
            ],
          ),
        ),
        const SizedBox(width: 8),
        BalanceLabel(myNet, g.currency),
        const SizedBox(width: 2),
        Icon(Icons.chevron_right_rounded, color: context.colors.muted),
      ]),
    );
  }
}

// ---------- create / join ----------

Future<void> createGroup(BuildContext context) async {
  final nameCtrl = TextEditingController();
  var currency = '₹';
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, MediaQuery.of(sheet).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New group',
                style: context.text.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Trips, flatmates, dinners — anything you share.',
                style: TextStyle(color: context.colors.muted)),
            const SizedBox(height: 18),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  hintText: 'e.g. Goa trip, Flat 302',
                  prefixIcon: Icon(Icons.groups_outlined)),
            ),
            const SizedBox(height: 16),
            Text('Currency',
                style: context.text.labelLarge
                    ?.copyWith(color: context.colors.muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final c in ['₹', '\$', '€', '£'])
                ChoiceChip(
                  label: Text(c, style: const TextStyle(fontSize: 16)),
                  selected: currency == c,
                  showCheckmark: false,
                  onSelected: (_) => setSheet(() => currency = c),
                ),
            ]),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () => Navigator.pop(sheet, true),
              child: const Text('Create group'),
            ),
          ],
        ),
      ),
    ),
  );
  final name = nameCtrl.text.trim();
  if (ok != true || name.isEmpty || !context.mounted) return;
  await _openAfter(context, () => Repo.instance.createGroup(name, currency));
}

Future<void> joinGroup(BuildContext context) async {
  final code = await askText(context,
      title: 'Join a group',
      label: '6-letter code',
      confirmText: 'Join',
      keyboard: TextInputType.visiblePassword);
  if (code == null || !context.mounted) return;
  await _openAfter(context, () => Repo.instance.joinGroup(code));
}

Future<void> _openAfter(
    BuildContext context, Future<String> Function() action) async {
  try {
    final groupId = await action();
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => GroupScreen(groupId: groupId)));
  } catch (e) {
    showMessage(e.toString().replaceFirst('Exception: ', ''),
        icon: Icons.error_outline_rounded);
  }
}
