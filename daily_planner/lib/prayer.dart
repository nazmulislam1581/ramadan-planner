import 'dart:convert';

import 'package:http/http.dart' as http;

import 'dates.dart';
import 'models.dart';

/// নামাজের সময় ও হিজরি তারিখ: AlAdhan API (https://aladhan.com) থেকে আনা হয়।
/// পদ্ধতি: University of Islamic Sciences, Karachi (method=1), আসর হানাফি (school=1)।
/// ইসলামিক ফাউন্ডেশনের সময়সূচির সাথে মেলাতে কয়েক মিনিট সমন্বয় (tune) করা হয়েছে:
/// ক্রম: Imsak, Fajr, Sunrise, Dhuhr, Asr, Maghrib, Sunset, Isha, Midnight
const _tune = '0,2,-1,4,0,5,2,1,0';
const _apiBase = 'https://api.aladhan.com/v1';

const waqtKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
const waqtNames = {
  'fajr': 'ফজর',
  'sunrise': 'সূর্যোদয়',
  'dhuhr': 'জোহর',
  'asr': 'আসর',
  'maghrib': 'মাগরিব',
  'isha': 'ইশা',
  'sunset': 'সূর্যাস্ত',
};

class ForbiddenTime {
  final String label;
  final DateTime from, to;
  const ForbiddenTime(this.label, this.from, this.to);
}

class PrayerDay {
  final DateTime date;

  /// fajr, sunrise, dhuhr, asr, sunset, maghrib, isha
  final Map<String, DateTime> times;
  final (int, int, int)? hijriFromApi;

  const PrayerDay(this.date, this.times, this.hijriFromApi);

  /// API এর timings উত্তর থেকে।
  factory PrayerDay.fromApi(DateTime date, Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    final t = data['timings'] as Map<String, dynamic>;
    DateTime at(String k) {
      final s = (t[k] as String).trim();
      final h = int.parse(s.substring(0, 2)), m = int.parse(s.substring(3, 5));
      return DateTime(date.year, date.month, date.day, h, m);
    }

    return PrayerDay(date, {
      'fajr': at('Fajr'),
      'sunrise': at('Sunrise'),
      'dhuhr': at('Dhuhr'),
      'asr': at('Asr'),
      'sunset': at('Sunset'),
      'maghrib': at('Maghrib'),
      'isha': at('Isha'),
    }, hijriFromJson((data['date'] as Map<String, dynamic>)['hijri']));
  }

  /// নফল নামাজের নিষিদ্ধ সময় (আনুমানিক):
  /// সূর্যোদয় থেকে ১৫ মিনিট, জোহরের ওয়াক্তের আগের ৮ মিনিট (ঠিক দুপুর), সূর্যাস্তের আগের ১৫ মিনিট।
  List<ForbiddenTime> get forbidden {
    final sunrise = times['sunrise']!, dhuhr = times['dhuhr']!, sunset = times['sunset']!;
    return [
      ForbiddenTime('সূর্যোদয়ের সময়', sunrise, sunrise.add(const Duration(minutes: 15))),
      ForbiddenTime('ঠিক দুপুর (জাওয়াল)', dhuhr.subtract(const Duration(minutes: 8)), dhuhr),
      ForbiddenTime('সূর্যাস্তের সময়', sunset.subtract(const Duration(minutes: 15)), sunset),
    ];
  }

  /// এখন কোন ওয়াক্ত চলছে (fajr, dhuhr, asr, maghrib, isha), ফরজের ওয়াক্ত না থাকলে null।
  String? currentWaqt(DateTime now) {
    final t = times;
    if (now.isBefore(t['fajr']!)) return 'isha';
    if (now.isBefore(t['sunrise']!)) return 'fajr';
    if (now.isBefore(t['dhuhr']!)) return null;
    if (now.isBefore(t['asr']!)) return 'dhuhr';
    if (now.isBefore(t['maghrib']!)) return 'asr';
    if (now.isBefore(t['isha']!)) return 'maghrib';
    return 'isha';
  }

  /// এর পরের ওয়াক্ত (key, সময়), আজকের মধ্যে না থাকলে null।
  (String, DateTime)? next(DateTime now) {
    for (final k in waqtKeys) {
      if (times[k]!.isAfter(now)) return (k, times[k]!);
    }
    return null;
  }

  ForbiddenTime? forbiddenAt(DateTime now) {
    for (final f in forbidden) {
      if (!now.isBefore(f.from) && now.isBefore(f.to)) return f;
    }
    return null;
  }
}

(int, int, int)? hijriFromJson(Object? h) {
  if (h is! Map) return null;
  final d = int.tryParse('${h['day']}');
  final y = int.tryParse('${h['year']}');
  final m = h['month'] is Map ? int.tryParse('${(h['month'] as Map)['number']}') : null;
  if (d == null || m == null || y == null || m < 1 || m > 12) return null;
  return (y, m, d);
}

String _dmy(DateTime d) => '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

class PrayerApi {
  static final _cache = <String, PrayerDay>{};
  static final _hijri = <String, (int, int, int)>{};
  static final http.Client _client = http.Client();

  static Future<Map<String, dynamic>> _get(String url) async {
    final r = await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('AlAdhan API: ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  static Future<PrayerDay> day(DateTime date, Settings s) async {
    final key = '${isoDate(date)}|${s.lat.toStringAsFixed(3)}|${s.lng.toStringAsFixed(3)}';
    final c = _cache[key];
    if (c != null) return c;
    final url = '$_apiBase/timings/${_dmy(date)}?latitude=${s.lat}&longitude=${s.lng}'
        '&method=1&school=1&tune=$_tune&timezonestring=Asia/Dhaka';
    final p = PrayerDay.fromApi(date, await _get(url));
    _cache[key] = p;
    return p;
  }

  /// বাংলাদেশের জন্য সমন্বয়সহ হিজরি তারিখ। API না পেলে হিসাব করে (আনুমানিক)।
  static Future<((int, int, int), bool)> hijriDate(DateTime date, int offset) async {
    final shifted = DateTime(date.year, date.month, date.day).add(Duration(days: offset));
    final key = isoDate(shifted);
    final c = _hijri[key];
    if (c != null) return (c, true);
    try {
      final j = await _get('$_apiBase/gToH/${_dmy(shifted)}');
      final h = hijriFromJson((j['data'] as Map<String, dynamic>)['hijri']);
      if (h != null) {
        _hijri[key] = h;
        return (h, true);
      }
    } catch (_) {}
    return (hijri(date, adjust: offset), false);
  }
}

/// "ভোর ৫:১৩" এর মতো করে সময় লেখে।
String bnTime(DateTime t) {
  final h = t.hour, m = t.minute;
  final part = h < 4
      ? 'রাত'
      : h < 6
          ? 'ভোর'
          : h < 12
              ? 'সকাল'
              : h < 15
                  ? 'দুপুর'
                  : h < 18
                      ? 'বিকাল'
                      : h < 19
                          ? 'সন্ধ্যা'
                          : 'রাত';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$part ${_bnNum(h12)}:${_bnNum(m).padLeft(2, '০')}';
}

String _bnNum(int n) {
  const d = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}
