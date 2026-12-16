import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import 'calendar_page.dart' show percentColor;
import 'theme.dart';
import 'widgets.dart';

class ProgressPage extends StatelessWidget {
  final UserProfile profile;
  const ProgressPage({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('আমার অগ্রগতি')),
      body: StreamBuilder<Map<int, DayEntry>>(
        stream: Db.allDaysStream(),
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('ডেটা লোড করা যায়নি। ইন্টারনেট সংযোগ দেখুন।'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final s = Summary(snap.data!);
          final today = profile.dayFor(DateTime.now());
          // এ পর্যন্ত কত দিন গেছে (হিসাবের ভাগফল)
          final elapsed = profile.startDate == null
              ? (snap.data!.keys.isEmpty ? 1 : snap.data!.keys.reduce((a, b) => a > b ? a : b))
              : today.clamp(1, 30);
          final streakDay = profile.startDate == null ? elapsed : today.clamp(1, 30);
          return FutureBuilder<Goals>(
            future: Db.loadGoals(),
            builder: (context, g) {
              final paras = g.data?.parasDone ?? 0;
              return _content(context, s, elapsed, streakDay, paras);
            },
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, Summary s, int elapsed, int streakDay, int paras) {
    final w = MediaQuery.sizeOf(context).width;
    final cols = w >= 900 ? 3 : 2;
    final stats = [
      (Icons.nightlight_round, 'রোজা রেখেছি', '${bn(s.fasts)} / ৩০', kGold),
      (Icons.local_fire_department, 'টানা ৫ ওয়াক্ত ফরজ', '${bn(s.fardStreak(streakDay))} দিন', const Color(0xFFC2571A)),
      (Icons.menu_book, 'কুরআন খতম', '${bn(paras)} / ৩০ পারা', kGreen),
      (Icons.chrome_reader_mode_outlined, 'মোট পড়া পৃষ্ঠা', bn(s.pages), kGreen2),
      (Icons.emoji_events_outlined, 'চ্যালেঞ্জ সম্পন্ন', '${bn(s.challenges)} / ৩০', kBrown),
      (Icons.edit_calendar, 'পাতা পূরণ করেছি', '${bn(s.daysFilled)} দিন', kMuted),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: cols == 3 ? 2.6 : 1.9,
              children: [for (final st in stats) _StatTile(icon: st.$1, label: st.$2, value: st.$3, color: st.$4)],
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'প্রতিদিনের পূর্ণতা',
              icon: Icons.bar_chart,
              child: _DailyBars(days: s.days),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'সালাত (এ পর্যন্ত ${bn(elapsed)} দিনে)',
              icon: Icons.mosque,
              child: Column(children: [
                for (final p in prayers) ProgressRow(label: '${prayerNames[p]} (ফরজ)', value: s.prayerFard(p), total: elapsed),
                const Divider(height: 20),
                ProgressRow(label: 'সুন্নাত (সব ওয়াক্ত মিলিয়ে)', value: s.sunnah, total: elapsed * 5, color: kGold),
                ProgressRow(label: 'জামাতে / প্রথম ওয়াক্তে', value: s.jamaat, total: elapsed * 5, color: kGold),
                ProgressRow(label: 'তারাবিহ', value: s.tarawih, total: elapsed, color: kBrown),
                ProgressRow(label: 'তাহাজ্জুদ', value: s.tahajjud, total: elapsed, color: kBrown),
              ]),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'দৈনিক আমল (কত দিন করেছি)',
              icon: Icons.checklist,
              child: Column(children: [
                for (var i = 0; i < amalItems.length; i++) ProgressRow(label: amalItems[i], value: s.amalDays(i), total: elapsed),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _StatTile({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            CircleAvatar(radius: 21, backgroundColor: color.withValues(alpha: 0.12), child: Icon(icon, color: color)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: color)),
                ),
                Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, color: kMuted)),
              ]),
            ),
          ]),
        ),
      );
}

class _DailyBars extends StatelessWidget {
  final Map<int, DayEntry> days;
  const _DailyBars({required this.days});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 120,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var d = 1; d <= 30; d++)
            Expanded(
              child: Tooltip(
                message: '${bn(d)} রমাদান: ${bn(((days[d]?.percent ?? 0) * 100).round())}%',
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  height: 6 + 114 * (days[d]?.percent ?? 0),
                  decoration: BoxDecoration(
                    color: (days[d]?.percent ?? 0) > 0 ? percentColor(days[d]!.percent) : kTint,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 4),
      Row(children: [
        for (var d = 1; d <= 30; d++)
          Expanded(
            child: Text(d % 5 == 0 || d == 1 ? bn(d) : '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: kMuted)),
          ),
      ]),
      const SizedBox(height: 6),
      const Text('প্রতিটি দিনের পূর্ণতা: ৫ ওয়াক্ত ফরজ, ১২টি আমল, রোজা, কুরআন তিলাওয়াত আর চ্যালেঞ্জ মিলিয়ে।',
          style: TextStyle(fontSize: 12.5, color: kMuted)),
    ]);
  }
}
