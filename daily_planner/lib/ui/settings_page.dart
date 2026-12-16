import 'package:flutter/material.dart';

import '../api.dart';
import '../dates.dart';
import '../models.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _name = TextEditingController(text: Auth.instance.profile?.name ?? '');
  final _newHabit = TextEditingController();
  late Settings _s = Settings.fromMap(Db.settings.value!.toMap());
  SaveState _save = SaveState.idle;
  bool _busy = false;
  late final AutoSaver _saver = AutoSaver(
    save: () => Db.saveSettings(_s),
    onState: (st) {
      if (mounted) setState(() => _save = st);
    },
  );

  @override
  void dispose() {
    _saver.dispose();
    _name.dispose();
    _newHabit.dispose();
    super.dispose();
  }

  void _change(VoidCallback f) {
    setState(f);
    _saver.schedule();
  }

  void _addHabit() {
    final t = _newHabit.text.trim();
    if (t.isEmpty || _s.habits.contains(t) || _s.habits.length >= 10) return;
    _change(() => _s.habits.add(t));
    _newHabit.clear();
  }

  Future<void> _saveName() async {
    final n = _name.text.trim();
    if (n.isEmpty) return;
    setState(() => _busy = true);
    try {
      await Auth.instance.updateName(n);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('নাম সংরক্ষণ হয়েছে।')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('সংরক্ষণ হয়নি: ${e.message}')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Auth.instance.profile;
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('সেটিংস'), actions: [SaveChip(_save)]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionCard(
                title: 'আমার তথ্য',
                icon: Icons.person,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(controller: _name, maxLength: 100, decoration: const InputDecoration(labelText: 'নাম', counterText: '')),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonal(onPressed: _busy ? null : _saveName, child: const Text('নাম সংরক্ষণ')),
                  ),
                  const SizedBox(height: 6),
                  Text('ইমেইল: ${p?.email ?? ''}', style: const TextStyle(color: kMuted)),
                ]),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'আমার অভ্যাসগুলো',
                icon: Icons.repeat,
                color: kGreen2,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('প্রতিদিন যে অভ্যাসগুলোর হিসাব রাখতে চান (সর্বোচ্চ ১০টি)।', style: TextStyle(color: kMuted, fontSize: 13.5)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < _s.habits.length; i++)
                    Row(children: [
                      const Icon(Icons.check_box_outlined, color: kGreen2, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_s.habits[i], style: const TextStyle(fontSize: 15))),
                      IconButton(
                        tooltip: 'উপরে',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.arrow_upward, size: 18),
                        onPressed: i == 0
                            ? null
                            : () => _change(() {
                                  final h = _s.habits.removeAt(i);
                                  _s.habits.insert(i - 1, h);
                                }),
                      ),
                      IconButton(
                        tooltip: 'মুছুন',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline, size: 19),
                        onPressed: () => _change(() => _s.habits.removeAt(i)),
                      ),
                    ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _newHabit,
                        maxLength: 60,
                        decoration: const InputDecoration(hintText: 'নতুন অভ্যাস, যেমন: সকালে হাঁটা', counterText: ''),
                        onSubmitted: (_) => _addHabit(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(onPressed: _s.habits.length >= 10 ? null : _addHabit, child: const Text('যোগ করুন')),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'পানি ও হিজরি তারিখ',
                icon: Icons.tune,
                color: kGold,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const Expanded(child: Text('প্রতিদিনের পানির লক্ষ্য (গ্লাস)', style: TextStyle(fontSize: 15))),
                    _stepper(_s.waterGoal, 0, 20, (v) => _change(() => _s.waterGoal = v)),
                  ]),
                  const Divider(height: 22),
                  Row(children: [
                    const Expanded(child: Text('হিজরি তারিখ সমন্বয় (দিন)', style: TextStyle(fontSize: 15))),
                    _stepper(_s.hijriAdjust, -3, 3, (v) => _change(() => _s.hijriAdjust = v), signed: true),
                  ]),
                  const SizedBox(height: 4),
                  Text('আজ দেখাচ্ছে: ${bnHijri(today, adjust: _s.hijriAdjust)}। আপনার এলাকার চাঁদ দেখার সাথে না মিললে এখান থেকে ঠিক করুন।',
                      style: const TextStyle(color: kMuted, fontSize: 13.5)),
                ]),
              ),
              const SizedBox(height: 12),
              const SectionCard(
                title: 'আপনার ডেটা',
                icon: Icons.lock_outline,
                color: kGreen2,
                child: Text('আপনার প্ল্যানারের সব তথ্য সার্ভারে শুধু আপনার অ্যাকাউন্টে থাকে। অন্য কোনো ইউজার এটি দেখতে পারে না।'),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () async {
                  await _saver.flush();
                  await Auth.instance.signOut();
                },
                icon: const Icon(Icons.logout),
                label: const Text('লগআউট'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _stepper(int value, int min, int max, ValueChanged<int> on, {bool signed = false}) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: 'কমান',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_circle_outline, color: kGreen2),
          onPressed: value <= min ? null : () => on(value - 1),
        ),
        SizedBox(
          width: 34,
          child: Text(signed && value > 0 ? '+${bn(value)}' : (value < 0 ? '-${bn(-value)}' : bn(value)),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        IconButton(
          tooltip: 'বাড়ান',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_circle_outline, color: kGreen2),
          onPressed: value >= max ? null : () => on(value + 1),
        ),
      ]);
}
