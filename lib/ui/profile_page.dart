import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import 'calendar_page.dart' show bnDate;
import 'theme.dart';
import 'widgets.dart';

class ProfilePage extends StatefulWidget {
  final UserProfile profile;
  const ProfilePage({super.key, required this.profile});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController _name = TextEditingController(text: widget.profile.name);
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.profile.startDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      helpText: 'প্রথম রোজার তারিখ বেছে নিন',
    );
    if (picked == null) return;
    await _run(() => Db.updateProfile(ramadanStart: _iso(picked)), 'প্রথম রোজার তারিখ সংরক্ষণ হয়েছে।');
  }

  Future<void> _run(Future<void> Function() f, String ok) async {
    setState(() => _busy = true);
    try {
      await f();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok)));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('সংরক্ষণ হয়নি: ${e.message}')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('সংরক্ষণ হয়নি। ইন্টারনেট সংযোগ দেখুন।')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final start = p.startDate;
    return Scaffold(
      appBar: AppBar(title: const Text('প্রোফাইল')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionCard(
                title: 'আমার তথ্য',
                icon: Icons.person,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(controller: _name, decoration: const InputDecoration(labelText: 'নাম')),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonal(
                      onPressed: _busy ? null : () => _run(() => Db.updateProfile(name: _name.text.trim()), 'নাম সংরক্ষণ হয়েছে।'),
                      child: const Text('নাম সংরক্ষণ'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('ইমেইল: ${p.email}', style: const TextStyle(color: kMuted)),
                ]),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'রমাদানের প্রথম রোজা',
                icon: Icons.event,
                color: kGold,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(
                    start == null ? 'এখনো তারিখ দেওয়া হয়নি।' : 'প্রথম রোজা: ${bnDate(start)} ${bn(start.year)}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text('চাঁদ দেখার উপর নির্ভর করে রমাদান শুরু হয়। আপনার এলাকায় যেদিন প্রথম রোজা, সেই তারিখটি দিন। '
                      'এর উপর ভিত্তি করে "আজ" ট্যাবে সঠিক দিনের পাতা খুলবে।', style: TextStyle(color: kMuted)),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _pickStart,
                      icon: const Icon(Icons.edit_calendar),
                      label: Text(start == null ? 'তারিখ দিন' : 'তারিখ বদলান'),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              const SectionCard(
                title: 'আপনার ডেটা',
                icon: Icons.lock_outline,
                color: kGreen2,
                child: Text('আপনার প্ল্যানারের সব তথ্য naaj.com.bd সার্ভারে শুধু আপনার অ্যাকাউন্টে থাকে। অন্য কোনো ইউজার এটি দেখতে পারে না।'),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () => Auth.instance.signOut(),
                icon: const Icon(Icons.logout),
                label: const Text('লগআউট'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
