// সার্ভারের MySQL ডেটাবেসে যেভাবে ডেটা থাকে (api/ ফোল্ডার দেখুন):
//   dp_users     -> UserProfile
//   dp_days      -> প্রতি তারিখের DayEntry (JSON আকারে)
//   dp_settings  -> Settings (অভ্যাসের তালিকা ইত্যাদি, JSON আকারে)

const prayers = ['fajr', 'zuhr', 'asr', 'maghrib', 'isha'];
const prayerNames = {'fajr': 'ফজর', 'zuhr': 'যোহর', 'asr': 'আসর', 'maghrib': 'মাগরিব', 'isha': 'ইশা'};
const salatKinds = ['fard', 'sunnah', 'jamaat'];
const salatKindNames = {'fard': 'ফরজ', 'sunnah': 'সুন্নাত', 'jamaat': 'জামাতে'};

/// দৈনিক আমল (সবার জন্য একই)।
const amalItems = [
  'সকালের জিকির',
  'সন্ধ্যার জিকির',
  'ইস্তিগফার',
  'দরুদ শরিফ',
  'দান-সদকা / কারো উপকার',
  'ঘুমানোর আগের আমল',
  'মা-বাবা ও পরিবারকে সময়',
  'গিবত ও মিথ্যা থেকে বিরত',
];

/// দিনের সময়ভাগ (সময়সূচির জন্য)।
const scheduleSlots = ['fajr', 'morning', 'noon', 'afternoon', 'evening', 'night'];
const scheduleNames = {
  'fajr': 'ফজরের পর',
  'morning': 'সকাল',
  'noon': 'দুপুর',
  'afternoon': 'বিকাল',
  'evening': 'সন্ধ্যা',
  'night': 'রাত',
};

const moodNames = ['', 'খুব খারাপ', 'খারাপ', 'মোটামুটি', 'ভালো', 'খুব ভালো'];

const defaultHabits = ['ব্যায়াম / হাঁটা', 'বই পড়া', 'নতুন কিছু শেখা', 'স্ক্রিন টাইম কম রাখা'];

bool _b(Object? v) => v == true;

/// Map হলে সেটাই, না হলে খালি Map (সার্ভার খালি {} কে [] করে ফেরত দিতে পারে)।
Map<dynamic, dynamic> _mp(Object? v) => v is Map ? v : const {};
int _i(Object? v) => v is num ? v.toInt() : 0;
String _s(Object? v) => v is String ? v : '';
List<bool> _bl(Object? v, int n) {
  final l = v is List ? v : const [];
  return List.generate(n, (i) => i < l.length && l[i] == true);
}

/// তারিখকে 'YYYY-MM-DD' আকারে লেখে।
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class UserProfile {
  String name;
  String email;
  UserProfile({required this.name, required this.email});

  factory UserProfile.fromMap(Map<String, dynamic>? m) => UserProfile(name: _s(m?['name']), email: _s(m?['email']));
}

/// টু-ডু বা মূল কাজের একটি লাইন।
class Task {
  String text;
  bool done;
  Task(this.text, [this.done = false]);

  factory Task.fromMap(Object? m) => m is Map ? Task(_s(m['t']), _b(m['d'])) : Task('');
  Map<String, dynamic> toMap() => {'t': text, 'd': done};
}

/// একটি তারিখের পাতা।
class DayEntry {
  final Map<String, Map<String, bool>> salat;
  bool tahajjud, witr, chasht;
  int quranPages;
  String quranNote;
  final List<bool> amal;
  final List<Task> top3;
  final List<Task> todos;
  final Map<String, String> schedule;
  final Map<String, bool> habits;
  int water;
  int sleep;
  int mood;
  String grateful, notes, tomorrow;

  DayEntry({
    required this.salat,
    required this.tahajjud,
    required this.witr,
    required this.chasht,
    required this.quranPages,
    required this.quranNote,
    required this.amal,
    required this.top3,
    required this.todos,
    required this.schedule,
    required this.habits,
    required this.water,
    required this.sleep,
    required this.mood,
    required this.grateful,
    required this.notes,
    required this.tomorrow,
  });

  factory DayEntry.empty() => DayEntry.fromMap(null);

