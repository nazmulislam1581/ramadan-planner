import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import 'calendar_page.dart';
import 'day_page.dart';
import 'progress_page.dart';
import 'settings_page.dart';
import 'theme.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  DateTime _date = dateOnly(DateTime.now());
  Object? _error;

  static const _dest = [
    (Icons.today_outlined, Icons.today, 'দিন'),
    (Icons.calendar_month_outlined, Icons.calendar_month, 'ক্যালেন্ডার'),
    (Icons.insights_outlined, Icons.insights, 'অগ্রগতি'),
    (Icons.settings_outlined, Icons.settings, 'সেটিংস'),
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _error = null);
    try {
      await Db.loadSettings();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void goTo(int tab) => setState(() => _tab = tab);

  void openDate(DateTime d) => setState(() {
        _date = dateOnly(d);
        _tab = 0;
      });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Settings?>(
      valueListenable: Db.settings,
      builder: (context, settings, _) {
        if (settings == null) {
          return Scaffold(
            body: Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$_error', textAlign: TextAlign.center),
                      const SizedBox(height: 10),
                      FilledButton(onPressed: _loadSettings, child: const Text('আবার চেষ্টা করুন')),
                    ]),
            ),
          );
        }
        final pages = [
          DayPage(key: ValueKey(isoDate(_date)), date: _date, settings: settings, onDateChange: openDate),
          CalendarPage(settings: settings, onOpen: openDate),
          ProgressPage(settings: settings),
          const SettingsPage(),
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
                  child: CircleAvatar(backgroundColor: kGreen, child: Icon(Icons.event_note, color: Colors.white)),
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
