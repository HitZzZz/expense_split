import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/repo.dart';
import '../widgets/common.dart';

/// Free sign-in with a Google account. One tap, no passwords to remember.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Repo.instance.signInWithGoogle();
      // AuthGate switches to the home screen automatically.
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(FirebaseAuthException e) => switch (e.code) {
        'network-request-failed' => 'No internet connection.',
        'too-many-requests' =>
          'Too many attempts. Please wait a few minutes and try again.',
        'operation-not-allowed' => 'Google sign-in is turned off in the '
            'Firebase console (Authentication → Sign-in method).',
        'account-exists-with-different-credential' =>
          'This email is already used with another sign-in method.',
        _ => e.message ?? 'Something went wrong (${e.code}).',
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppLogo(size: 104)),
                  const SizedBox(height: 22),
                  Text('Hisaab',
                      textAlign: TextAlign.center,
                      style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                  const SizedBox(height: 8),
                  Text(
                    'Split bills with friends.\nEveryone stays in sync, in real time.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: scheme.onSurfaceVariant, height: 1.4),
                  ),
                  const SizedBox(height: 36),
                  for (final (icon, label) in const [
                    (Icons.groups_2_outlined, 'Groups for trips, flats and dinners'),
                    (Icons.sync_rounded, 'Realtime sync across every phone'),
                    (Icons.handshake_outlined, 'Settle up in the fewest payments'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        IconTile(icon: icon, color: scheme.primary, size: 38),
                        const SizedBox(width: 14),
                        Expanded(child: Text(label)),
                      ]),
                    ),
                  const SizedBox(height: 32),
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        Icon(Icons.error_outline,
                            color: scheme.onErrorContainer, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style:
                                  TextStyle(color: scheme.onErrorContainer)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            dark ? const Color(0xFF1F1F1F) : Colors.white,
                        foregroundColor:
                            dark ? Colors.white : const Color(0xFF1F1F1F),
                        side: BorderSide(
                            color: dark
                                ? const Color(0xFF3C4043)
                                : const Color(0xFFDADCE0)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      onPressed: _busy ? null : _google,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2.5))
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                GoogleLogo(size: 22),
                                SizedBox(width: 12),
                                Text('Continue with Google'),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Free. We only use your name and email so friends can add you.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: scheme.onSurfaceVariant, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The multicolour Google "G", drawn so no image asset is needed.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 24});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GPainter());
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.2;
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, s - stroke, s - stroke);
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    double deg(double d) => d * math.pi / 180;
    // Arcs clockwise from the right-hand bar (0° = 3 o'clock).
    canvas.drawArc(rect, deg(-40), deg(-90), false, p(const Color(0xFFEA4335)));
    canvas.drawArc(rect, deg(-130), deg(-90), false, p(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, deg(140), deg(-95), false, p(const Color(0xFF34A853)));
    canvas.drawArc(rect, deg(45), deg(-45), false, p(const Color(0xFF4285F4)));
    // The horizontal bar.
    canvas.drawRect(
        Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2, stroke),
        Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