  factory DayEntry.fromMap(Map<String, dynamic>? m) {
    final s = _mp(m?['salat']);
    final nafl = _mp(m?['nafl']);
    final q = _mp(m?['quran']);
    final sch = _mp(m?['schedule']);
    final hab = _mp(m?['habits']);
    final top = m?['top3'] is List ? m!['top3'] as List : const [];
    final todos = m?['todos'] is List ? m!['todos'] as List : const [];
    return DayEntry(
      salat: {
        for (final p in prayers)
          p: {for (final k in salatKinds) k: _b(_mp(s[p])[k])},
      },
      tahajjud: _b(nafl['tahajjud']),
      witr: _b(nafl['witr']),
      chasht: _b(nafl['chasht']),
      quranPages: _i(q['pages']),
      quranNote: _s(q['note']),
      amal: _bl(m?['amal'], amalItems.length),
      top3: List.generate(3, (i) => i < top.length ? Task.fromMap(top[i]) : Task('')),
      todos: [for (final t in todos) Task.fromMap(t)],
      schedule: {for (final k in scheduleSlots) k: _s(sch[k])},
      habits: {
        for (final e in hab.entries)
          if (e.key is String) e.key as String: _b(e.value),
      },
      water: _i(m?['water']),
      sleep: _i(m?['sleep']),
      mood: _i(m?['mood']).clamp(0, 5),
      grateful: _s(m?['grateful']),
      notes: _s(m?['notes']),
      tomorrow: _s(m?['tomorrow']),
    );
  }

  Map<String, dynamic> toMap() => {
        'salat': salat,
        'nafl': {'tahajjud': tahajjud, 'witr': witr, 'chasht': chasht},
        'quran': {'pages': quranPages, 'note': quranNote},
        'amal': amal,
        'top3': [for (final t in top3) t.toMap()],
        'todos': [for (final t in todos) t.toMap()],
        'schedule': schedule,
        'habits': habits,
        'water': water,
        'sleep': sleep,
        'mood': mood,
        'grateful': grateful,
        'notes': notes,
        'tomorrow': tomorrow,
      };

  DayEntry copy() => DayEntry.fromMap(Map<String, dynamic>.from(_deepCopy(toMap()) as Map));

  int get fardCount => prayers.where((p) => salat[p]!['fard']!).length;
  int get jamaatCount => prayers.where((p) => salat[p]!['jamaat']!).length;
  int get amalCount => amal.where((x) => x).length;
  List<Task> get filledTop3 => top3.where((t) => t.text.trim().isNotEmpty).toList();
  int get top3Done => filledTop3.where((t) => t.done).length;
  int get todosDone => todos.where((t) => t.done).length;
  int habitsDone(List<String> names) => names.where((h) => habits[h] == true).length;

  bool get isEmpty => percentFor(const [], 8) == 0 && notes.isEmpty && grateful.isEmpty && todos.isEmpty;

  /// দিনের পূর্ণতা (০ থেকে ১): ফরজ সালাত, আমল, মূল কাজ, অভ্যাস, পানি আর কুরআন মিলিয়ে।
  double percentFor(List<String> habitNames, int waterGoal) {
    final top = filledTop3;
    var done = fardCount + amalCount + top3Done + habitsDone(habitNames);
    var total = 5 + amalItems.length + top.length + habitNames.length;
    total += 2;
    if (waterGoal > 0 && water >= waterGoal) done++;
    if (quranPages > 0) done++;
    return total == 0 ? 0 : done / total;
  }
}

Object? _deepCopy(Object? v) {
  if (v is Map) return {for (final e in v.entries) e.key: _deepCopy(e.value)};
  if (v is List) return [for (final x in v) _deepCopy(x)];
  return v;
}

/// নামাজের সময়ের জন্য জায়গা: বিভাগীয় শহর (নাম, অক্ষাংশ, দ্রাঘিমাংশ)।
const places = <String, (String, double, double)>{
  'dhaka': ('ঢাকা', 23.8103, 90.4125),
  'chattogram': ('চট্টগ্রাম', 22.3569, 91.7832),
  'sylhet': ('সিলেট', 24.8949, 91.8687),
  'rajshahi': ('রাজশাহী', 24.3745, 88.6042),
  'khulna': ('খুলনা', 22.8456, 89.5403),
  'barishal': ('বরিশাল', 22.7010, 90.3535),
  'rangpur': ('রংপুর', 25.7439, 89.2752),
  'mymensingh': ('ময়মনসিংহ', 24.7471, 90.4203),
};

