import 'package:flutter/material.dart';

import '../logic/phone.dart';
import '../services/repo.dart';
import '../widgets/common.dart';

/// Asks for the name other group members will see. Also used to rename.
class NameScreen extends StatefulWidget {
  const NameScreen({super.key, this.initial = ''});
  final String initial;

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  late final _ctrl = TextEditingController(text: widget.initial);
  bool _saving = false;

  bool get _editing => widget.initial.isNotEmpty;

  Future<void> _save() async {
    final name = _ctrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    try {
      await Repo.instance.setMyName(name);
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    } catch (e) {
      showMessage('Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final phone = Repo.instance.myPhone;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit name' : ''),
        actions: [
          if (!_editing)
            TextButton(
                onPressed: Repo.instance.signOut,
                child: const Text('Sign out')),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: ValueListenableBuilder(
                valueListenable: _ctrl,
                builder: (_, v, __) => MemberAvatar(
                    v.text.trim().isEmpty ? '?' : v.text,
                    size: 88),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _editing ? 'Change your name' : 'What should friends call you?',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Your name is shown to people in your groups'
              '${phone == null ? '' : ' along with ${prettyPhone(phone)}'}.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _ctrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(
                  hintText: 'Your name',
                  prefixIcon: Icon(Icons.person_outline)),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving
                  ? 'Saving…'
                  : _editing
                      ? 'Save'
                      : 'Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
