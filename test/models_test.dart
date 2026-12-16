import 'package:flutter_test/flutter_test.dart';
import 'package:ramadan_planner/models.dart';
import 'package:ramadan_planner/ui/theme.dart';

void main() {
  test('empty day has zero score and round-trips through a map', () {
    final e = DayEntry.empty();
    expect(e.score, 0);
    expect(e.isEmpty, true);
    final back = DayEntry.fromMap(e.toMap());
    expect(back.toMap(), e.toMap());
  });

  test('score counts fard, amal, fast, quran and challenge', () {
    final e = DayEntry.empty();
    for (final p in prayers) {
      e.salat[p]!['fard'] = true;
    }
    e.amal[0] = true;
    e.amal[3] = true;
    e.fasted = true;
    e.pages = 4;
    e.challenge = true;
    expect(e.fardCount, 5);
    expect(e.score, 5 + 2 + 1 + 1 + 1);
    expect(DayEntry.fromMap(e.toMap()).score, e.score);
  });

  test('day number from Ramadan start date', () {
    final p = UserProfile(name: 'a', email: 'a@b.c', ramadanStart: '2027-02-08');
    expect(p.dayFor(DateTime(2027, 2, 7, 23)), 0);
    expect(p.dayFor(DateTime(2027, 2, 8, 5)), 1);
    expect(p.dayFor(DateTime(2027, 3, 9)), 30);
    expect(p.dayFor(DateTime(2027, 3, 10)), 31);
    expect(p.daysUntilStart(DateTime(2027, 2, 1)), 7);
  });

  test('fard streak skips an unfinished today', () {
    DayEntry full() {
      final e = DayEntry.empty();
      for (final p in prayers) {
        e.salat[p]!['fard'] = true;
      }
      return e;
    }

    final s = Summary({1: full(), 2: full(), 3: full(), 4: DayEntry.empty()});
    expect(s.fardStreak(4), 3);
    expect(s.fardStreak(3), 3);
  });

  test('Bangla digits', () {
    expect(bn(2027), '২০২৭');
    expect(parseNum('১২'), 12);
    expect(parseNum('7'), 7);
  });

  test('goals round-trip', () {
    final g = Goals.fromMap(null);
    g.paras[0] = true;
    g.goals[1] = 'খতম';
    final back = Goals.fromMap(g.toMap());
    expect(back.parasDone, 1);
    expect(back.goals[1], 'খতম');
  });
}
