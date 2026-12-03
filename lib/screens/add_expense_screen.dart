import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/balances.dart';
import '../logic/categories.dart';
import '../logic/money.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../services/repo.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum SplitMode { equal, exact }

/// Add a new expense, or edit [existing].
class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key, required this.group, this.existing});
  final Group group;
  final Expense? existing;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final Map<String, TextEditingController> _exactCtrls = {};
  late String _paidBy;
  late Set<String> _selected;
  String _category = 'other';
  bool _categoryPicked = false; // stop auto-guessing once the user picks
  SplitMode _mode = SplitMode.equal;

  Group get group => widget.group;
  late final List<String> _memberIds = group.members.keys.toList()
    ..sort((a, b) => a == Repo.instance.uid
        ? -1
        : b == Repo.instance.uid
            ? 1
            : group.nameOf(a).compareTo(group.nameOf(b)));

  @override
  void initState() {
    super.initState();
    final me = Repo.instance.uid;
    for (final id in group.members.keys) {
      _exactCtrls[id] = TextEditingController();
    }
    final e = widget.existing;
    if (e == null) {
      _paidBy = group.members.containsKey(me) ? me : group.members.keys.first;
      _selected = group.members.keys.toSet();
    } else {
      _titleCtrl.text = e.title;
      _amountCtrl.text = _plain(e.amount);
      _paidBy = e.paidBy;
      _selected = e.shares.keys.toSet();
      _category = e.category;
      _categoryPicked = true;
      // Show as "exact" if the saved shares were not an equal split.
      final equal =
          splitEqually(e.amount, _memberIds.where(_selected.contains).toList());
      final isEqual = equal.entries.every((x) => e.shares[x.key] == x.value);
      if (!isEqual) {
        _mode = SplitMode.exact;
        e.shares.forEach((id, v) => _exactCtrls[id]?.text = _plain(v));
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    for (final c in _exactCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _plain(int minor) => minor % 100 == 0
      ? '${minor ~/ 100}'
      : (minor / 100).toStringAsFixed(2);

  int get _amount => parseMoney(_amountCtrl.text) ?? 0;

  int get _exactSum => _exactCtrls.values
      .fold<int>(0, (s, c) => s + (parseMoney(c.text) ?? 0));

  Map<String, int>? _buildShares() {
    if (_mode == SplitMode.equal) {
      final ids = _memberIds.where(_selected.contains).toList();
      return ids.isEmpty ? null : splitEqually(_amount, ids);
    }
    final shares = <String, int>{};
    _exactCtrls.forEach((id, c) {
      final v = parseMoney(c.text);
      if (v != null) shares[id] = v;
    });
    return shares.isEmpty ? null : shares;
  }

  void _save() {
    String? error;
    final shares = _buildShares();
    if (_amount <= 0) {
      error = 'Enter an amount';
    } else if (_titleCtrl.text.trim().isEmpty) {
      error = 'Add a description';
    } else if (shares == null) {
      error = 'Choose who the expense is split between';
    } else if (_mode == SplitMode.exact && _exactSum != _amount) {
      error = 'Split amounts must add up to '
          '${formatMoney(_amount, group.currency)}';
    }
    if (error != null) {
      showMessage(error);
      return;
    }
    // Not awaited on purpose: Firestore applies the write locally at once
    // (works offline too) and syncs it to other devices in the background.
    Repo.instance
        .saveExpense(
          group.id,
          Expense(
            id: widget.existing?.id ?? '',
            title: _titleCtrl.text.trim(),
            amount: _amount,
            paidBy: _paidBy,
            shares: shares!,
            category: _category,
          ),
        )
        .catchError((Object e) => showMessage('Save failed: $e'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final me = Repo.instance.uid;
    String nameOf(String id) => id == me ? 'You' : group.nameOf(id);
    final shares = _mode == SplitMode.equal ? _buildShares() ?? {} : {};

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Add expense' : 'Edit expense'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          // ---- amount + description ----
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(group.currency,
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary)),
                    const SizedBox(width: 6),
                    IntrinsicWidth(
                      child: TextField(
                        controller: _amountCtrl,
                        autofocus: widget.existing == null,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                        ],
                        style: const TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.2),
                        decoration: const InputDecoration(
                          hintText: '0',
                          filled: false,
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'What was it for?',
                    prefixIcon: Icon(categoryOf(_category).icon,
                        color: categoryOf(_category).color),
                  ),
                  onChanged: (v) {
                    if (_categoryPicked) return;
                    setState(() => _category = guessCategory(v) ?? 'other');
                  },
                ),
              ]),
            ),
          ),

          // ---- category ----
          const SectionTitle('Category'),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final c = categories[i];
                final selected = c.id == _category;
                return ChoiceChip(
                  avatar: Icon(c.icon,
                      size: 18, color: selected ? Colors.white : c.color),
                  label: Text(c.label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: c.color,
                  labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight: FontWeight.w600),
                  onSelected: (_) => setState(() {
                    _category = c.id;
                    _categoryPicked = true;
                  }),
                );
              },
            ),
          ),

          // ---- paid by ----
          const SectionTitle('Paid by'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final id in _memberIds)
              ChoiceChip(
                avatar: MemberAvatar(group.nameOf(id), size: 24),
                label: Text(nameOf(id)),
                selected: _paidBy == id,
                showCheckmark: false,
                onSelected: (_) => setState(() => _paidBy = id),
              ),
          ]),

          // ---- split ----
          SectionTitle('Split',
              trailing: SegmentedButton<SplitMode>(
                style: const ButtonStyle(
                    visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: SplitMode.equal, label: Text('Equally')),
                  ButtonSegment(value: SplitMode.exact, label: Text('Exact')),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              )),
          Card(
            child: Column(children: [
              for (var i = 0; i < _memberIds.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 64),
                _mode == SplitMode.equal
                    ? _equalRow(_memberIds[i], nameOf, shares)
                    : _exactRow(_memberIds[i], nameOf),
              ],
            ]),
          ),
          if (_mode == SplitMode.exact)
            Padding(
              padding: const EdgeInsets.only(top: 10, right: 4),
              child: Text(
                _amount == _exactSum
                    ? 'Adds up ✓'
                    : 'Remaining: ${formatMoney(_amount - _exactSum, group.currency)}',
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color:
                        _amount == _exactSum
                            ? context.colors.positive
                            : context.colors.negative),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _save,
            child: Text(widget.existing == null ? 'Save expense' : 'Save changes'),
          ),
        ),
      ),
    );
  }

  Widget _equalRow(
      String id, String Function(String) nameOf, Map<dynamic, dynamic> shares) {
    final selected = _selected.contains(id);
    final share = shares[id] as int?;
    return CheckboxListTile(
      value: selected,
      controlAffinity: ListTileControlAffinity.trailing,
      secondary: MemberAvatar(group.nameOf(id), size: 36),
      title: Text(nameOf(id), style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: selected && share != null && _amount > 0
          ? Text(formatMoney(share, group.currency))
          : null,
      onChanged: (v) =>
          setState(() => v == true ? _selected.add(id) : _selected.remove(id)),
    );
  }

  Widget _exactRow(String id, String Function(String) nameOf) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          MemberAvatar(group.nameOf(id), size: 36),
          const SizedBox(width: 12),
          Expanded(
              child: Text(nameOf(id),
                  style: const TextStyle(fontWeight: FontWeight.w600))),
          SizedBox(
            width: 120,
            child: TextField(
              controller: _exactCtrls[id],
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.end,
              decoration: InputDecoration(
                  prefixText: '${group.currency} ',
                  hintText: '0',
                  isDense: true),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ]),
      );
}
