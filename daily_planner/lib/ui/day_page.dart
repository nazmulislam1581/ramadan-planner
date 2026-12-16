import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../content.dart';
import '../dates.dart';
import '../models.dart';
import '../prayer.dart';
import 'theme.dart';
import 'widgets.dart';

/// একটি তারিখের পাতা: উপরে তারিখ বদলানোর তীর, নিচে সব অংশ। যা লেখা হয়, নিজে থেকেই সংরক্ষণ হয়।
class DayPage extends StatefulWidget {
  final DateTime date;
  final Settings settings;
  final ValueChanged<DateTime> onDateChange;
  const DayPage({super.key, required this.date, required this.settings, required this.onDateChange});

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  DayEntry? _e;
  Object? _loadError;
  SaveState _save = SaveState.idle;
  late final AutoSaver _saver = AutoSaver(
    save: () => Db.saveDay(widget.date, _e!),
    onState: (s) {
      if (mounted) setState(() => _save = s);
    },
  );

  PrayerDay? _prayer;
  Object? _prayerError;
  ((int, int, int), bool)? _hijri;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPrayer();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _isToday) setState(() {});
    });
  }

  @override
  void didUpdateWidget(DayPage old) {
    super.didUpdateWidget(old);
    final a = old.settings, b = widget.settings;
    if (a.lat != b.lat || a.lng != b.lng || a.hijriOffset != b.hijriOffset) _loadPrayer();
  }

  Future<void> _loadPrayer() async {
    final s = widget.settings;
    setState(() => _prayerError = null);
    PrayerApi.hijriDate(widget.date, s.hijriOffset).then((h) {
      if (mounted) setState(() => _hijri = h);
    });
    try {
      final p = await PrayerApi.day(widget.date, s);
      if (mounted) setState(() => _prayer = p);
    } catch (e) {
      if (mounted) setState(() => _prayerError = e);
    }
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final e = await Db.loadDay(widget.date);
      if (mounted) setState(() => _e = e);
    } catch (err) {
      if (mounted) setState(() => _loadError = err);
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _saver.dispose();
    super.dispose();
  }

  void _change(VoidCallback f) {
    setState(f);
    _saver.schedule();
  }

  bool get _isToday => isoDate(widget.date) == isoDate(DateTime.now());

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.date,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'তারিখ বেছে নিন',
    );
    if (picked != null) widget.onDateChange(picked);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.date;
    final narrow = MediaQuery.sizeOf(context).width < 520;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        leading: IconButton(
          tooltip: 'আগের দিন',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => widget.onDateChange(d.subtract(const Duration(days: 1))),
        ),
        title: InkWell(
          onTap: _pickDate,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(_isToday ? 'আজ, ${bn(d.day)} ${bnMonths[d.month - 1]}' : '${bn(d.day)} ${bnMonths[d.month - 1]}', overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_drop_down),
            ]),
          ),
        ),
        actions: [
          if (!narrow) SaveChip(_save),
          if (!_isToday)
            TextButton(
              onPressed: () => widget.onDateChange(DateTime.now()),
              child: const Text('আজ', style: TextStyle(color: Colors.white, fontSize: 15)),
            ),
          IconButton(
            tooltip: 'পরের দিন',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => widget.onDateChange(d.add(const Duration(days: 1))),
          ),
        ],
        bottom: narrow && _save != SaveState.idle
            ? PreferredSize(
                preferredSize: const Size.fromHeight(24),
                child: Padding(padding: const EdgeInsets.only(bottom: 4), child: SaveChip(_save)),
              )
            : null,
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loadError != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_loadError', textAlign: TextAlign.center),
          const SizedBox(height: 10),
          FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
        ]),
      );
    }
    final e = _e;
    if (e == null) return const Center(child: CircularProgressIndicator());
    final s = widget.settings;
    final d = widget.date;
    final wide = MediaQuery.sizeOf(context).width >= 760;
    Widget pair(Widget a, Widget b) => wide
        ? IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ]))
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 12), b]);
    const gap = SizedBox(height: 12);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _header(e, s),
            gap,
            _prayerCard(s),
            gap,
            pair(_top3(e), _schedule(e)),
            gap,
            _salat(e),
            gap,
            pair(_amal(e), _naflQuran(e)),
            gap,
            pair(_habits(e, s), _body2(e, s)),
            gap,
            _todos(e),
            gap,
            pair(_verse('আজকের আয়াত', Icons.menu_book, Content.ayah(d)), _verse('আজকের দোয়া', Icons.volunteer_activism, Content.dua(d))),
            gap,
            _hadith(Content.hadith(d)),
            gap,
            _mood(e),
            gap,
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
                title: 'নোট',
                icon: Icons.edit_note,
                color: kGreen2,
                child: NoteField(
                  initial: e.notes,
                  hint: 'আজকের যেকোনো কথা, শিক্ষা বা ভাবনা',
                  onChanged: (v) => _change(() => e.notes = v),
                ),
              ),
            ),
            gap,
            SectionCard(
              title: 'আগামীকালের পরিকল্পনা',
              icon: Icons.wb_twilight,
              color: kGold,
              child: NoteField(
                initial: e.tomorrow,
                lines: 2,
                hint: 'কাল কী কী করবেন? কোথায় আজ ঘাটতি হয়েছে, কাল কীভাবে পূরণ করবেন?',
                onChanged: (v) => _change(() => e.tomorrow = v),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _header(DayEntry e, Settings s) {
    final d = widget.date;
    final p = e.percentFor(s.habits, s.waterGoal);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: kTint, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)),
      child: Row(children: [
        Container(
          width: 62,
          height: 62,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: kGreen, shape: BoxShape.circle, border: Border.all(color: kGoldLight, width: 3)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(bn(d.day), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1.1)),
            Text(bnWeekdaysShort[d.weekday - 1], style: const TextStyle(color: kGoldLight, fontSize: 12, height: 1.1)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${bnWeekday(d)}, ${bnFullDate(d)}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kGreen)),
            const SizedBox(height: 4),
            Wrap(spacing: 6, runSpacing: 6, children: [
              _chip(bnBangla(d), Colors.white, kGreen),
              _chip(_hijriText(d, s), kGoldLight, kBrown),
            ]),
          ]),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: 'আজকের পাতা কতটা পূর্ণ হয়েছে',
          child: SizedBox(
            width: 64,
            height: 64,
            child: Stack(alignment: Alignment.center, children: [
              CircularProgressIndicator(value: p, strokeWidth: 6, backgroundColor: Colors.white, color: kGold),
              Text('${bn((p * 100).round())}%', style: const TextStyle(fontWeight: FontWeight.w700, color: kBrown)),
            ]),
          ),
        ),
      ]),
    );
  }

  String _hijriText(DateTime d, Settings s) {
    final h = _hijri;
    if (h == null) return '${bnHijri(d, adjust: s.hijriOffset)} (আনুমানিক)';
    final (y, m, day) = h.$1;
    return '${bn(day)} ${hijriMonths[m - 1]} ${bn(y)} হিজরি${h.$2 ? '' : ' (আনুমানিক)'}';
  }

  // ---------- নামাজের সময় ----------

  Widget _prayerCard(Settings s) {
    final p = _prayer;
    Widget body;
    if (p == null) {
      body = _prayerError == null
          ? const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()))
          : Column(children: [
              const Text('নামাজের সময় আনা যায়নি। ইন্টারনেট সংযোগ দেখুন।', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              FilledButton.tonal(onPressed: _loadPrayer, child: const Text('আবার চেষ্টা করুন')),
            ]);
    } else {
      final now = DateTime.now();
      final today = _isToday;
      final cur = today ? p.currentWaqt(now) : null;
      final next = today ? p.next(now) : null;
      final forb = today ? p.forbiddenAt(now) : null;
      final t = p.times;
      String end(String k) => switch (k) {
            'fajr' => bnTime(t['sunrise']!.subtract(const Duration(minutes: 1))),
            'dhuhr' => bnTime(t['asr']!.subtract(const Duration(minutes: 1))),
            'asr' => bnTime(t['sunset']!.subtract(const Duration(minutes: 1))),
            'maghrib' => bnTime(t['isha']!.subtract(const Duration(minutes: 1))),
            'isha' => 'ফজরের আগ পর্যন্ত',
            _ => '',
          };
      final wide = MediaQuery.sizeOf(context).width >= 760;
      final timesCol = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final k in waqtKeys)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: cur == k ? kTint : null,
              borderRadius: BorderRadius.circular(8),
              border: cur == k ? Border.all(color: kGreen2) : null,
            ),
            child: Row(children: [
              SizedBox(
                width: 78,
                child: Text(waqtNames[k]!,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: k == 'sunrise' ? kMuted : kInk)),
              ),
              Expanded(
                child: Text(k == 'sunrise' ? bnTime(t[k]!) : '${bnTime(t[k]!)}  –  ${end(k)}',
                    style: TextStyle(fontSize: 14.5, color: k == 'sunrise' ? kMuted : kInk)),
              ),
              if (cur == k)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: kGreen2, borderRadius: BorderRadius.circular(99)),
                  child: const Text('এখন', style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
            ]),
          ),
      ]);
      final forbCol = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('নফল নামাজের নিষিদ্ধ সময় (আনুমানিক)',
            style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFB3261E), fontSize: 14.5)),
        const SizedBox(height: 6),
        for (final f in p.forbidden)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: forb?.label == f.label ? const Color(0xFFFDECEA) : const Color(0xFFFFF8F6),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: forb?.label == f.label ? const Color(0xFFB3261E) : const Color(0xFFF2D4CF)),
            ),
            child: Row(children: [
              const Icon(Icons.block, size: 16, color: Color(0xFFB3261E)),
              const SizedBox(width: 6),
              Expanded(child: Text(f.label, style: const TextStyle(fontSize: 14))),
              Text('${bnTime(f.from)} – ${bnTime(f.to)}', style: const TextStyle(fontSize: 13.5)),
            ]),
          ),
        const SizedBox(height: 6),
        const Text('এছাড়া ফজরের ফরজের পর সূর্যোদয় পর্যন্ত এবং আসরের ফরজের পর সূর্যাস্ত পর্যন্ত নফল নামাজ পড়া নিষেধ (সহিহ মুসলিম ৮২৭)।',
            style: TextStyle(fontSize: 12.5, color: kMuted)),
      ]);
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (forb != null)
          _banner(Icons.warning_amber, 'এখন নিষিদ্ধ সময়: ${forb.label} (${bnTime(forb.to)} পর্যন্ত)', const Color(0xFFFDECEA), const Color(0xFFB3261E))
        else if (next != null)
          _banner(Icons.alarm, 'পরের ওয়াক্ত: ${waqtNames[next.$1]} ${bnTime(next.$2)} (${_left(next.$2.difference(now))} বাকি)', kGoldLight, kBrown),
        if (forb != null || next != null) const SizedBox(height: 8),
        if (wide)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: timesCol),
              const SizedBox(width: 14),
              Expanded(child: forbCol),
            ]),
          )
        else ...[
          timesCol,
          const SizedBox(height: 12),
          forbCol,
        ],
      ]);
    }
    return SectionCard(
      title: 'নামাজের সময়',
      icon: Icons.access_time,
      trailing: Text(s.placeName, style: const TextStyle(color: Colors.white, fontSize: 14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        body,
        const SizedBox(height: 8),
        const Text('সূত্র: AlAdhan API (করাচি পদ্ধতি, হানাফি আসর), ইসলামিক ফাউন্ডেশনের সময়সূচির সাথে মেলানো। জায়গা বদলাতে সেটিংসে যান।',
            style: TextStyle(fontSize: 12, color: kMuted)),
      ]),
    );
  }

  String _left(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60;
    return h > 0 ? '${bn(h)} ঘণ্টা ${bn(m)} মিনিট' : '${bn(m < 1 ? 1 : m)} মিনিট';
  }

  Widget _banner(IconData icon, String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 14.5))),
        ]),
      );

  Widget _chip(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: kLine)),
        child: Text(t, style: TextStyle(fontSize: 13, color: fg, fontWeight: FontWeight.w700)),
      );

  // ---------- মূল কাজ ও সময়সূচি ----------

  Widget _top3(DayEntry e) => SectionCard(
        title: 'আজকের ৩টি মূল কাজ',
        icon: Icons.star_outline,
        color: kGold,
        trailing: Text('${bn(e.top3Done)}/${bn(e.filledTop3.length)}', style: const TextStyle(color: Colors.white, fontSize: 14)),
        child: Column(children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(
                  width: 36,
                  child: Checkbox(
                    value: e.top3[i].done,
                    activeColor: kGreen2,
                    onChanged: (v) => _change(() => e.top3[i].done = v ?? false),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: LineField(
                    initial: e.top3[i].text,
                    hint: 'মূল কাজ ${bn(i + 1)}',
                    onChanged: (v) => _change(() => e.top3[i].text = v),
                  ),
                ),
              ]),
            ),
          const SizedBox(height: 4),
          const Text('দিনের সবচেয়ে জরুরি তিনটি কাজ আগে ঠিক করে নিন।', style: TextStyle(fontSize: 13, color: kMuted)),
        ]),
      );

  Widget _schedule(DayEntry e) => SectionCard(
        title: 'সময়সূচি',
        icon: Icons.schedule,
        child: Column(children: [
          for (final k in scheduleSlots)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(
                  width: 82,
                  child: Text(scheduleNames[k]!, style: const TextStyle(fontWeight: FontWeight.w700, color: kGreen, fontSize: 14.5)),
                ),
                Expanded(
                  child: LineField(
                    initial: e.schedule[k]!,
                    hint: 'কী করবেন',
                    onChanged: (v) => _change(() => e.schedule[k] = v),
                  ),
                ),
              ]),
            ),
        ]),
      );

  // ---------- সালাত ----------

  Widget _salat(DayEntry e) {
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
        columnWidths: const {0: FlexColumnWidth(1.3), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1), 3: FlexColumnWidth(1)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(children: [
            const SizedBox(),
            for (final k in salatKinds)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(salatKindNames[k]!,
                    textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: kGreen, fontSize: 14)),
              ),
          ]),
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

  Widget _amal(DayEntry e) => SectionCard(
        title: 'দৈনিক আমল',
        icon: Icons.checklist,
        trailing: Text('${bn(e.amalCount)}/${bn(amalItems.length)}', style: const TextStyle(color: Colors.white, fontSize: 14)),
        child: Column(children: [
          for (var i = 0; i < amalItems.length; i++)
            CheckRow(label: amalItems[i], value: e.amal[i], onChanged: (v) => _change(() => e.amal[i] = v)),
        ]),
      );

  Widget _naflQuran(DayEntry e) => SectionCard(
        title: 'নফল ও কুরআন',
        icon: Icons.auto_awesome,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CheckRow(label: 'তাহাজ্জুদ', value: e.tahajjud, onChanged: (v) => _change(() => e.tahajjud = v)),
          CheckRow(label: 'বিতর', value: e.witr, onChanged: (v) => _change(() => e.witr = v)),
          CheckRow(label: 'চাশত / ইশরাক / অন্যান্য নফল', value: e.chasht, onChanged: (v) => _change(() => e.chasht = v)),
          const Divider(height: 22),
          Row(children: [
            const Icon(Icons.chrome_reader_mode_outlined, color: kGold, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('কুরআন তিলাওয়াত (পৃষ্ঠা)', style: TextStyle(fontSize: 15))),
            Stepper2(
              value: e.quranPages,
              max: 604,
              onChanged: (v) => _change(() => e.quranPages = v),
            ),
          ]),
          const SizedBox(height: 8),
          LineField(
            initial: e.quranNote,
            hint: 'কোন সূরা / কোথা থেকে কোথা পর্যন্ত',
            onChanged: (v) => _change(() => e.quranNote = v),
          ),
        ]),
      );

  // ---------- অভ্যাস, পানি, ঘুম ----------

  Widget _habits(DayEntry e, Settings s) => SectionCard(
        title: 'অভ্যাস',
        icon: Icons.repeat,
        color: kGreen2,
        trailing: Text('${bn(e.habitsDone(s.habits))}/${bn(s.habits.length)}', style: const TextStyle(color: Colors.white, fontSize: 14)),
        child: s.habits.isEmpty
            ? const Text('সেটিংস থেকে নিজের অভ্যাসগুলো যোগ করুন।', style: TextStyle(color: kMuted))
            : Column(children: [
                for (final h in s.habits)
                  CheckRow(label: h, value: e.habits[h] == true, onChanged: (v) => _change(() => e.habits[h] = v)),
              ]),
      );

  Widget _body2(DayEntry e, Settings s) {
    final goal = s.waterGoal > 0 ? s.waterGoal : 8;
    final glasses = e.water > goal ? e.water : goal;
    return SectionCard(
      title: 'পানি ও ঘুম',
      icon: Icons.water_drop_outlined,
      color: kGreen2,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('পানি: ${bn(e.water)} / ${bn(goal)} গ্লাস', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
          if (e.water >= goal) const Icon(Icons.check_circle, color: kGreen2, size: 20),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 2, runSpacing: 2, children: [
          for (var i = 0; i < glasses; i++)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: '${bn(i + 1)} গ্লাস',
              icon: Icon(i < e.water ? Icons.local_drink : Icons.local_drink_outlined,
                  color: i < e.water ? const Color(0xFF2B7BB9) : kLine, size: 26),
              onPressed: () => _change(() => e.water = e.water == i + 1 ? i : i + 1),
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'আরও এক গ্লাস',
            icon: const Icon(Icons.add_circle_outline, color: kMuted),
            onPressed: e.water >= 30 ? null : () => _change(() => e.water++),
          ),
        ]),
        const Divider(height: 22),
        Row(children: [
          const Icon(Icons.bedtime_outlined, color: kGold, size: 20),
          const SizedBox(width: 8),
          const Expanded(child: Text('গত রাতে ঘুম (ঘণ্টা)', style: TextStyle(fontSize: 15))),
          Stepper2(value: e.sleep, max: 16, onChanged: (v) => _change(() => e.sleep = v)),
        ]),
      ]),
    );
  }

  // ---------- টু-ডু ----------

  Widget _todos(DayEntry e) => SectionCard(
        title: 'কাজের তালিকা (টু-ডু)',
        icon: Icons.task_alt,
        trailing: e.todos.isEmpty
            ? null
            : Text('${bn(e.todosDone)}/${bn(e.todos.length)}', style: const TextStyle(color: Colors.white, fontSize: 14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < e.todos.length; i++)
            Row(children: [
              Expanded(
                child: CheckRow(
                  label: e.todos[i].text,
                  value: e.todos[i].done,
                  onChanged: (v) => _change(() => e.todos[i].done = v),
                ),
              ),
              IconButton(
                tooltip: 'বদলান',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 19, color: kMuted),
                onPressed: () => _editTodo(e, i),
              ),
              IconButton(
                tooltip: 'মুছুন',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 19, color: kMuted),
                onPressed: () => _change(() => e.todos.removeAt(i)),
              ),
            ]),
          if (e.todos.isNotEmpty) const SizedBox(height: 8),
          if (e.todos.length < 50)
            AddTaskField(onAdd: (t) => _change(() => e.todos.add(Task(t))))
          else
            const Text('একদিনে সর্বোচ্চ ৫০টি কাজ রাখা যায়।', style: TextStyle(color: kMuted)),
        ]),
      );

  Future<void> _editTodo(DayEntry e, int i) async {
    final c = TextEditingController(text: e.todos[i].text);
    final t = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('কাজটি বদলান'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 300,
          decoration: const InputDecoration(counterText: ''),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('ঠিক আছে')),
        ],
      ),
    );
    c.dispose();
    if (t != null && t.trim().isNotEmpty && i < e.todos.length) {
      _change(() => e.todos[i].text = t.trim());
    }
  }

  // ---------- আয়াত, দোয়া, হাদিস ----------

  Widget _verse(String title, IconData icon, Verse v) => SectionCard(
        title: title,
        icon: icon,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ArabicText(v.ar),
          const Ornament(),
          Text(v.bn, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15.5, height: 1.5)),
          const SizedBox(height: 6),
          Text('[${v.ref}]', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: kMuted)),
        ]),
      );

  Widget _hadith(Hadith h) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: kGoldLight, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2C68C))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const CircleAvatar(radius: 18, backgroundColor: kGold, child: Icon(Icons.format_quote, color: Colors.white, size: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('আজকের হাদিস', style: TextStyle(fontWeight: FontWeight.w700, color: kBrown, fontSize: 15.5)),
              const SizedBox(height: 4),
              Text(h.text, style: const TextStyle(fontSize: 15.5, height: 1.5)),
              const SizedBox(height: 4),
              Text('[${h.ref}]', style: const TextStyle(fontSize: 13, color: Color(0xFF6B5420))),
            ]),
          ),
        ]),
      );

  // ---------- মন ----------

  Widget _mood(DayEntry e) {
    const icons = [
      Icons.sentiment_very_dissatisfied,
      Icons.sentiment_dissatisfied,
      Icons.sentiment_neutral,
      Icons.sentiment_satisfied,
      Icons.sentiment_very_satisfied,
    ];
    return SectionCard(
      title: 'আজ মন কেমন ছিল?',
      icon: Icons.mood,
      color: kGreen2,
      child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        for (var i = 1; i <= 5; i++)
          ChoiceChip(
            avatar: Icon(icons[i - 1], color: e.mood == i ? Colors.white : kGold),
            label: Text(moodNames[i]),
            selected: e.mood == i,
            selectedColor: kGreen2,
            labelStyle: TextStyle(color: e.mood == i ? Colors.white : kInk, fontFamily: kBnFont),
            showCheckmark: false,
            onSelected: (_) => _change(() => e.mood = e.mood == i ? 0 : i),
          ),
      ]),
    );
  }
}

