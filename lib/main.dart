import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'content.dart';
import 'firebase_init.dart';
import 'ui/home_shell.dart';
import 'ui/login_page.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final error = await initFirebase();
  await Content.load();
  runApp(PlannerApp(startupError: error));
}

class PlannerApp extends StatelessWidget {
  final String? startupError;
  const PlannerApp({super.key, this.startupError});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'প্রোডাক্টিভ রমাদান প্ল্যানার',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: startupError != null ? SetupNeededPage(message: startupError!) : const AuthGate(),
    );
  }
}

class SetupNeededPage extends StatelessWidget {
  final String message;
  const SetupNeededPage({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.settings_suggest, size: 44, color: kGold),
                    const SizedBox(height: 12),
                    const Text('সেটআপ বাকি আছে', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kGreen)),
                    const SizedBox(height: 8),
                    Text(message, textAlign: TextAlign.center),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snap.data;
        if (user == null) return const LoginPage();
        return HomeShell(key: ValueKey(user.uid));
      },
    );
  }
}
