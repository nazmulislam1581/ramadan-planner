/// সার্ভারের MySQL ডেটাবেসে যেভাবে ডেটা থাকে (api/ ফোল্ডার দেখুন):
///   rp_users           -> UserProfile
///   rp_days (১-৩০ দিন)  -> DayEntry (JSON আকারে)
///   rp_goals           -> Goals (JSON আকারে)

const prayers = ['fajr', 'zuhr', 'asr', 'maghrib', 'isha'];
const prayerNames = {'fajr': 'ফজর', 'zuhr': 'যোহর', 'asr': 'আসর', 'maghrib': 'মাগরিব', 'isha': 'ইশা'};
const salatKinds = ['fard', 'sunnah', 'jamaat'];
const salatKindNames = {'fard': 'ফরজ', 'sunnah': 'সুন্নাত', 'jamaat': 'জামাতে / প্রথম ওয়াক্তে'};

const amalItems = [
  'সাহরি খেয়েছি',
  'সকালের জিকির',
  'সন্ধ্যার জিকির',
  'ইস্তিগফার (১০০ বার)',
  'দরুদ শরিফ পাঠ',
  'দান-সদকা',
  'ইফতারের আগে দোয়া',
  'পরিবারকে সময় দেওয়া',
  'গিবত থেকে বিরত থাকা',
  'মিথ্যা থেকে বিরত থাকা',
  'চোখ, কান ও জিহ্বার হেফাজত',
  'রাগ নিয়ন্ত্রণ',
];

bool _b(Object? v) => v == true;
int _i(Object? v) => v is num ? v.toInt() : 0;
String _s(Object? v) => v is String ? v : '';
List<bool> _bl(Object? v, int n) {
  final l = v is List ? v : const [];
  return List.generate(n, (i) => i < l.length && l[i] == true);
}

List<String> _sl(Object? v, int n) {
  final l = v is List ? v : const [];
  return List.generate(n, (i) => i < l.length && l[i] is String ? l[i] as String : '');
}

class UserProfile {
  String name;
  String email;

  /// রমাদানের প্রথম রোজার তারিখ, 'YYYY-MM-DD' আকারে। না দিলে null।
  String? ramadanStart;

  UserProfile({required this.name, required this.email, this.ramadanStart});

  factory UserProfile.fromMap(Map<String, dynamic>? m) =>
      UserProfile(name: _s(m?['name']), email: _s(m?['email']), ramadanStart: m?['ramadanStart'] as String?);

  DateTime? get startDate => ramadanStart == null ? null : DateTime.tryParse(ramadanStart!);

  /// আজ রমাদানের কততম দিন (১-৩০)। শুরুর আগে হলে 0, শেষ হয়ে গেলে 31।
  int dayFor(DateTime now) {
    final s = startDate;
    if (s == null) return 1;
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(s.year, s.month, s.day)).inDays;
    if (diff < 0) return 0;
    if (diff >= 30) return 31;
    return diff + 1;
  }

  int daysUntilStart(DateTime now) {
    final s = startDate;
    if (s == null) return 0;
    return DateTime(s.year, s.month, s.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  }
}

class DayEntry {
  /// salat[prayer][kind]
  final Map<String, Map<String, bool>> salat;
  bool tarawih, tahajjud, witr, chasht;
  int tarawihRakat;
  String surah, para, fromAyah, toAyah;
  int pages;
  bool meaning, tafsir;
  final List<bool> amal;
  bool challenge;
  bool fasted;
  String grateful, better;

  DayEntry({
    required this.salat,
    this.tarawih = false,
    this.tahajjud = false,
    this.witr = false,
    this.chasht = false,
    this.tarawihRakat = 0,
    this.surah = '',
    this.para = '',
    this.fromAyah = '',
    this.toAyah = '',
    this.pages = 0,
    this.meaning = false,
    this.tafsir = false,
    required this.amal,
    this.challenge = false,
    this.fasted = false,
    this.grateful = '',
    this.better = '',
  });

  factory DayEntry.empty() => DayEntry.fromMap(null);

  factory DayEntry.fromMap(Map<String, dynamic>? m) {
    final s = (m?['salat'] as Map?) ?? const {};
    final nafl = (m?['nafl'] as Map?) ?? const {};
    final q = (m?['quran'] as Map?) ?? const {};
    return DayEntry(
      salat: {
        for (final p in prayers)
          p: {for (final k in salatKinds) k: _b((s[p] as Map?)?[k])},
      },
      tarawih: _b(nafl['tarawih']),
      tahajjud: _b(nafl['tahajjud']),
      witr: _b(nafl['witr']),
      chasht: _b(nafl['chasht']),
      tarawihRakat: _i(nafl['tarawihRakat']),
      surah: _s(q['surah']),
      para: _s(q['para']),
      fromAyah: _s(q['fromAyah']),
      toAyah: _s(q['toAyah']),
      pages: _i(q['pages']),
      meaning: _b(q['meaning']),
      tafsir: _b(q['tafsir']),
      amal: _bl(m?['amal'], amalItems.length),
      challenge: _b(m?['challenge']),
      fasted: _b(m?['fasted']),
      grateful: _s(m?['grateful']),
      better: _s(m?['better']),
    );
  }

