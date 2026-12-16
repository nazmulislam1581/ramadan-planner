import 'ui/theme.dart';

const bnMonths = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
const bnWeekdays = ['সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার', 'রবিবার'];
const bnWeekdaysShort = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি', 'রবি'];
const hijriMonths = [
  'মুহাররম', 'সফর', 'রবিউল আউয়াল', 'রবিউস সানি', 'জমাদিউল আউয়াল', 'জমাদিউস সানি', //
  'রজব', 'শাবান', 'রমজান', 'শাওয়াল', 'জিলকদ', 'জিলহজ',
];
const banglaMonths = ['বৈশাখ', 'জ্যৈষ্ঠ', 'আষাঢ়', 'শ্রাবণ', 'ভাদ্র', 'আশ্বিন', 'কার্তিক', 'অগ্রহায়ণ', 'পৌষ', 'মাঘ', 'ফাল্গুন', 'চৈত্র'];

/// ১৬ ডিসেম্বর ২০২৬
String bnFullDate(DateTime d) => '${bn(d.day)} ${bnMonths[d.month - 1]} ${bn(d.year)}';

String bnWeekday(DateTime d) => bnWeekdays[d.weekday - 1];

/// হিজরি তারিখ (বছর, মাস ১-১২, দিন)। হিসাবভিত্তিক (Kuwaiti algorithm), তাই চাঁদ দেখার সাথে ১-২ দিন পার্থক্য হতে পারে।
/// [adjust] দিন যোগ/বিয়োগ করে স্থানীয় চাঁদ দেখার সাথে মেলানো যায় (বাংলাদেশে সাধারণত -২)।
(int, int, int) hijri(DateTime date, {int adjust = 0}) {
  final g = DateTime(date.year, date.month, date.day).add(Duration(days: adjust));
  var y = g.year, m = g.month;
  final d = g.day;
  if (m < 3) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  final jd = (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524;
  const iyear = 10631.0 / 30.0;
  const shift1 = 8.01 / 60.0;
  var z = jd - 1948084;
  final cyc = (z / 10631).floor();
  z = z - 10631 * cyc;
  final j = ((z - shift1) / iyear).floor();
  final iy = 30 * cyc + j;
  z = z - (j * iyear + shift1).floor();
  var im = ((z + 28.5001) / 29.5).floor();
  if (im == 13) im = 12;
  final id = z - (29.5001 * im - 29).floor();
  return (iy, im, id);
}

String bnHijri(DateTime d, {int adjust = 0}) {
  final (y, m, day) = hijri(d, adjust: adjust);
  return '${bn(day)} ${hijriMonths[m - 1]} ${bn(y)} হিজরি';
}

/// বঙ্গাব্দ (বাংলাদেশের সংশোধিত পঞ্জিকা: ১৪ এপ্রিল পহেলা বৈশাখ; বৈশাখ-আশ্বিন ৩১ দিন, ফাল্গুন ২৯/৩০, বাকি ৩০ দিন)।
(int, int, int) bangla(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  final startYear = d.isBefore(DateTime.utc(date.year, 4, 14)) ? date.year - 1 : date.year;
  var days = d.difference(DateTime.utc(startYear, 4, 14)).inDays;
  final next = startYear + 1;
  final leap = (next % 4 == 0 && next % 100 != 0) || next % 400 == 0;
  final lens = [31, 31, 31, 31, 31, 31, 30, 30, 30, 30, leap ? 30 : 29, 30];
  var m = 0;
  while (m < 11 && days >= lens[m]) {
    days -= lens[m];
    m++;
  }
  return (startYear - 593, m + 1, days + 1);
}

String bnBangla(DateTime d) {
  final (y, m, day) = bangla(d);
  return '${bn(day)} ${banglaMonths[m - 1]} ${bn(y)} বঙ্গাব্দ';
}
