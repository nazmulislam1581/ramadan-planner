import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

/// Firebase এর সাথে সংযোগ করে। কোনো সমস্যা হলে বাংলায় একটা বার্তা ফেরত দেয়, না হলে null।
Future<String?> initFirebase() async {
  const opts = DefaultFirebaseOptions.web;
  if (opts.apiKey.startsWith('REPLACE')) {
    return 'Firebase এখনো সেটআপ করা হয়নি। lib/firebase_options.dart ফাইলে '
        'Firebase console এর web app config বসাতে হবে।';
  }
  try {
    await Firebase.initializeApp(options: opts);
    return null;
  } catch (e) {
    return 'Firebase এর সাথে সংযোগ করা যায়নি: $e';
  }
}
