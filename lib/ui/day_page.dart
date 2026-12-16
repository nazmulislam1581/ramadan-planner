import 'package:flutter/material.dart';

import '../content.dart';
import '../db.dart';
import '../models.dart';
import 'theme.dart';
import 'widgets.dart';

/// একটি দিনের পাতা: আয়াত, দোয়া, হাদিস, সালাত, কুরআন, আমল, চ্যালেঞ্জ আর নোট।
/// প্রতিটি পরিবর্তন নিজে থেকেই সংরক্ষণ হয়।
class DayPage extends StatefulWidget {
  final int day;
  final Widget? banner;
  const DayPage({super.key, required this.day, this.banner});

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  DayEntry? _e;
  Object? _loadError;
  SaveState _save = SaveState.idle;
  late final AutoSaver _saver = AutoSaver(
    save: () => Db.saveDay(widget.day, _e!),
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
    setState(() => _loadError = null);
    try {
      final e = await Db.loadDay(widget.day);
      if (mounted) setState(() => _e = e);
    } catch (err) {
      if (mounted) setState(() => _loadError = err);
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
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: canPop,
        title: Text('${bn(widget.day)} রমাদান'),
        actions: [SaveChip(_save)],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loadError != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('পাতাটি লোড করা যায়নি। ইন্টারনেট সংযোগ দেখুন।'),
          const SizedBox(height: 10),
          FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
        ]),
      );
    }
    final e = _e;
    if (e == null) return const Center(child: CircularProgressIndicator());
    final c = Content.day(widget.day);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    Widget pair(Widget a, Widget b) => wide
        ? IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ]))
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 12), b]);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (widget.banner != null) ...[widget.banner!, const SizedBox(height: 12)],
            _header(e),
            const SizedBox(height: 12),
            pair(
              _textCard('আজকের আয়াত', Icons.menu_book, c.ayahAr, c.ayahBn, c.ayahRef),
              _textCard('আজকের দোয়া', Icons.nightlight_round, c.duaAr, c.duaBn, c.duaRef),
            ),
            const SizedBox(height: 12),
            _hadith(c),
            const SizedBox(height: 12),
            pair(_roza(e, c), _nafl(e)),
            const SizedBox(height: 12),
            _salat(e),
            const SizedBox(height: 12),
            pair(_quran(e), _amal(e, wide)),
            const SizedBox(height: 12),
            pair(
              SectionCard(
                title: 'আজ আমি কৃতজ্ঞ',
                icon: Icons.favorite_border,
                color: kGreen2,
                child: NoteField(
                  initial: e.grateful,
                  hint: 'আজ কোন কোন নিয়ামতের জন্য আল্লাহর কাছে কৃতজ্ঞ?',
                  onChanged: (v) => _change(() => e.grateful = v),
                ),
              ),
              SectionCard(
                title: 'আগামীকাল যা আরও ভালো করব',
                icon: Icons.wb_twilight,
                color: kGreen2,
                child: NoteField(
                  initial: e.better,
                  hint: 'আজ যেখানে ঘাটতি হয়েছে, কাল কীভাবে পূরণ করবেন?',
                  onChanged: (v) => _change(() => e.better = v),
                ),
              ),
            ),
            if (widget.day >= 20) ...[
              const SizedBox(height: 14),
              const Text("শেষ দশকের দোয়া: আল্লাহুম্মা ইন্নাকা আফুউউন তুহিব্বুল আফওয়া ফা'ফু আন্নি",
                  textAlign: TextAlign.center, style: TextStyle(color: kGreen, fontSize: 14.5)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _header(DayEntry e) {
    final day = widget.day;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: kTint, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)),
      child: Row(children: [
        Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: kGreen, shape: BoxShape.circle, border: Border.all(color: kGoldLight, width: 3)),
          child: Text(bn(day), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${bn(day)} রমাদান', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kGreen)),
            const SizedBox(height: 4),
            Wrap(spacing: 6, runSpacing: 6, children: [
              _chip('${decadeName(day)} · দিন ${bn(day)} / ৩০', Colors.white, kGreen),
              if (isOddNightEve(day)) _chip('★ আজ রাত ${bn(day + 1)}তম রাত · লাইলাতুল কদর তালাশ করুন', kGoldLight, kBrown),
            ]),
          ]),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: e.percent, strokeWidth: 6, backgroundColor: Colors.white, color: kGold),
            Text('${bn((e.percent * 100).round())}%', style: const TextStyle(fontWeight: FontWeight.w700, color: kBrown)),
          ]),
        ),
      ]),
    );
  }

  Widget _chip(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: kLine)),
        child: Text(t, style: TextStyle(fontSize: 13, color: fg, fontWeight: FontWeight.w700)),
      );

  Widget _textCard(String title, IconData icon, String ar, String bnText, String ref) => SectionCard(
        title: title,
        icon: icon,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ArabicText(ar),
          const Ornament(),
          Text(bnText, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15.5, height: 1.5)),
          const SizedBox(height: 6),
          Text('[$ref]', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: kMuted)),
        ]),
      );

  Widget _hadith(DayContent c) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: kGoldLight, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2C68C))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const CircleAvatar(radius: 18, backgroundColor: kGold, child: Icon(Icons.format_quote, color: Colors.white, size: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('আজকের হাদিস', style: TextStyle(fontWeight: FontWeight.w700, color: kBrown, fontSize: 15.5)),
              const SizedBox(height: 4),
              Text(c.hadith, style: const TextStyle(fontSize: 15.5, height: 1.5)),
              const SizedBox(height: 4),
              Text('[${c.hadithRef}]', style: const TextStyle(fontSize: 13, color: Color(0xFF6B5420))),
            ]),
          ),
        ]),
      );

  Widget _roza(DayEntry e, DayContent c) => SectionCard(
        title: 'রোজা ও আজকের চ্যালেঞ্জ',
        icon: Icons.flag_outlined,
        color: kGold,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CheckRow(label: 'আজ রোজা রেখেছি', value: e.fasted, onChanged: (v) => _change(() => e.fasted = v)),
          const Divider(),
          CheckRow(label: c.challenge, value: e.challenge, onChanged: (v) => _change(() => e.challenge = v)),
        ]),
      );

  Widget _nafl(DayEntry e) => SectionCard(
        title: 'নফল ইবাদত',
        icon: Icons.auto_awesome,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: CheckRow(label: 'তারাবিহ', value: e.tarawih, onChanged: (v) => _change(() => e.tarawih = v))),
            SizedBox(
              width: 110,
              child: TextFormField(
                initialValue: e.tarawihRakat == 0 ? '' : bn(e.tarawihRakat),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'রাকাত'),
                onChanged: (v) => _change(() => e.tarawihRakat = parseNum(v) ?? 0),
              ),
            ),
          ]),
          CheckRow(label: 'তাহাজ্জুদ', value: e.tahajjud, onChanged: (v) => _change(() => e.tahajjud = v)),
          CheckRow(label: 'বিতর', value: e.witr, onChanged: (v) => _change(() => e.witr = v)),
          CheckRow(label: 'চাশত / অন্যান্য নফল', value: e.chasht, onChanged: (v) => _change(() => e.chasht = v)),
        ]),
      );

  Widget _salat(DayEntry e) {
    TableRow head() => TableRow(children: [
          const SizedBox(),
          for (final k in salatKinds)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(k == 'jamaat' ? 'জামাতে / প্রথম ওয়াক্তে' : salatKindNames[k]!,
                  textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: kGreen, fontSize: 14)),
            ),
        ]);
    const icons = {
      'fajr': Icons.wb_twilight,
      'zuhr': Icons.wb_sunny,
      'asr': Icons.wb_sunny_outlined,
      'maghrib': Icons.nights_stay_outlined,
      'isha': Icons.dark_mode_outlined,
    };
    return SectionCard(
      title: 'সালাত ট্র্যাকার',
      icon: Icons.mosque,
      trailing: Text('ফরজ ${bn(e.fardCount)}/৫', style: const TextStyle(color: Colors.white, fontSize: 14)),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(1.3), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1), 3: FlexColumnWidth(1.3)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          head(),
          for (final p in prayers)
            TableRow(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: kTint))),
              children: [
                Row(children: [
                  Icon(icons[p], size: 19, color: kGold),
                  const SizedBox(width: 6),
                  Text(prayerNames[p]!, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                ]),
                for (final k in salatKinds)
                  Center(
                    child: Checkbox(
                      value: e.salat[p]![k],
                      activeColor: kGreen2,
                      shape: const CircleBorder(),
                      onChanged: (v) => _change(() => e.salat[p]![k] = v ?? false),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _quran(DayEntry e) {
    Widget f(String label, String init, ValueChanged<String> on, {bool number = false}) => TextFormField(
          initialValue: init,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(labelText: label),
          onChanged: on,
        );
    return SectionCard(
      title: 'কুরআন তিলাওয়াত',
      icon: Icons.chrome_reader_mode_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        f('সূরা', e.surah, (v) => _change(() => e.surah = v)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: f('পারা', e.para, (v) => _change(() => e.para = v))),
          const SizedBox(width: 10),
          Expanded(
              child: f('কত পৃষ্ঠা পড়েছি', e.pages == 0 ? '' : bn(e.pages), (v) => _change(() => e.pages = parseNum(v) ?? 0),
                  number: true)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: f('আয়াত থেকে', e.fromAyah, (v) => _change(() => e.fromAyah = v))),
          const SizedBox(width: 10),
          Expanded(child: f('আয়াত পর্যন্ত', e.toAyah, (v) => _change(() => e.toAyah = v))),
        ]),
        const SizedBox(height: 6),
        CheckRow(label: 'অর্থসহ পড়েছি', value: e.meaning, onChanged: (v) => _change(() => e.meaning = v)),
        CheckRow(label: 'তাফসির পড়েছি', value: e.tafsir, onChanged: (v) => _change(() => e.tafsir = v)),
      ]),
    );
  }

  Widget _amal(DayEntry e, bool wide) => SectionCard(
        title: 'দৈনিক আমল চেকলিস্ট',
        icon: Icons.checklist,
        trailing: Text('${bn(e.amalCount)}/১২', style: const TextStyle(color: Colors.white, fontSize: 14)),
        child: Column(children: [
          for (var i = 0; i < amalItems.length; i++)
            CheckRow(label: amalItems[i], value: e.amal[i], onChanged: (v) => _change(() => e.amal[i] = v)),
        ]),
      );
}
