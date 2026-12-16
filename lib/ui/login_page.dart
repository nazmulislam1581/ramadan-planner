import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../db.dart';
import 'theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String _msg(FirebaseAuthException e) => switch (e.code) {
        'invalid-email' => 'ইমেইল ঠিকানাটি সঠিক নয়।',
        'user-disabled' => 'এই অ্যাকাউন্টটি বন্ধ করা আছে।',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'ইমেইল বা পাসওয়ার্ড ভুল হয়েছে।',
        'email-already-in-use' => 'এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট খোলা আছে। লগইন করুন।',
        'weak-password' => 'পাসওয়ার্ড অন্তত ৬ অক্ষরের হতে হবে।',
        'too-many-requests' => 'অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।',
        'network-request-failed' => 'ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না।',
        _ => 'সমস্যা হয়েছে (${e.code})। আবার চেষ্টা করুন।',
      };

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = FirebaseAuth.instance;
    try {
      if (_register) {
        final cred = await auth.createUserWithEmailAndPassword(email: _email.text.trim(), password: _pass.text);
        await cred.user?.updateDisplayName(_name.text.trim());
        await Db.createProfile(_name.text.trim(), _email.text.trim());
      } else {
        await auth.signInWithEmailAndPassword(email: _email.text.trim(), password: _pass.text);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _msg(e));
    } catch (e) {
      setState(() => _error = 'সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'পাসওয়ার্ড রিসেট করতে আগে উপরে আপনার ইমেইল লিখুন।');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$email ঠিকানায় পাসওয়ার্ড রিসেটের লিংক পাঠানো হয়েছে। Spam ফোল্ডারও দেখুন।')));
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _msg(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(22)),
                child: const Icon(Icons.nightlight_round, color: Colors.white, size: 46),
              ),
              const SizedBox(height: 14),
              const Text('প্রোডাক্টিভ রমাদান প্ল্যানার',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kGreen)),
              const SizedBox(height: 4),
              const Text('প্রতিদিনের সালাত, কুরআন আর আমলের হিসাব রাখুন',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: kMuted)),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(_register ? 'নতুন অ্যাকাউন্ট খুলুন' : 'লগইন করুন',
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: kGreen)),
                      const SizedBox(height: 16),
                      if (_register) ...[
                        TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(labelText: 'আপনার নাম', prefixIcon: Icon(Icons.person_outline)),
                          validator: (v) => (v ?? '').trim().isEmpty ? 'নাম লিখুন' : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: 'ইমেইল', prefixIcon: Icon(Icons.email_outlined)),
                        validator: (v) => (v ?? '').contains('@') ? null : 'সঠিক ইমেইল লিখুন',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pass,
                        obscureText: _hide,
                        autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'পাসওয়ার্ড',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _hide ? 'পাসওয়ার্ড দেখুন' : 'পাসওয়ার্ড লুকান',
                            icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                        validator: (v) => (v ?? '').length < 6 ? 'অন্তত ৬ অক্ষরের পাসওয়ার্ড দিন' : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!, style: const TextStyle(color: Color(0xFFB3261E))),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        child: _busy
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(_register ? 'অ্যাকাউন্ট খুলুন' : 'লগইন', style: const TextStyle(fontSize: 16)),
                      ),
                      if (!_register)
                        TextButton(onPressed: _busy ? null : _forgot, child: const Text('পাসওয়ার্ড ভুলে গেছেন?')),
                      const Divider(height: 24),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _register = !_register;
                                  _error = null;
                                }),
                        child: Text(_register ? 'আগে থেকে অ্যাকাউন্ট আছে? লগইন করুন' : 'নতুন? ইমেইল দিয়ে অ্যাকাউন্ট খুলুন'),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
