import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../dates.dart';
import '../models.dart';
import 'theme.dart';

Color percentColor(double p) {
  if (p <= 0) return Colors.white;
  return Color.lerp(const Color(0xFFDCEFE2), kGreen2, p.clamp(0, 1).toDouble())!;
}

/// মাসের ক্যালেন্ডার: প্রতিটি দিন কতটা পূর্ণ হয়েছে তা রঙে দেখায়। দিনে চাপলে সেই দিনের পাতা খোলে।
class CalendarPage extends StatefulWidget {
  final Settings settings;
  final ValueChanged<DateTime> onOpen;
  const CalendarPage({super.key, required this.settings, required this.onOpen});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  Map<String, DayEntry>? _days;
  Object? _error;
  StreamSubscription<String>? _sub;

  DateTime get _first => _month;
  DateTime get _last => DateTime(_month.year, _month.month + 1, 0);

  @override
  void initState() {
    super.initState();
    _load();
    _sub = Db.changes.stream.listen((_) {
      if (mounted && _days != null) setState(() => _days = Db.cached(_first, _last));
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _days = null;
    });
    try {
      final d = await Db.range(_first, _last);
      if (mounted) setState(() => _days = d);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _shift(int months) {
    _month = DateTime(_month.year, _month.month + months);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('ক্যালেন্ডার')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                IconButton(tooltip: 'আগের মাস', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                Expanded(
                  child: Text('${bnMonths[_month.month - 1]} ${bn(_month.year)}',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kGreen)),
                ),
                IconButton(tooltip: 'পরের মাস', onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
              ]),
              const SizedBox(height: 8),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    Text('$_error', textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
                  ]),
                )
              else if (_days == null)
                const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
              else
                _grid(_days!, s),
              const SizedBox(height: 14),
              const Text('রঙ যত গাঢ়, সেই দিনের পাতা তত বেশি পূর্ণ। যেকোনো দিনে চাপ দিলে সেই দিনের পাতা খুলবে।',
                  style: TextStyle(color: kMuted, fontSize: 13.5)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _grid(Map<String, DayEntry> days, Settings s) {
    // সপ্তাহ শুরু শনিবার থেকে
    const order = [6, 7, 1, 2, 3, 4, 5];
    final lead = order.indexOf(_first.weekday);
    final count = _last.day;
    final today = isoDate(DateTime.now());
    final cells = <Widget>[
      for (final w in order)
        Center(child: Text(bnWeekdaysShort[w - 1], style: const TextStyle(fontWeight: FontWeight.w700, color: kGreen, fontSize: 13.5))),
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (var d = 1; d <= count; d++)
        _cell(DateTime(_month.year, _month.month, d), days, s, today),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 0.95,
      children: cells,
    );
  }

  Widget _cell(DateTime date, Map<String, DayEntry> days, Settings s, String today) {
    final key = isoDate(date);
    final e = days[key];
    final p = e == null ? 0.0 : e.percentFor(s.habits, s.waterGoal);
    final dark = p > 0.55;
    final isToday = key == today;
    return Material(
      color: percentColor(p),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: isToday ? kGold : kLine, width: isToday ? 2.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => widget.onOpen(date),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(bn(date.day), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: dark ? Colors.white : kInk)),
            if (e != null && p > 0)
              Text('${bn((p * 100).round())}%', style: TextStyle(fontSize: 11.5, color: dark ? Colors.white : kMuted)),
          ]),
        ),
      ),
    );
  }
}
