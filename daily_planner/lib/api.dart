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
/// - নিজের কম্পিউটারে বা GitHub Pages এ চললে batscompany.com/dailyplanner এর API।
/// - সার্ভারে চললে একই ফোল্ডারের `api/index.php`।
Uri _apiUri() {
  const fromBuild = String.fromEnvironment('API_BASE');
  if (fromBuild.isNotEmpty) return Uri.parse(fromBuild);
  final here = Uri.base;
  final elsewhere = here.host.endsWith('github.io') || here.host == 'localhost' || here.host == '127.0.0.1' || !here.scheme.startsWith('http');
  if (elsewhere) return Uri.parse('https://batscompany.com/dailyplanner/api/index.php');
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

  /// অ্যাপ খোলার সময় সার্ভারে পৌঁছানো না গেলে এই বার্তা দেখানো হয়।
  String? bootError;

  bool get signedIn => token != null && profile != null;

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
          bootError = e.message;
        }
      }
    }
    ready = true;
    notifyListeners();
  }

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

  Future<void> updateName(String name) async {
    final d = await Api.call('profile', body: {'name': name});
    profile = UserProfile.fromMap(d['profile'] as Map<String, dynamic>?);
    notifyListeners();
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
}

/// লগইন করা ইউজারের নিজের ডেটা পড়া-লেখা। একবার আনা দিনগুলো মনে রাখে।
class Db {
  static final Map<String, DayEntry> _cache = {};

  /// কোনো দিন সংরক্ষণ হলে খবর দেয় (ক্যালেন্ডার ও অগ্রগতি পাতা নতুন করে আঁকে)।
  static final changes = StreamController<String>.broadcast();

  /// ইউজারের সেটিংস (অভ্যাসের তালিকা ইত্যাদি)। লগইনের পর HomeShell লোড করে।
  static final settings = ValueNotifier<Settings?>(null);

  static void reset() {
    _cache.clear();
    settings.value = null;
  }

  static Map<String, dynamic>? _map(Object? v) => v is Map<String, dynamic> ? v : null;

  static Future<DayEntry> loadDay(DateTime d) async {
    final key = isoDate(d);
    final res = await Api.call('day_get', query: {'date': key});
    final e = DayEntry.fromMap(_map(res['data']));
    _cache[key] = e.copy();
    return e;
  }

  static Future<void> saveDay(DateTime d, DayEntry e) async {
    final key = isoDate(d);
    await Api.call('day_save', body: {'date': key, 'data': e.toMap()});
    _cache[key] = e.copy();
    changes.add(key);
  }

  /// from থেকে to পর্যন্ত সব দিন সার্ভার থেকে আনে।
  static Future<Map<String, DayEntry>> range(DateTime from, DateTime to) async {
    final res = await Api.call('days', query: {'from': isoDate(from), 'to': isoDate(to)});
    final raw = _map(res['days']) ?? const {};
    for (final k in raw.keys) {
      _cache[k] = DayEntry.fromMap(_map(raw[k]));
    }
    return cached(from, to);
  }

  /// আগে আনা দিনগুলো থেকে from-to এর মধ্যেরগুলো।
  static Map<String, DayEntry> cached(DateTime from, DateTime to) {
    final a = isoDate(from), b = isoDate(to);
    return {
      for (final e in _cache.entries)
        if (e.key.compareTo(a) >= 0 && e.key.compareTo(b) <= 0) e.key: e.value,
    };
  }

  static Future<Settings> loadSettings() async {
    final res = await Api.call('settings_get');
    final s = Settings.fromMap(_map(res['data']));
    settings.value = s;
    return s;
  }

  static Future<void> saveSettings(Settings s) async {
    await Api.call('settings_save', body: {'data': s.toMap()});
    settings.value = Settings.fromMap(s.toMap());
  }
}
