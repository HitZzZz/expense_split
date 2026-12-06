import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/money.dart';
import '../theme.dart';

/// Lets code outside a widget (e.g. after sign-in) show a snackbar.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

void showMessage(String text, {IconData? icon}) => messengerKey.currentState
  ?..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    content: Row(children: [
      if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 10)],
      Expanded(child: Text(text)),
    ]),
  ));

const _palette = [
  Color(0xFF0F9D8A), Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899),
  Color(0xFFF97316), Color(0xFFEAB308), Color(0xFF06B6D4), Color(0xFF22C55E),
];

Color colorFor(String key) =>
    _palette[key.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff) %
        _palette.length];

/// Foreground/background pair for a tinted badge that reads well in both
/// light and dark mode.
(Color fg, Color bg) tint(BuildContext context, Color c) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark
      ? (Color.lerp(c, Colors.white, 0.25)!, c.withOpacity(0.22))
      : (Color.lerp(c, Colors.black, 0.1)!, c.withOpacity(0.13));
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  final last = parts.length > 1 ? parts.last.characters.first : '';
  return (first + last).toUpperCase();
}

/// Round avatar with initials, coloured consistently per person.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar(this.name, {super.key, this.size = 40, this.ring});
  final String name;
  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = tint(context, colorFor(name));
    return Container(
      width: size,
      height: size,
      decoration: ring == null
          ? null
          : BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ring!, width: 2)),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.alphaBlend(
                bg, Theme.of(context).colorScheme.surface)),
        child: Text(
          initialsOf(name),
          style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.36,
              letterSpacing: -0.2),
        ),
      ),
    );
  }
}

/// Overlapping row of avatars, e.g. for group members.
class AvatarStack extends StatelessWidget {
  const AvatarStack(this.names, {super.key, this.size = 28, this.max = 4});
  final List<String> names;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final shown = names.take(max).toList();
    final extra = names.length - shown.length;
    final ring = Theme.of(context).cardTheme.color ?? context.scheme.surface;
    final count = shown.length + (extra > 0 ? 1 : 0);
    final step = size * 0.68;
    return SizedBox(
      height: size,
      width: count == 0 ? 0 : size + (count - 1) * step,
      child: Stack(children: [
        for (var i = 0; i < shown.length; i++)
          Positioned(
              left: i * step,
              child: MemberAvatar(shown[i], size: size, ring: ring)),
        if (extra > 0)
          Positioned(
            left: shown.length * step,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.subtle,
                shape: BoxShape.circle,
                border: Border.all(color: ring, width: 2),
              ),
              child: Text('+$extra',
                  style: TextStyle(
                      fontSize: size * 0.33,
                      fontWeight: FontWeight.w700,
                      color: context.colors.muted)),
            ),
          ),
      ]),
    );
  }
}

/// Rounded-square icon used for groups and expense categories.
class IconTile extends StatelessWidget {
  const IconTile(
      {super.key, required this.color, this.icon, this.text, this.size = 46});
  final Color color;
  final IconData? icon;
  final String? text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = tint(context, color);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: icon != null
          ? Icon(icon, color: fg, size: size * 0.48)
          : Text(text ?? '',
              style: TextStyle(
                  color: fg, fontWeight: FontWeight.w800, fontSize: size * 0.4)),
    );
  }
}

/// "you are owed ₹120" / "you owe ₹80" / "settled up", colour-coded.
class BalanceLabel extends StatelessWidget {
  const BalanceLabel(this.cents, this.currency,
      {super.key, this.align = CrossAxisAlignment.end});
  final int cents;
  final String currency;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (cents == 0) {
      return Pill(text: 'settled', color: c.muted);
    }
    final owed = cents > 0;
    final color = owed ? c.positive : c.negative;
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(owed ? 'you are owed' : 'you owe',
            style: TextStyle(color: color, fontSize: 11.5)),
        const SizedBox(height: 1),
        Text(formatMoney(cents.abs(), currency),
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 15.5,
                letterSpacing: -0.2)),
      ],
    );
  }
}

/// Small rounded label, e.g. "settled", "no app".
class Pill extends StatelessWidget {
  const Pill({super.key, required this.text, this.color, this.icon});
  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.scheme.primary;
    final (fg, bg) = tint(context, base);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4)
        ],
        Text(text,
            style: TextStyle(
                color: fg, fontSize: 11.5, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Row(children: [
          Expanded(
            child: Text(text,
                style: context.text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700, letterSpacing: -0.2)),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Big bold page title used at the top of tabs.
class PageHeader extends StatelessWidget {
  const PageHeader(
      {super.key, required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: context.text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!,
                      style: TextStyle(color: context.colors.muted)),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.message,
      this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = tint(context, context.scheme.primary);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(icon, size: 44, color: fg),
        ),
        const SizedBox(height: 20),
        Text(title,
            textAlign: TextAlign.center,
            style: context.text.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.muted, height: 1.45)),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ]),
    );
  }
}

/// Card that lifts slightly when pressed, for tappable list items.
class TapCard extends StatefulWidget {
  const TapCard(
      {super.key, required this.child, this.onTap, this.padding = 14});
  final Widget child;
  final VoidCallback? onTap;
  final double padding;

  @override
  State<TapCard> createState() => _TapCardState();
}

class _TapCardState extends State<TapCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _down ? 0.98 : 1,
      duration: const Duration(milliseconds: 120),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  widget.onTap!();
                },
          onHighlightChanged: (v) => setState(() => _down = v),
          child: Padding(
              padding: EdgeInsets.all(widget.padding), child: widget.child),
        ),
      ),
    );
  }
}

/// Simple confirm dialog. Returns true when the user confirms.
Future<bool> confirm(BuildContext context,
    {required String title,
    required String message,
    String confirmText = 'OK',
    bool destructive = false}) async {
  final scheme = Theme.of(context).colorScheme;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(96, 44),
            backgroundColor: destructive ? scheme.error : null,
            foregroundColor: destructive ? scheme.onError : null,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Dialog with one text field. Returns the trimmed text, or null.
Future<String?> askText(BuildContext context,
    {required String title,
    required String label,
    String initial = '',
    String confirmText = 'Save',
    TextInputType? keyboard,
    String? prefix}) async {
  final ctrl = TextEditingController(text: initial);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: keyboard,
        textCapitalization: keyboard == null
            ? TextCapitalization.words
            : TextCapitalization.none,
        decoration: InputDecoration(hintText: label, prefixText: prefix),
        onSubmitted: (_) => Navigator.pop(ctx, true),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmText)),
      ],
    ),
  );
  final text = ctrl.text.trim();
  return ok == true && text.isNotEmpty ? text : null;
}

/// The Hisaab logo as a rounded app tile.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.26),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF0753EE).withOpacity(0.28),
                blurRadius: size * 0.25,
                offset: Offset(0, size * 0.1)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.26),
          child: Image.asset('assets/icon/icon.png',
              width: size, height: size, filterQuality: FilterQuality.medium),
        ),
      );
}
