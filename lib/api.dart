import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';
import 'token_store.dart';

/// সার্ভার (cPanel এর PHP + MySQL) থেকে আসা ত্রুটি, বাংলা বার্তাসহ।
class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

/// API এর ঠিকানা।
/// - build এর সময় `--dart-define=API_BASE=...` দিলে সেটিই ব্যবহার হয়।
/// - GitHub Pages বা নিজের কম্পিউটারে চললে batscompany.com/ramadan এর API।
/// - নিজের সার্ভারে (যেমন batscompany.com/ramadan) চললে একই ফোল্ডারের `api/index.php`।
Uri _apiUri() {
  const fromBuild = String.fromEnvironment('API_BASE');
  if (fromBuild.isNotEmpty) return Uri.parse(fromBuild);
  final here = Uri.base;
  final elsewhere = here.host.endsWith('github.io') || here.host == 'localhost' || here.host == '127.0.0.1' || !here.scheme.startsWith('http');
  if (elsewhere) return Uri.parse('https://batscompany.com/ramadan/api/index.php');
  return here.removeFragment().replace(query: '').resolve('api/index.php');
}

class Api {
  static final Uri base = _apiUri();
  static final http.Client _client = http.Client();

  static Future<Map<String, dynamic>> call(String action, {Map<String, Object?>? body, Map<String, String>? query}) async {
    final uri = base.replace(queryParameters: {'action': action, ...?query});
    final headers = <String, String>{
      if (body != null) 'Content-Type': 'application/json',
      if (Auth.instance.token != null) 'X-Auth-Token': Auth.instance.token!,
    };
    http.Response res;
    try {
      res = body == null
          ? await _client.get(uri, headers: headers).timeout(const Duration(seconds: 25))
          : await _client.post(uri, headers: headers, body: jsonEncode(body)).timeout(const Duration(seconds: 25));
    } catch (_) {
      throw ApiException('সার্ভারের সাথে সংযোগ করা যাচ্ছে না। ইন্টারনেট সংযোগ দেখুন।');
    }
    Map<String, dynamic> data;
    try {
      final d = jsonDecode(utf8.decode(res.bodyBytes));
      data = d is Map<String, dynamic> ? d : <String, dynamic>{};
    } catch (_) {
      throw ApiException('সার্ভার থেকে ঠিকমতো উত্তর আসেনি (${res.statusCode})।', res.statusCode);
    }
    if (res.statusCode == 401 && action != 'login') {
      Auth.instance._signedOutByServer();
    }
    if (res.statusCode >= 400) {
      throw ApiException((data['error'] as String?) ?? 'সমস্যা হয়েছে (${res.statusCode})।', res.statusCode);
    }
    return data;
  }
}

/// লগইন অবস্থা। AuthGate এটা শুনে লগইন পাতা বা অ্যাপ দেখায়।
class Auth extends ChangeNotifier {
  Auth._();
  static final Auth instance = Auth._();

  String? token;
  UserProfile? profile;
  bool ready = false;

  final _profileChanges = StreamController<UserProfile>.broadcast();
  Stream<UserProfile> get profileChanges => _profileChanges.stream;

  bool get signedIn => token != null && profile != null;

  /// অ্যাপ খোলার সময়: আগের লগইন থাকলে সার্ভার থেকে প্রোফাইল আনা।
  Future<void> init() async {
    token = TokenStore.read();
    if (token != null) {
      try {
        final d = await Api.call('me');
        profile = UserProfile.fromMap(d['profile'] as Map<String, dynamic>?);
      } on ApiException catch (e) {
        if (e.status == 401) {
          token = null;
          TokenStore.write(null);
        } else {
          // সার্ভার বা ইন্টারনেট সমস্যা: টোকেন রেখে দিই, পরে আবার চেষ্টা করা যাবে
          bootError = e.message;
        }
      }
    }
    ready = true;
    notifyListeners();
  }

