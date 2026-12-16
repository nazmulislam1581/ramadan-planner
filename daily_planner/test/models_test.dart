import 'package:daily_planner/dates.dart';
import 'package:daily_planner/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty day round-trips through a map', () {
    final e = DayEntry.empty();
    expect(e.fardCount, 0);
    expect(e.todos, isEmpty);
    expect(DayEntry.fromMap(e.toMap()).toMap(), e.toMap());
  });

  test('filled day keeps its data and scores', () {
    final e = DayEntry.empty();
    for (final p in prayers) {
      e.salat[p]!['fard'] = true;
    }
    e.amal[0] = true;
    e.top3[0] = Task('রিপোর্ট লেখা', true);
    e.top3[1].text = 'বাজার';
    e.todos.add(Task('ফোন করা'));
    e.habits['বই পড়া'] = true;
    e.water = 8;
    e.quranPages = 2;
    e.mood = 4;
    final back = DayEntry.fromMap(e.toMap());
    expect(back.toMap(), e.toMap());
    expect(back.fardCount, 5);
    expect(back.top3Done, 1);
    expect(back.filledTop3.length, 2);
    final habits = ['বই পড়া', 'ব্যায়াম'];
    // done: 5 fard + 1 amal + 1 top3 + 1 habit + water + quran = 10
    // total: 5 + 8 amal + 2 top3 + 2 habits + 2 = 19
    expect(back.percentFor(habits, 8), closeTo(10 / 19, 1e-9));
  });

  test('empty maps that come back from the server as lists are accepted', () {
    final e = DayEntry.fromMap({
      'salat': {'fajr': []},
      'habits': [],
      'schedule': [],
      'nafl': [],
      'quran': [],
      'top3': [],
      'todos': [],
    });
    expect(e.habits, isEmpty);
    expect(e.schedule['fajr'], '');
    expect(e.fardCount, 0);
  });

  test('copy is independent', () {
    final e = DayEntry.empty();
    final c = e.copy();
    c.todos.add(Task('x'));
    c.salat['fajr']!['fard'] = true;
    expect(e.todos, isEmpty);
    expect(e.salat['fajr']!['fard'], false);
  });

  test('settings defaults and limits', () {
    final s = Settings.fromMap(null);
    expect(s.habits, defaultHabits);
    expect(s.waterGoal, 8);
    expect(s.hijriOffset, -1);
    expect(s.place, 'dhaka');
    expect(s.lat, closeTo(23.81, 0.01));
    final t = Settings.fromMap({'habits': <String>[], 'waterGoal': 50, 'hijriOffset': -9, 'place': 'nowhere'});
    expect(t.habits, isEmpty);
    expect(t.waterGoal, 20);
    expect(t.hijriOffset, -3);
    expect(t.place, 'dhaka');
    final g = Settings.fromMap({'place': 'gps', 'gpsLat': 22.5, 'gpsLng': 91.0});
    expect(g.placeName, 'আমার অবস্থান');
    expect(g.lat, 22.5);
  });

  test('summary counts days and fard streak', () {
    final end = DateTime(2026, 12, 16);
    final entries = <String, DayEntry>{};
    for (var i = 1; i <= 3; i++) {
      final e = DayEntry.empty();
      for (final p in prayers) {
        e.salat[p]!['fard'] = true;
      }
      entries[isoDate(end.subtract(Duration(days: i)))] = e;
    }
    entries[isoDate(end)] = DayEntry.empty()..salat['fajr']!['fard'] = true;
    final s = Settings.fromMap(null);
    final r = Summary.of(entries, end, 7, s);
    expect(r.fard, 16);
    expect(r.fardStreak, 3);
  });

  test('bangla and hijri dates', () {
    expect(bangla(DateTime(2026, 12, 16)), (1433, 9, 1)); // ১ পৌষ ১৪৩৩
    expect(bangla(DateTime(2027, 2, 21)), (1433, 11, 8)); // ৮ ফাল্গুন
    expect(bangla(DateTime(2026, 4, 14)), (1433, 1, 1)); // পহেলা বৈশাখ
    expect(bangla(DateTime(2026, 4, 13)), (1432, 12, 30));
    // ১৯ ফেব্রুয়ারি ২০২৬: বাংলাদেশে ১ রমজান ১৪৪৭
    expect(hijri(DateTime(2026, 2, 19), adjust: -2), (1447, 9, 1));
    expect(isoDate(DateTime(2026, 1, 5)), '2026-01-05');
  });
}