/// এক লাইনের লেখার ঘর।
class LineField extends StatefulWidget {
  final String initial;
  final String hint;
  final ValueChanged<String> onChanged;
  const LineField({super.key, required this.initial, required this.onChanged, this.hint = ''});

  @override
  State<LineField> createState() => _LineFieldState();
}

class _LineFieldState extends State<LineField> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        maxLength: 300,
        decoration: InputDecoration(hintText: widget.hint, counterText: ''),
        onChanged: widget.onChanged,
      );
}

/// নতুন কাজ যোগ করার ঘর।
class AddTaskField extends StatefulWidget {
  final ValueChanged<String> onAdd;
  const AddTaskField({super.key, required this.onAdd});

  @override
  State<AddTaskField> createState() => _AddTaskFieldState();
}

class _AddTaskFieldState extends State<AddTaskField> {
  final _c = TextEditingController();
  final _f = FocusNode();

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  void _add() {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    widget.onAdd(t);
    _c.clear();
    _f.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: TextField(
            controller: _c,
            focusNode: _f,
            maxLength: 300,
            decoration: const InputDecoration(hintText: 'নতুন কাজ লিখে Enter চাপুন', counterText: '', prefixIcon: Icon(Icons.add)),
            onSubmitted: (_) => _add(),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.tonal(onPressed: _add, child: const Text('যোগ করুন')),
      ]);
}

/// − সংখ্যা + বাটন।
class Stepper2 extends StatelessWidget {
  final int value, max;
  final ValueChanged<int> onChanged;
  const Stepper2({super.key, required this.value, required this.onChanged, this.max = 99});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'কমান',
          icon: const Icon(Icons.remove_circle_outline, color: kGreen2),
          onPressed: value <= 0 ? null : () => onChanged(value - 1),
        ),
        SizedBox(
          width: 34,
          child: Text(bn(value), textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'বাড়ান',
          icon: const Icon(Icons.add_circle_outline, color: kGreen2),
          onPressed: value >= max ? null : () => onChanged(value + 1),
        ),
      ]);
}
