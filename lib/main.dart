import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'services/ads.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/name_screen.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Keep a local cache so the app works offline and syncs when back online.
  FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: true);
  await ThemeController.load();
  Ads.init(); // AdMob; not awaited so start-up stays fast
  // Draw behind the status and navigation bars (edge-to-edge).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const HisaabApp());
}

class HisaabApp extends StatelessWidget {
  const HisaabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) => MaterialApp(
        title: 'Hisaab',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: messengerKey,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        themeAnimationDuration: const Duration(milliseconds: 300),
        // Status / navigation bar icons follow the current theme.
        builder: (context, child) {
          final theme = Theme.of(context);
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle(theme.brightness,
                theme.navigationBarTheme.backgroundColor ?? theme.colorScheme.surface),
            child: child!,
          );
        },
        home: const AuthGate(),
      ),
    );
  }
}

/// Mobile-number login -> (first time) your name -> home.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final user = snap.data;
        // Users from the earlier anonymous version must register a number.
        if (user == null || user.isAnonymous) {
          return const LoginScreen();
        }
        if ((user.displayName ?? '').trim().isEmpty) {
          return const NameScreen();
        }
        return const HomeScreen();
      },
    );
  }
}
