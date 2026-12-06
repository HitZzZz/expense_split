import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../logic/phone.dart';
import '../services/repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'name_screen.dart';

/// Profile, appearance (light / dark / system) and sign out.
class AccountTab extends StatelessWidget {
  const AccountTab({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final repo = Repo.instance;
    final phone = repo.myPhone;
    final c = context.colors;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const PageHeader(title: 'Account'),
          const SizedBox(height: 12),
          // ---- profile card ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                MemberAvatar(name, size: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: context.text.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4)),
                      if (phone != null) ...[
                        const SizedBox(height: 6),
                        Pill(
                            text: prettyPhone(phone),
                            icon: Icons.phone_iphone_rounded),
                      ],
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Edit name',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => NameScreen(initial: name))),
                ),
              ]),
            ),
          ),

          // ---- appearance ----
          const SectionTitle('Appearance'),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController.instance,
            builder: (context, mode, _) => Row(children: [
              for (final (m, label, icon) in [
                (ThemeMode.system, 'System', Icons.brightness_auto_rounded),
                (ThemeMode.light, 'Light', Icons.light_mode_rounded),
                (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
              ]) ...[
                if (m != ThemeMode.system) const SizedBox(width: 10),
                Expanded(
                  child: _ModeTile(
                    label: label,
                    icon: icon,
                    selected: mode == m,
                    onTap: () => ThemeController.instance.set(m),
                  ),
                ),
              ],
            ]),
          ),

          // ---- settings list ----
          const SectionTitle('General'),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('Edit name'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => NameScreen(initial: name))),
              ),
              const Divider(indent: 56),
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Your data'),
                subtitle: const Text(
                    'Only members of a group can see its expenses'),
                onTap: () {},
              ),
              const Divider(indent: 56),
              ListTile(
                leading: Icon(Icons.logout_rounded, color: c.negative),
                title: Text('Sign out', style: TextStyle(color: c.negative)),
                onTap: () async {
                  if (await confirm(context,
                      title: 'Sign out?',
                      message: 'Sign in again with your mobile number and '
                          'password to get your groups back.',
                      confirmText: 'Sign out',
                      destructive: true)) {
                    await repo.signOut();
                  }
                },
              ),
            ]),
          ),
          // ---- about ----
          const SectionTitle('About'),
          Card(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  const AppLogo(size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Hisaab',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('Version 1.0 · Split bills with friends',
                            style: TextStyle(color: c.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ]),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.code_rounded),
                title: const Text('View on GitHub'),
                subtitle: const Text('github.com/HitZzZz/expense_split'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 20),
                onTap: () => _openGitHub(),
              ),
            ]),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected
            ? scheme.primary.withOpacity(
                Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.1)
            : Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: selected ? scheme.primary : context.colors.border,
            width: selected ? 1.6 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(children: [
            Icon(icon,
                color: selected ? scheme.primary : context.colors.muted),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? scheme.onSurface : context.colors.muted)),
          ]),
        ),
      ),
    );
  }
}

const githubUrl = 'https://github.com/HitZzZz/expense_split';

Future<void> _openGitHub() async {
  final ok = await launchUrl(Uri.parse(githubUrl),
      mode: LaunchMode.externalApplication);
  if (!ok) showMessage('Could not open $githubUrl');
}
