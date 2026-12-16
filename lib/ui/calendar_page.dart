import 'package:flutter/material.dart';

import '../content.dart';
import '../db.dart';
import '../models.dart';
import 'day_page.dart';
import 'theme.dart';

const _months = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
String bnDate(DateTime d) => '${bn(d.day)} ${_months[d.month - 1]}';

class CalendarPage extends StatelessWidget {
  final UserProfile profile;
  const CalendarPage({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final today = profile.dayFor(DateTime.now());
    final start = profile.startDate;
    return Scaffold(
      appBar: AppBar(title: const Text('৩০ দিনের ক্যালেন্ডার')),
      body: StreamBuilder<Map<int, DayEntry>>(
        stream: Db.allDaysStream(),
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('ডেটা লোড করা যায়নি। ইন্টারনেট সংযোগ দেখুন।'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final days = snap.data!;
          final w = MediaQuery.sizeOf(context).width;
          final cols = w >= 900 ? 6 : (w >= 560 ? 5 : 3);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const _Legend(),
                  const SizedBox(height: 12),
                  for (final dec in [0, 1, 2]) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: Text(['প্রথম দশক', 'দ্বিতীয় দশক', 'শেষ দশক'][dec],
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kGreen)),
                    ),
                    GridView.count(
                      crossAxisCount: cols,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.25,
                      children: [
                        for (var d = dec * 10 + 1; d <= dec * 10 + 10; d++)
                          _DayCell(
                            day: d,
                            entry: days[d],
                            isToday: d == today,
                            date: start?.add(Duration(days: d - 1)),
                          ),
                      ],
                    ),
                  ],
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

Color percentColor(double p) {
  if (p <= 0) return Colors.white;
  return Color.lerp(const Color(0xFFDCEFE2), kGreen2, p.clamp(0, 1).toDouble())!;
}

class _DayCell extends StatelessWidget {
  final int day;
  final DayEntry? entry;
  final bool isToday;
  final DateTime? date;
  const _DayCell({required this.day, required this.entry, required this.isToday, this.date});

  @override
  Widget build(BuildContext context) {
    final p = entry?.percent ?? 0;
    final bg = percentColor(p);
    final dark = p > 0.55;
    final fg = dark ? Colors.white : kInk;
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isToday ? kGold : kLine, width: isToday ? 2.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DayPage(day: day))),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (isOddNightEve(day - 1)) Icon(Icons.star, size: 13, color: dark ? kGoldLight : kGold),
              Text(' ${bn(day)} ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: fg)),
            ]),
            if (date != null) Text(bnDate(date!), style: TextStyle(fontSize: 12, color: dark ? Colors.white70 : kMuted)),
            const SizedBox(height: 2),
            Text(entry == null || entry!.isEmpty ? (isToday ? 'আজ' : '—') : '${bn((p * 100).round())}%',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: isToday && p == 0 ? kBrown : fg)),
          ]),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 14, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('যেকোনো দিনে ক্লিক করে সেই দিনের পাতা খুলুন।', style: TextStyle(color: kMuted)),
            for (final (p, t) in [(0.0, 'খালি'), (0.3, 'কিছুটা'), (0.7, 'অনেকটা'), (1.0, 'পূর্ণ')])
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(color: percentColor(p), border: Border.all(color: kLine), borderRadius: BorderRadius.circular(4))),
                const SizedBox(width: 4),
                Text(t, style: const TextStyle(fontSize: 13)),
              ]),
            const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.star, size: 14, color: kGold),
              SizedBox(width: 4),
              Text('বেজোড় রাতের পরের দিন', style: TextStyle(fontSize: 13)),
            ]),
          ]),
        ),
      );
}
