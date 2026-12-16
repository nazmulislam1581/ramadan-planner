import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// একটি দিনের স্থির বিষয়বস্তু: আয়াত, দোয়া, হাদিস আর চ্যালেঞ্জ।
class DayContent {
  final String ayahAr, ayahBn, ayahRef;
  final String duaAr, duaBn, duaRef;
  final String hadith, hadithRef;
  final String challenge;

  const DayContent({
    required this.ayahAr,
    required this.ayahBn,
    required this.ayahRef,
    required this.duaAr,
    required this.duaBn,
    required this.duaRef,
    required this.hadith,
    required this.hadithRef,
    required this.challenge,
  });

  factory DayContent.fromJson(Map<String, dynamic> m) => DayContent(
        ayahAr: m['ayah_ar'] as String,
        ayahBn: m['ayah_bn'] as String,
        ayahRef: m['ayah_ref'] as String,
        duaAr: m['dua_ar'] as String,
        duaBn: m['dua_bn'] as String,
        duaRef: m['dua_ref'] as String,
        hadith: m['hadith'] as String,
        hadithRef: m['hadith_ref'] as String,
        challenge: m['challenge'] as String,
      );
}

class Content {
  static List<DayContent>? _days;

  static Future<List<DayContent>> load() async {
    if (_days != null) return _days!;
    final raw = await rootBundle.loadString('assets/content.json');
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    _days = list.map(DayContent.fromJson).toList();
    return _days!;
  }

  /// day: ১ থেকে ৩০
  static DayContent day(int day) => _days![day - 1];
}

/// বেজোড় রাতের আগের দিনগুলো (২০, ২২, ২৪, ২৬, ২৮): সেই সন্ধ্যায় বেজোড় রাত শুরু হয়।
bool isOddNightEve(int day) => const [20, 22, 24, 26, 28].contains(day);

String decadeName(int day) => day <= 10 ? 'প্রথম দশক' : (day <= 20 ? 'দ্বিতীয় দশক' : 'শেষ দশক');
