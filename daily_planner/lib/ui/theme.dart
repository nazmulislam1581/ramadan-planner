import 'package:flutter/material.dart';

const kGreen = Color(0xFF1F5E3B);
const kGreen2 = Color(0xFF2E7D4F);
const kGold = Color(0xFFA8741F);
const kGoldLight = Color(0xFFF6EBD3);
const kBrown = Color(0xFF7A4F10);
const kTint = Color(0xFFEAF3EC);
const kBg = Color(0xFFF5FAF6);
const kLine = Color(0xFFBFD6C6);
const kMuted = Color(0xFF56635A);
const kInk = Color(0xFF1E2620);

const kBnFont = 'SolaimanLipi';
const kArFont = 'Amiri';

const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

/// ইংরেজি অঙ্ককে বাংলা অঙ্কে বদলায়: bn(12) -> "১২"
String bn(Object n) => n.toString().split('').map((c) {
      final d = int.tryParse(c);
      return d == null ? c : _bnDigits[d];
    }).join();

/// বাংলা বা ইংরেজি অঙ্ক থেকে সংখ্যা পড়ে।
int? parseNum(String s) {
  var t = s.trim();
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(_bnDigits[i], '$i');
  }
  return int.tryParse(t);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kGreen, primary: kGreen, secondary: kGold, surface: Colors.white),
    scaffoldBackgroundColor: kBg,
    fontFamily: kBnFont,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: kBnFont, bodyColor: kInk, displayColor: kInk),
    appBarTheme: const AppBarTheme(
      backgroundColor: kGreen,
      foregroundColor: Colors.white,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: kBnFont, fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kLine)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      side: const BorderSide(color: kGreen2, width: 1.6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kLine)),
    ),
  );
}
