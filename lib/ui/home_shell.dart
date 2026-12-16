import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import 'calendar_page.dart';
import 'day_page.dart';
import 'goals_page.dart';
import 'profile_page.dart';
import 'progress_page.dart';
import 'theme.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _dest = [
    (Icons.today_outlined, Icons.today, 'আজ'),
    (Icons.calendar_month_outlined, Icons.calendar_month, '৩০ দিন'),
    (Icons.insights_outlined, Icons.insights, 'অগ্রগতি'),
    (Icons.flag_outlined, Icons.flag, 'লক্ষ্য'),
    (Icons.person_outline, Icons.person, 'প্রোফাইল'),
  ];

  void goTo(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserProfile>(
      stream: Db.profileStream(),
      builder: (context, snap) {
        if (!snap.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final profile = snap.data!;
        final pages = [
          TodayTab(profile: profile, onOpenProfile: () => goTo(4)),
          CalendarPage(profile: profile),
          ProgressPage(profile: profile),
          const GoalsPage(),
          ProfilePage(profile: profile),
        ];
        final wide = MediaQuery.sizeOf(context).width >= 900;
        final body = IndexedStack(index: _tab, children: pages);
        if (wide) {
          return Scaffold(
            body: Row(children: [
              NavigationRail(
                selectedIndex: _tab,
                onDestinationSelected: goTo,
                labelType: NavigationRailLabelType.all,
                backgroundColor: Colors.white,
                leading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: CircleAvatar(backgroundColor: kGreen, child: Icon(Icons.nightlight_round, color: Colors.white)),
                ),
                destinations: [
                  for (final d in _dest) NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ]),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: goTo,
            backgroundColor: Colors.white,
            destinations: [for (final d in _dest) NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3)],
          ),
        );
      },
    );
  }
}

/// "আজ" ট্যাব: রমাদানের শুরুর তারিখ অনুযায়ী আজকের দিনের পাতা দেখায়।
class TodayTab extends StatefulWidget {
  final UserProfile profile;
  final VoidCallback onOpenProfile;
  const TodayTab({super.key, required this.profile, required this.onOpenProfile});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  bool _preview = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final now = DateTime.now();
    final day = p.dayFor(now);

    if (p.startDate == null) {
      return DayPage(
        key: const ValueKey('day-1-nostart'),
        day: 1,
        banner: _Banner(
          icon: Icons.event,
          text: 'আজ রমাদানের কততম দিন, তা বুঝতে প্রোফাইলে প্রথম রোজার তারিখ দিন। ততক্ষণ ১ম দিনের পাতা দেখানো হচ্ছে।',
          action: 'তারিখ দিন',
          onAction: widget.onOpenProfile,
        ),
      );
    }
    if (day == 0 && !_preview) {
      return _InfoPage(
        icon: Icons.hourglass_top,
        title: 'রমাদান আসতে আর ${bn(p.daysUntilStart(now))} দিন বাকি',
        text: 'এই সময়ে "লক্ষ্য" ট্যাবে এই রমাদানের লক্ষ্য আর দোয়ার তালিকা লিখে রাখুন।',
        action: '১ম দিনের পাতা দেখুন',
        onAction: () => setState(() => _preview = true),
      );
    }
    if (day == 31) {
      return const _InfoPage(
        icon: Icons.celebration,
        title: 'রমাদান শেষ হয়েছে',
        text: 'আলহামদুলিল্লাহ! "লক্ষ্য" ট্যাবের নিচে "রমাদান শেষে" অংশটি পূরণ করুন, আর "৩০ দিন" ট্যাব থেকে যেকোনো দিনের পাতা দেখুন। '
            'তাকাব্বালাল্লাহু মিন্না ওয়া মিনকুম।',
      );
    }
    final d = day == 0 ? 1 : day;
    return DayPage(key: ValueKey('day-$d'), day: d);
  }
}

class _Banner extends StatelessWidget {
  final IconData icon;
  final String text, action;
  final VoidCallback onAction;
  const _Banner({required this.icon, required this.text, required this.action, required this.onAction});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: kGoldLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2C68C))),
        child: Row(children: [
          Icon(icon, color: kBrown),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: kBrown))),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: onAction, child: Text(action)),
        ]),
      );
}

class _InfoPage extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final String? action;
  final VoidCallback? onAction;
  const _InfoPage({required this.icon, required this.title, required this.text, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('আজ')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, size: 48, color: kGold),
                    const SizedBox(height: 12),
                    Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kGreen)),
                    const SizedBox(height: 8),
                    Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15.5, color: kMuted)),
                    if (action != null) ...[
                      const SizedBox(height: 18),
                      FilledButton(onPressed: onAction, child: Text(action!)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
