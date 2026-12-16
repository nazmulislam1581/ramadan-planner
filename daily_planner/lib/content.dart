import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Verse {
  final String ar, bn, ref;
  const Verse(this.ar, this.bn, this.ref);
}

class Hadith {
  final String text, ref;
  const Hadith(this.text, this.ref);
}

/// আয়াত, দোয়া আর হাদিস: প্রতিদিন তারিখ অনুযায়ী একটা করে ঘুরে ঘুরে আসে।
class Content {
  static List<Verse> _ayahs = const [];
  static List<Verse> _duas = const [];
  static List<Hadith> _hadiths = const [];

  static Future<void> load() async {
    final m = jsonDecode(await rootBundle.loadString('assets/content.json')) as Map<String, dynamic>;
    Verse v(Object? x) {
      final e = x as Map<String, dynamic>;
      return Verse(e['ar'] as String, e['bn'] as String, e['ref'] as String);
    }

    _ayahs = [for (final x in m['ayahs'] as List) v(x)];
    _duas = [for (final x in m['duas'] as List) v(x)];
    _hadiths = [
      for (final x in m['hadiths'] as List) Hadith((x as Map<String, dynamic>)['text'] as String, x['ref'] as String),
    ];
  }

  static int _n(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2000)).inDays;

  static Verse ayah(DateTime d) => _ayahs[_n(d) % _ayahs.length];
  static Verse dua(DateTime d) => _duas[(_n(d) * 7) % _duas.length];
  static Hadith hadith(DateTime d) => _hadiths[(_n(d) * 5) % _hadiths.length];
}
