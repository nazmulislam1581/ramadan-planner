import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// ব্রাউজার থেকে বর্তমান অবস্থান (অক্ষাংশ, দ্রাঘিমাংশ) নেয়। ব্রাউজার অনুমতি চাইবে।
Future<(double, double)> currentPosition() {
  final c = Completer<(double, double)>();
  try {
    web.window.navigator.geolocation.getCurrentPosition(
      ((web.GeolocationPosition p) {
        if (!c.isCompleted) c.complete((p.coords.latitude, p.coords.longitude));
      }).toJS,
      ((web.GeolocationPositionError e) {
        if (!c.isCompleted) {
          c.completeError(e.code == 1 ? 'অবস্থান জানার অনুমতি দেওয়া হয়নি।' : 'অবস্থান পাওয়া যায়নি।');
        }
      }).toJS,
      web.PositionOptions(enableHighAccuracy: false, timeout: 15000, maximumAge: 3600000),
    );
  } catch (_) {
    if (!c.isCompleted) c.completeError('এই ব্রাউজারে অবস্থান জানা যায় না।');
  }
  return c.future;
}