  /// অ্যাপ খোলার সময় সার্ভারে পৌঁছানো না গেলে এই বার্তা দেখানো হয়।
  String? bootError;

  Future<void> retry() async {
    bootError = null;
    ready = false;
    notifyListeners();
    await init();
  }

  void _accept(Map<String, dynamic> d) {
    token = d['token'] as String?;
    profile = UserProfile.fromMap(d['profile'] as Map<String, dynamic>?);
    TokenStore.write(token);
    Db.reset();
    bootError = null;
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) async =>
      _accept(await Api.call('register', body: {'name': name, 'email': email, 'password': password}));

  Future<void> login(String email, String password) async =>
      _accept(await Api.call('login', body: {'email': email, 'password': password}));

  Future<String> requestReset(String email) async {
    final d = await Api.call('reset_request', body: {'email': email});
    return (d['message'] as String?) ?? 'পাসওয়ার্ড রিসেটের লিংক পাঠানো হয়েছে।';
  }

  Future<void> signOut() async {
    try {
      await Api.call('logout', body: const {});
    } catch (_) {}
    _clear();
  }

  void _signedOutByServer() {
    if (token != null) _clear();
  }

  void _clear() {
    token = null;
    profile = null;
    bootError = null;
    TokenStore.write(null);
    Db.reset();
    notifyListeners();
  }

  void _setProfile(UserProfile p) {
    profile = p;
    _profileChanges.add(p);
  }
}

/// লগইন করা ইউজারের নিজের ডেটা পড়া-লেখা (সার্ভারের MySQL ডেটাবেসে)।
class Db {
  static Map<int, DayEntry>? _days;
  static final _daysChanges = StreamController<Map<int, DayEntry>>.broadcast();

  static void reset() => _days = null;

  static Stream<UserProfile> profileStream() async* {
    final p = Auth.instance.profile;
    if (p != null) yield p;
    yield* Auth.instance.profileChanges;
  }

  static Future<void> updateProfile({String? name, String? ramadanStart, bool clearStart = false}) async {
    final d = await Api.call('profile', body: {
      if (name != null) 'name': name,
      if (ramadanStart != null) 'ramadanStart': ramadanStart,
      if (clearStart) 'ramadanStart': null,
    });
    Auth.instance._setProfile(UserProfile.fromMap(d['profile'] as Map<String, dynamic>?));
  }

  static Map<String, dynamic>? _map(Object? v) => v is Map<String, dynamic> ? v : null;

  static Future<DayEntry> loadDay(int day) async {
    final d = await Api.call('day_get', query: {'day': '$day'});
    return DayEntry.fromMap(_map(d['data']));
  }

  static Future<void> saveDay(int day, DayEntry e) async {
    await Api.call('day_save', body: {'day': day, 'data': e.toMap()});
    final days = _days;
    if (days != null) {
      days[day] = DayEntry.fromMap(e.toMap());
      _daysChanges.add(Map.of(days));
    }
  }

  static Future<Map<int, DayEntry>> _fetchDays() async {
    final d = await Api.call('days');
    final raw = _map(d['days']) ?? const {};
    final days = <int, DayEntry>{
      for (final k in raw.keys)
        if (int.tryParse(k) != null) int.parse(k): DayEntry.fromMap(_map(raw[k])),
    };
    _days = days;
    return days;
  }

  /// ৩০ দিনের ডেটা। প্রথমবার সার্ভার থেকে আনে (পরে মনে রাখে), তারপর কোনো দিন সংরক্ষণ হলে আবার পাঠায়।
  static Stream<Map<int, DayEntry>> allDaysStream() async* {
    yield Map.of(_days ?? await _fetchDays());
    yield* _daysChanges.stream;
  }

  static Future<Goals> loadGoals() async {
    final d = await Api.call('goals_get');
    return Goals.fromMap(_map(d['data']));
  }

  static Future<void> saveGoals(Goals g) => Api.call('goals_save', body: {'data': g.toMap()});
}
