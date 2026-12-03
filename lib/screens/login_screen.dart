import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/phone.dart';
import '../services/repo.dart';

/// Free sign-in: mobile number + password. Each number can be registered
/// only once; registering a taken number asks you to sign in instead.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _ccCtrl = TextEditingController(text: '+91');
  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pass2Ctrl = TextEditingController();

  bool _register = false;
  bool _busy = false;
  bool _showPass = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_ccCtrl, _phoneCtrl, _nameCtrl, _passCtrl, _pass2Ctrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = normalizePhone(_ccCtrl.text, _phoneCtrl.text);
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();
    String? error;
    if (phone == null) {
      error = 'Enter a valid mobile number';
    } else if (_register && name.isEmpty) {
      error = 'Enter your name';
    } else if (pass.length < 6) {
      error = 'Password must be at least 6 characters';
    } else if (_register && pass != _pass2Ctrl.text) {
      error = 'Passwords don\'t match';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await Repo.instance.register(phone!, pass, name);
      } else {
        await Repo.instance.signIn(phone!, pass);
      }
      // AuthGate switches to the home screen automatically.
    } on PhoneTakenException catch (e) {
      setState(() {
        _register = false;
        _error = e.toString();
      });
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(FirebaseAuthException e) => switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'invalid-email' =>
          'Wrong mobile number or password. New here? Tap "Create account".',
        'weak-password' => 'Choose a stronger password (6+ characters).',
        'too-many-requests' =>
          'Too many attempts. Please wait a few minutes and try again.',
        'network-request-failed' => 'No internet connection.',
        'operation-not-allowed' => 'Email/Password sign-in is turned off in '
            'the Firebase console (Authentication → Sign-in method).',
        _ => e.message ?? 'Something went wrong (${e.code}).',
      };

  void _toggleMode() => setState(() {
        _register = !_register;
        _error = null;
      });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [scheme.primary, scheme.tertiary],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Icon(Icons.call_split_rounded,
                            size: 42, color: scheme.onPrimary),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _register ? 'Create your account' : 'Welcome back',
                      textAlign: TextAlign.center,
                      style: text.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _register
                          ? 'One account per mobile number.'
                          : 'Sign in with your mobile number.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 28),
                    if (_register) ...[
                      TextField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                        decoration: const InputDecoration(
                            hintText: 'Your name',
                            prefixIcon: Icon(Icons.person_outline)),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(children: [
                      SizedBox(
                        width: 84,
                        child: TextField(
                          controller: _ccCtrl,
                          keyboardType: TextInputType.phone,
                          textAlign: TextAlign.center,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[+0-9]'))
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          autofillHints: const [
                            AutofillHints.telephoneNumberNational
                          ],
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(12),
                          ],
                          decoration: const InputDecoration(
                              hintText: 'Mobile number',
                              prefixIcon: Icon(Icons.phone_iphone_rounded)),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      autofillHints: [
                        _register
                            ? AutofillHints.newPassword
                            : AutofillHints.password
                      ],
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_showPass
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                          onPressed: () =>
                              setState(() => _showPass = !_showPass),
                        ),
                      ),
                      onSubmitted: (_) => _register ? null : _submit(),
                    ),
                    if (_register) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pass2Ctrl,
                        obscureText: !_showPass,
                        decoration: const InputDecoration(
                            hintText: 'Confirm password',
                            prefixIcon: Icon(Icons.lock_outline)),
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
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
                                style: TextStyle(
                                    color: scheme.onErrorContainer)),
                          ),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white))
                          : Text(_register ? 'Create account' : 'Sign in'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_register
                            ? 'Already registered?'
                            : 'New to Expense Split?'),
                        TextButton(
                          onPressed: _busy ? null : _toggleMode,
                          child:
                              Text(_register ? 'Sign in' : 'Create account'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