  Map<String, dynamic> toMap() => {
        'salat': salat,
        'nafl': {'tarawih': tarawih, 'tahajjud': tahajjud, 'witr': witr, 'chasht': chasht, 'tarawihRakat': tarawihRakat},
        'quran': {
          'surah': surah,
          'para': para,
          'fromAyah': fromAyah,
          'toAyah': toAyah,
          'pages': pages,
          'meaning': meaning,
          'tafsir': tafsir,
        },
        'amal': amal,
        'challenge': challenge,
        'fasted': fasted,
        'grateful': grateful,
        'better': better,
      };

  int get fardCount => prayers.where((p) => salat[p]!['fard']!).length;
  int get sunnahCount => prayers.where((p) => salat[p]!['sunnah']!).length;
  int get jamaatCount => prayers.where((p) => salat[p]!['jamaat']!).length;
  int get amalCount => amal.where((a) => a).length;
  bool get quranDone => pages > 0 || surah.trim().isNotEmpty;

  /// দিনের পূর্ণতার হিসাব: ৫ ফরজ + ১২ আমল + রোজা + কুরআন + চ্যালেঞ্জ = ২০ পয়েন্ট
  static const maxScore = 20;
  int get score => fardCount + amalCount + (fasted ? 1 : 0) + (quranDone ? 1 : 0) + (challenge ? 1 : 0);
  double get percent => score / maxScore;
  bool get isEmpty => score == 0 && sunnahCount == 0 && jamaatCount == 0 && grateful.isEmpty && better.isEmpty;
}

class Goals {
  final List<String> goals; // ৫টি লক্ষ্য
  final List<bool> paras; // ৩০ পারা খতম ট্র্যাকার
  String duaList, prayFor;
  String achievements, nextRamadan;
  final List<bool> ibadah; // আমার ইবাদত কেমন ছিল (৫টি)
  final List<bool> habits; // যে অভ্যাস ধরে রাখতে চাই (৫টি)
  final List<String> extraHabits; // নিজের লেখা ২টি অভ্যাস
  final List<bool> extraHabitsOn;
  final List<bool> shawwal; // শাওয়ালের ৬ রোজা

  static const ibadahItems = [
    'অনেক বেড়েছে',
    'কিছুটা বেড়েছে',
    'নিয়মিত করার চেষ্টা করেছি',
    'একাকী দোয়া করার অভ্যাস হয়েছে',
    'নতুন কোনো মাসনুন দোয়া শিখেছি',
  ];
  static const habitItems = ['নিয়মিত কুরআন তিলাওয়াত', 'তাহাজ্জুদ', 'সকাল-সন্ধ্যার জিকির', 'দান-সদকা', 'প্রথম ওয়াক্তে সালাত'];

  Goals({
    required this.goals,
    required this.paras,
    this.duaList = '',
    this.prayFor = '',
    this.achievements = '',
    this.nextRamadan = '',
    required this.ibadah,
    required this.habits,
    required this.extraHabits,
    required this.extraHabitsOn,
    required this.shawwal,
  });

  factory Goals.fromMap(Map<String, dynamic>? m) => Goals(
        goals: _sl(m?['goals'], 5),
        paras: _bl(m?['paras'], 30),
        duaList: _s(m?['duaList']),
        prayFor: _s(m?['prayFor']),
        achievements: _s(m?['achievements']),
        nextRamadan: _s(m?['nextRamadan']),
        ibadah: _bl(m?['ibadah'], 5),
        habits: _bl(m?['habits'], 5),
        extraHabits: _sl(m?['extraHabits'], 2),
        extraHabitsOn: _bl(m?['extraHabitsOn'], 2),
        shawwal: _bl(m?['shawwal'], 6),
      );

  Map<String, dynamic> toMap() => {
        'goals': goals,
        'paras': paras,
        'duaList': duaList,
        'prayFor': prayFor,
        'achievements': achievements,
        'nextRamadan': nextRamadan,
        'ibadah': ibadah,
        'habits': habits,
        'extraHabits': extraHabits,
        'extraHabitsOn': extraHabitsOn,
        'shawwal': shawwal,
      };

  int get parasDone => paras.where((p) => p).length;
}

/// ৩০ দিনের ডেটা থেকে সারসংক্ষেপ।
class Summary {
  final Map<int, DayEntry> days;
  Summary(this.days);

  Iterable<DayEntry> get _all => days.values;
  int get daysFilled => _all.where((d) => !d.isEmpty).length;
  int get fasts => _all.where((d) => d.fasted).length;
  int get fard => _all.fold(0, (a, d) => a + d.fardCount);
  int get sunnah => _all.fold(0, (a, d) => a + d.sunnahCount);
  int get jamaat => _all.fold(0, (a, d) => a + d.jamaatCount);
  int get pages => _all.fold(0, (a, d) => a + d.pages);
  int get challenges => _all.where((d) => d.challenge).length;
  int get tarawih => _all.where((d) => d.tarawih).length;
  int get tahajjud => _all.where((d) => d.tahajjud).length;
  int amalDays(int i) => _all.where((d) => d.amal[i]).length;
  int prayerFard(String p) => _all.where((d) => d.salat[p]!['fard']!).length;

  /// আজকের দিন পর্যন্ত টানা কত দিন পাঁচ ওয়াক্ত ফরজ পূর্ণ হয়েছে।
  int fardStreak(int upToDay) {
    var n = 0;
    for (var d = upToDay; d >= 1; d--) {
      final e = days[d];
      if (e != null && e.fardCount == 5) {
        n++;
      } else if (d == upToDay) {
        continue; // আজকের দিন এখনো চলছে
      } else {
        break;
      }
    }
    return n;
  }
}
