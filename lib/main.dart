import 'package:flutter/material.dart';

import 'api.dart';
import 'content.dart';
import 'ui/home_shell.dart';
import 'ui/login_page.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Content.load();
  runApp(const PlannerApp());
  await Auth.instance.init();
}

class PlannerApp extends StatelessWidget {
  const PlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'প্রোডাক্টিভ রমাদান প্ল্যানার',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Auth.instance,
      builder: (context, _) {
        final auth = Auth.instance;
        if (!auth.ready) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (auth.token != null && auth.profile == null && auth.bootError != null) {
          return ConnectionErrorPage(message: auth.bootError!);
        }
        if (!auth.signedIn) return const LoginPage();
        return HomeShell(key: ValueKey(auth.profile!.email));
      },
    );
  }
}

class ConnectionErrorPage extends StatelessWidget {
  final String message;
  const ConnectionErrorPage({super.key, required this.message});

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
                    const Icon(Icons.cloud_off, size: 44, color: kGold),
                    const SizedBox(height: 12),
                    const Text('সার্ভারে পৌঁছানো যাচ্ছে না',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kGreen)),
                    const SizedBox(height: 8),
                    Text(message, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => Auth.instance.retry(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('আবার চেষ্টা করুন'),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
