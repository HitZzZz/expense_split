import 'package:flutter/material.dart';

import '../logic/categories.dart';
import '../logic/money.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../services/home_data.dart';
import '../services/repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'group_screen.dart';

/// Recent expenses and payments across all my groups.
class ActivityTab extends StatelessWidget {
  const ActivityTab({super.key, required this.data});
  final HomeData data;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final items = data.activity.take(100).toList();
        final children = <Widget>[];
        String? lastDay;
        for (final (group, e) in items) {
          final day = dayLabel(e.createdAt);
          if (day != lastDay) {
            children.add(DayHeader(day));
            lastDay = day;
          }
          children.add(Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ActivityCard(group: group, expense: e),
          ));
        }
        return SafeArea(
          bottom: false,
          child: CustomScrollView(slivers: [
            const SliverToBoxAdapter(
              child: PageHeader(
                  title: 'Activity', subtitle: 'Latest across all groups'),
            ),
            if (data.groups == null)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()))
            else if (items.isEmpty)
              const SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.history_rounded,
                  title: 'Nothing here yet',
                  message: 'Expenses and payments from all your groups '
                      'will show up here as they happen.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverList.list(children: children),
              ),
          ]),
        );
      },
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.group, required this.expense});
  final Group group;
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final e = expense;
    final me = Repo.instance.uid;
    final c = context.colors;
    String who(String id) => id == me ? 'You' : group.nameOf(id);
    final cat = categoryOf(e.category);

    final title = e.isSettlement
        ? '${who(e.paidBy)} paid ${e.shares.keys.first == me ? 'you' : group.nameOf(e.shares.keys.first)}'
        : e.title;
    final effect = e.isSettlement
        ? 0
        : (e.paidBy == me ? e.amount : 0) - (e.shares[me] ?? 0);

    return TapCard(
      padding: 12,
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => GroupScreen(groupId: group.id))),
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
              Row(children: [
                Flexible(
                  child: Text(group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: context.scheme.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600)),
                ),
                Text(
                    e.isSettlement
                        ? ''
                        : ' · ${who(e.paidBy)} paid ${formatMoney(e.amount, group.currency)}',
                    style: TextStyle(color: c.muted, fontSize: 12.5)),
              ]),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (e.isSettlement)
          Text(formatMoney(e.amount, group.currency),
              style: TextStyle(fontWeight: FontWeight.w700, color: c.positive))
        else if (effect == 0)
          Pill(text: 'not involved', color: c.muted)
        else
          Column(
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
          ),
      ]),
    );
  }
}

class DayHeader extends StatelessWidget {
  const DayHeader(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        child: Text(label.toUpperCase(),
            style: TextStyle(
                fontSize: 12,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
                color: context.colors.muted)),
      );
}

String dayLabel(DateTime? d) {
  if (d == null) return 'Just now';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${d.day} ${months[d.month - 1]}'
      '${d.year == now.year ? '' : ' ${d.year}'}';
}
