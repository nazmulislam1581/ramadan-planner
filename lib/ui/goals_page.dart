import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import 'theme.dart';
import 'widgets.dart';

/// লক্ষ্য, কুরআন খতম ট্র্যাকার, দোয়ার তালিকা আর "রমাদান শেষে" অংশ।
class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  Goals? _g;
  Object? _err;
  SaveState _save = SaveState.idle;
  late final AutoSaver _saver = AutoSaver(
    save: () => Db.saveGoals(_g!),
    onState: (s) {
      if (mounted) setState(() => _save = s);
    },
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final g = await Db.loadGoals();
      if (mounted) setState(() => _g = g);
    } catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  @override
  void dispose() {
    _saver.dispose();
    super.dispose();
  }

  void _change(VoidCallback f) {
    setState(f);
    _saver.schedule();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('লক্ষ্য ও ট্র্যাকার'), actions: [SaveChip(_save)]),
      body: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    if (_err != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('ডেটা লোড করা যায়নি। ইন্টারনেট সংযোগ দেখুন।'),
          const SizedBox(height: 10),
          FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
        ]),
      );
    }
    final g = _g;
    if (g == null) return const Center(child: CircularProgressIndicator());
    final wide = MediaQuery.sizeOf(context).width >= 760;
    Widget pair(Widget a, Widget b) => wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 12), b]);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionCard(
              title: 'এই রমাদানে আমার লক্ষ্য',
              icon: Icons.flag,
              child: Column(children: [
                for (var i = 0; i < 5; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextFormField(
                      initialValue: g.goals[i],
                      maxLength: 300,
                      decoration: InputDecoration(
                        counterText: '',
                        prefixIcon: CircleAvatar(
                          radius: 12,
                          backgroundColor: kGold,
                          child: Text(bn(i + 1), style: const TextStyle(color: Colors.white, fontSize: 13)),
                        ),
                        prefixIconConstraints: const BoxConstraints(minWidth: 44),
                        hintText: 'লক্ষ্য ${bn(i + 1)}',
                      ),
                      onChanged: (v) => _change(() => g.goals[i] = v),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'কুরআন খতম ট্র্যাকার (৩০ পারা)',
              icon: Icons.menu_book,
              trailing: Text('${bn(g.parasDone)}/৩০', style: const TextStyle(color: Colors.white)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('যে পারা শেষ হলো, সেটিতে ক্লিক করুন।', style: TextStyle(color: kMuted)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < 30; i++)
                    FilterChip(
                      label: SizedBox(width: 28, child: Text(bn(i + 1), textAlign: TextAlign.center)),
                      selected: g.paras[i],
                      showCheckmark: false,
                      selectedColor: kGreen2,
                      labelStyle: TextStyle(color: g.paras[i] ? Colors.white : kGreen, fontWeight: FontWeight.w700),
                      side: const BorderSide(color: kLine),
                      onSelected: (v) => _change(() => g.paras[i] = v),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            pair(
              SectionCard(
                title: 'আমার দোয়ার তালিকা',
                icon: Icons.nightlight_round,
                color: kGreen2,
                child: NoteField(
                  initial: g.duaList,
                  lines: 5,
                  hint: 'লাইলাতুল কদরের রাতগুলোর জন্য দোয়ার তালিকা আগেই লিখে রাখুন',
                  onChanged: (v) => _change(() => g.duaList = v),
                ),
              ),
              SectionCard(
                title: 'যাদের জন্য দোয়া করব',
                icon: Icons.people_outline,
                color: kGreen2,
                child: NoteField(initial: g.prayFor, lines: 5, onChanged: (v) => _change(() => g.prayFor = v)),
              ),
            ),
            const SizedBox(height: 22),
            const Row(children: [
              Icon(Icons.edit_note, color: kGreen),
              SizedBox(width: 8),
              Text('রমাদান শেষে', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kGreen)),
            ]),
            const Text('ঈদের আগে নিজের সাথে কিছুক্ষণ বসুন। কী পেলাম, কী ধরে রাখব, আর আগামীতে কী বদলাব।', style: TextStyle(color: kMuted)),
            const SizedBox(height: 10),
            SectionCard(
              title: 'আমার অর্জন',
              icon: Icons.star_border,
              child: NoteField(initial: g.achievements, lines: 4, onChanged: (v) => _change(() => g.achievements = v)),
            ),
            const SizedBox(height: 12),
            pair(
              SectionCard(
                title: 'আমার ইবাদত কেমন ছিল',
                icon: Icons.mosque,
                child: Column(children: [
                  for (var i = 0; i < 5; i++)
                    CheckRow(label: Goals.ibadahItems[i], value: g.ibadah[i], onChanged: (v) => _change(() => g.ibadah[i] = v)),
                ]),
              ),
              SectionCard(
                title: 'যে অভ্যাসগুলো ধরে রাখতে চাই',
                icon: Icons.checklist,
                child: Column(children: [
                  for (var i = 0; i < 5; i++)
                    CheckRow(label: Goals.habitItems[i], value: g.habits[i], onChanged: (v) => _change(() => g.habits[i] = v)),
                  for (var i = 0; i < 2; i++)
                    Row(children: [
                      SizedBox(
                        width: 36,
                        child: Checkbox(value: g.extraHabitsOn[i], activeColor: kGreen2, onChanged: (v) => _change(() => g.extraHabitsOn[i] = v ?? false)),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextFormField(
                          initialValue: g.extraHabits[i],
                          maxLength: 200,
                          decoration: const InputDecoration(hintText: 'নিজের একটি অভ্যাস লিখুন', counterText: ''),
                          onChanged: (v) => _change(() => g.extraHabits[i] = v),
                        ),
                      ),
                    ]),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'পরবর্তী রমাদান আমি যেভাবে কাটাতে চাই',
              icon: Icons.wb_twilight,
              color: kGreen2,
              child: NoteField(initial: g.nextRamadan, lines: 4, onChanged: (v) => _change(() => g.nextRamadan = v)),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'শাওয়ালের ছয় রোজা',
              icon: Icons.nightlight_round,
              color: kGold,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('যে ব্যক্তি রমাদানের রোজা রাখল, তারপর শাওয়ালের ছয়টি রোজা রাখল, সে যেন সারা বছর রোজা রাখল। [সহিহ মুসলিম ১১৬৪]'),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < 6; i++)
                    FilterChip(
                      avatar: Icon(Icons.nightlight_round, size: 18, color: g.shawwal[i] ? Colors.white : kGold),
                      label: Text('রোজা ${bn(i + 1)}'),
                      selected: g.shawwal[i],
                      showCheckmark: false,
                      selectedColor: kGold,
                      labelStyle: TextStyle(color: g.shawwal[i] ? Colors.white : kBrown, fontWeight: FontWeight.w700),
                      side: const BorderSide(color: Color(0xFFE2C68C)),
                      onSelected: (v) => _change(() => g.shawwal[i] = v),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 18),
            const ArabicText('رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنتَ السَّمِيعُ الْعَلِيمُ', size: 24),
            const Text('হে আমাদের রব! আমাদের পক্ষ থেকে কবুল করুন; নিশ্চয়ই আপনি সর্বশ্রোতা, সর্বজ্ঞ। [সূরা আল-বাকারা ২:১২৭]',
                textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
          ]),
        ),
      ),
    );
  }
}
