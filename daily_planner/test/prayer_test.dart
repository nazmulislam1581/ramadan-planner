import 'package:daily_planner/prayer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final json = {
    'code': 200,
    'data': {
      'timings': {
        'Fajr': '05:15',
        'Sunrise': '06:32',
        'Dhuhr': '11:58',
        'Asr': '15:38',
        'Sunset': '17:16',
        'Maghrib': '17:19',
        'Isha': '18:36',
      },
      'date': {
        'hijri': {
          'day': '7',
          'month': {'number': 7, 'en': 'Rajab'},
          'year': '1448',
        },
      },
    },
  };
  final date = DateTime(2026, 12, 16);

  test('parses timings and hijri', () {
    final p = PrayerDay.fromApi(date, json);
    expect(p.times['fajr'], DateTime(2026, 12, 16, 5, 15));
    expect(p.times['isha'], DateTime(2026, 12, 16, 18, 36));
    expect(p.hijriFromApi, (1448, 7, 7));
  });

  test('current waqt, next and forbidden times', () {
    final p = PrayerDay.fromApi(date, json);
    expect(p.currentWaqt(DateTime(2026, 12, 16, 4, 0)), 'isha');
    expect(p.currentWaqt(DateTime(2026, 12, 16, 6, 0)), 'fajr');
    expect(p.currentWaqt(DateTime(2026, 12, 16, 9, 0)), null);
    expect(p.currentWaqt(DateTime(2026, 12, 16, 13, 0)), 'dhuhr');
    expect(p.currentWaqt(DateTime(2026, 12, 16, 16, 0)), 'asr');
    expect(p.currentWaqt(DateTime(2026, 12, 16, 17, 30)), 'maghrib');
    expect(p.currentWaqt(DateTime(2026, 12, 16, 22, 0)), 'isha');
    expect(p.next(DateTime(2026, 12, 16, 12, 0))!.$1, 'asr');
    expect(p.next(DateTime(2026, 12, 16, 23, 0)), null);
    expect(p.forbiddenAt(DateTime(2026, 12, 16, 6, 40))!.label, 'সূর্যোদয়ের সময়');
    expect(p.forbiddenAt(DateTime(2026, 12, 16, 11, 55))!.label, 'ঠিক দুপুর (জাওয়াল)');
    expect(p.forbiddenAt(DateTime(2026, 12, 16, 17, 5))!.label, 'সূর্যাস্তের সময়');
    expect(p.forbiddenAt(DateTime(2026, 12, 16, 10, 0)), null);
  });

  test('bangla time text', () {
    expect(bnTime(DateTime(2026, 1, 1, 5, 5)), 'ভোর ৫:০৫');
    expect(bnTime(DateTime(2026, 1, 1, 13, 30)), 'দুপুর ১:৩০');
    expect(bnTime(DateTime(2026, 1, 1, 18, 36)), 'সন্ধ্যা ৬:৩৬');
  });
}
