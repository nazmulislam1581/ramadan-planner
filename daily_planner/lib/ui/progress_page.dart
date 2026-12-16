import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../dates.dart';
import '../models.dart';
import 'calendar_page.dart' show percentColor;
import 'theme.dart';
import 'widgets.dart';

/// গত ৭ বা ৩০ দিনের হিসাব।
class ProgressPage extends StatefulWidget {
  final Settings settings;
  const ProgressPage({super.key, required this.settings});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  int _span = 7;
  Map<String, DayEntry>? _days;
  Object? _error;
  StreamSubscription<String>? _sub;

  DateTime get _end => dateOnly(DateTime.now());
  DateTime get _start => _end.subtract(const Duration(days: 120));

  @override
  void initState() {
    super.initState();
    _load();
    _sub = Db.changes.stream.listen((_) {
      if (mounted && _days != null) setState(() => _days = Db.cached(_start, _end));
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await Db.range(_start, _end);
      if (mounted) setState(() => _days = d);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('অগ্রগতি'),
        actions: [IconButton(tooltip: 'নতুন করে আনুন', onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      body: _error != null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$_error', textAlign: TextAlign.center),
                const SizedBox(height: 8),
                FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
              ]),
            )
          : _days == null
              ? const Center(child: CircularProgressIndicator())
              : _content(_days!),
    );
  }

  Widget _content(Map<String, DayEntry> days) {
    final s = widget.settings;
    final n = _span;
    final r = Summary.of(days, _end, n, s);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    Widget pair(Widget a, Widget b) => wide
        ? IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ]))
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 12), b]);
    final avgSleep = r.sleepDays == 0 ? '-' : bn((r.sleepSum / r.sleepDays).toStringAsFixed(1));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 7, label: Text('গত ৭ দিন')),
                  ButtonSegment(value: 30, label: Text('গত ৩০ দিন')),
                ],
                selected: {_span},
                onSelectionChanged: (v) => setState(() => _span = v.first),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _stat(Icons.local_fire_department, '${bn(r.fardStreak)} দিন', 'টানা ৫ ওয়াক্ত ফরজ'),
              _stat(Icons.mosque, '${bn(_pct(r.fard, n * 5))}%', 'ফরজ সালাত'),
              _stat(Icons.groups, '${bn(_pct(r.jamaat, n * 5))}%', 'জামাতে সালাত'),
              _stat(Icons.chrome_reader_mode_outlined, '${bn(r.quranPages)} পৃষ্ঠা', 'কুরআন তিলাওয়াত'),
              _stat(Icons.star_outline, r.top3Total == 0 ? '-' : '${bn(_pct(r.top3Done, r.top3Total))}%', 'মূল কাজ শেষ'),
              _stat(Icons.bedtime_outlined, '$avgSleep ঘণ্টা', 'গড় ঘুম'),
            ]),
            const SizedBox(height: 14),
            _chart(days, s),
            const SizedBox(height: 14),
            pair(
              SectionCard(
                title: 'ইবাদত',
                icon: Icons.mosque,
                child: Column(children: [
                  ProgressRow(label: 'ফরজ সালাত (ওয়াক্ত)', value: r.fard, total: n * 5),
                  ProgressRow(label: 'জামাতে সালাত (ওয়াক্ত)', value: r.jamaat, total: n * 5, color: kGold),
                  ProgressRow(label: 'দৈনিক আমল', value: r.amal, total: n * amalItems.length),
                ]),
              ),
              SectionCard(
                title: 'অভ্যাস ও স্বাস্থ্য',
                icon: Icons.repeat,
                color: kGreen2,
                child: Column(children: [
                  for (final h in s.habits) ProgressRow(label: h, value: r.habit[h] ?? 0, total: n),
                  if (s.waterGoal > 0)
                    ProgressRow(label: 'পানির লক্ষ্য পূরণ (দিন)', value: r.waterDays, total: n, color: const Color(0xFF2B7BB9)),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            _moods(r),
          ]),
        ),
      ),
    );
  }

  int _pct(int a, int b) => b == 0 ? 0 : (a * 100 / b).round();

  Widget _stat(IconData icon, String value, String label) => Container(
        width: 150,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLine)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: kGold),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kGreen)),
          Text(label, style: const TextStyle(fontSize: 13, color: kMuted)),
        ]),
      );

  /// প্রতিদিনের পূর্ণতার বার চার্ট।
  Widget _chart(Map<String, DayEntry> days, Settings s) {
    final n = _span;
    final items = [
      for (var i = n - 1; i >= 0; i--) _end.subtract(Duration(days: i)),
    ];
    return SectionCard(
      title: 'প্রতিদিনের পূর্ণতা',
      icon: Icons.bar_chart,
      child: SizedBox(
        height: 160,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final d in items)
            Expanded(
              child: Tooltip(
                message: '${bnFullDate(d)}: ${bn(((days[isoDate(d)]?.percentFor(s.habits, s.waterGoal) ?? 0) * 100).round())}%',
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: n > 10 ? 1 : 4),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Builder(builder: (context) {
                      final p = days[isoDate(d)]?.percentFor(s.habits, s.waterGoal) ?? 0;
                      return Container(
                        height: 4 + 116 * p,
                        decoration: BoxDecoration(
                          color: p <= 0 ? kTint : percentColor(p),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: kLine),
                        ),
                      );
                    }),
                    const SizedBox(height: 4),
                    Text(n > 10 ? (d.day % 5 == 0 ? bn(d.day) : '') : bnWeekdaysShort[d.weekday - 1],
                        style: const TextStyle(fontSize: 11, color: kMuted), maxLines: 1, overflow: TextOverflow.clip),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _moods(Summary r) {
    const icons = [
      Icons.sentiment_very_dissatisfied,
      Icons.sentiment_dissatisfied,
      Icons.sentiment_neutral,
      Icons.sentiment_satisfied,
      Icons.sentiment_very_satisfied,
    ];
    return SectionCard(
      title: 'মন কেমন ছিল',
      icon: Icons.mood,
      color: kGreen2,
      child: Wrap(spacing: 16, runSpacing: 10, alignment: WrapAlignment.center, children: [
        for (var i = 5; i >= 1; i--)
          Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icons[i - 1], color: kGold, size: 30),
            Text(moodNames[i], style: const TextStyle(fontSize: 13)),
            Text('${bn(r.moods[i])} দিন', style: const TextStyle(fontWeight: FontWeight.w700, color: kGreen)),
          ]),
      ]),
    );
  }
}
