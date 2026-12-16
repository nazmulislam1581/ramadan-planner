import 'package:web/web.dart' as web;

/// লগইন টোকেন ব্রাউজারে (localStorage) রাখা হয়, যাতে পরের বার আবার লগইন করতে না হয়।
class TokenStore {
  static const _key = 'dp_token';

  static String? read() {
    try {
      return web.window.localStorage.getItem(_key);
    } catch (_) {
      return null;
    }
  }

  static void write(String? token) {
    try {
      if (token == null) {
        web.window.localStorage.removeItem(_key);
      } else {
        web.window.localStorage.setItem(_key, token);
      }
    } catch (_) {
      // প্রাইভেট মোডে localStorage না থাকলে শুধু এই সেশনে লগইন থাকবে।
    }
  }
}