/// ইউজারের নিজস্ব সেটিংস।
class Settings {
  final List<String> habits;
  int waterGoal;

  /// হিজরি তারিখ কত দিন সরাতে হবে (বাংলাদেশে সাধারণত সৌদি আরবের এক দিন পরে মাস শুরু হয়, তাই -১)।
  int hijriOffset;

  /// places এর একটি key, অথবা 'gps' (ব্রাউজার থেকে নেওয়া অবস্থান)।
  String place;
  double gpsLat, gpsLng;

  Settings({
    required this.habits,
    required this.waterGoal,
    required this.hijriOffset,
    required this.place,
    required this.gpsLat,
    required this.gpsLng,
  });

  factory Settings.fromMap(Map<String, dynamic>? m) {
    final h = m?['habits'];
    double d(Object? v) => v is num ? v.toDouble() : 0;
    final place = m?['place'];
    return Settings(
      habits: h is List ? [for (final x in h) if (x is String && x.trim().isNotEmpty) x] : List.of(defaultHabits),
      waterGoal: m == null || m['waterGoal'] is! num ? 8 : (m['waterGoal'] as num).toInt().clamp(0, 20),
      hijriOffset: m == null || m['hijriOffset'] is! num ? -1 : (m['hijriOffset'] as num).toInt().clamp(-3, 3),
      place: place is String && (place == 'gps' || places.containsKey(place)) ? place : 'dhaka',
      gpsLat: d(m?['gpsLat']).clamp(-90, 90).toDouble(),
      gpsLng: d(m?['gpsLng']).clamp(-180, 180).toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
        'habits': habits,
        'waterGoal': waterGoal,
        'hijriOffset': hijriOffset,
        'place': place,
        'gpsLat': gpsLat,
        'gpsLng': gpsLng,
      };

  String get placeName => place == 'gps' ? 'আমার অবস্থান' : places[place]!.$1;
  double get lat => place == 'gps' ? gpsLat : places[place]!.$2;
  double get lng => place == 'gps' ? gpsLng : places[place]!.$3;
}

/// কয়েক দিনের হিসাব (অগ্রগতি পাতার জন্য)।
class Summary {
  final int days;
  int fard = 0, jamaat = 0, amal = 0, quranPages = 0, top3Done = 0, top3Total = 0, waterDays = 0, sleepSum = 0, sleepDays = 0;
  final Map<String, int> habit = {};
  final List<int> moods = List.filled(6, 0);
  int fardStreak = 0;

  Summary(this.days);

  /// [entries]: তারিখ ('YYYY-MM-DD') অনুযায়ী পাতা। [end] থেকে পেছনে [days] দিন গোনা হয়।
  factory Summary.of(Map<String, DayEntry> entries, DateTime end, int days, Settings s) {
    final r = Summary(days);
    for (final h in s.habits) {
      r.habit[h] = 0;
    }
    for (var i = 0; i < days; i++) {
      final e = entries[isoDate(end.subtract(Duration(days: i)))];
      if (e == null) continue;
      r.fard += e.fardCount;
      r.jamaat += e.jamaatCount;
      r.amal += e.amalCount;
      r.quranPages += e.quranPages;
      r.top3Done += e.top3Done;
      r.top3Total += e.filledTop3.length;
      if (s.waterGoal > 0 && e.water >= s.waterGoal) r.waterDays++;
      if (e.sleep > 0) {
        r.sleepSum += e.sleep;
        r.sleepDays++;
      }
      for (final h in s.habits) {
        if (e.habits[h] == true) r.habit[h] = r.habit[h]! + 1;
      }
      r.moods[e.mood]++;
    }
    // আজ থেকে পেছনে টানা কত দিন ৫ ওয়াক্ত ফরজ (আজ অসম্পূর্ণ হলে গতকাল থেকে গোনা)
    var i = 0;
    final today = entries[isoDate(end)];
    if (today == null || today.fardCount < 5) i = 1;
    for (; i < 400; i++) {
      final e = entries[isoDate(end.subtract(Duration(days: i)))];
      if (e == null || e.fardCount < 5) break;
      r.fardStreak++;
    }
    return r;
  }
}
