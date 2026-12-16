// Firebase web settings.
//
// এই মানগুলো গোপন নয়: সাইট খুললে প্রত্যেক ভিজিটরের ব্রাউজারই এগুলো পায়।
// ডেটা সুরক্ষিত থাকে Firebase Authentication আর firestore.rules দিয়ে, এই ফাইল লুকিয়ে নয়।
//
// Firebase console > Project settings > Your apps > Web app এর firebaseConfig থেকে
// মানগুলো এখানে বসাতে হবে।
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC1OiI9hYfeKVLVTQuDc-VyWPsHsW1N7RA',
    appId: '1:1002089639513:web:930a560a0a273234ed0b48',
    messagingSenderId: '1002089639513',
    projectId: 'ramadan-planner-7a37d',
    authDomain: 'ramadan-planner-7a37d.firebaseapp.com',
    storageBucket: 'ramadan-planner-7a37d.firebasestorage.app',
  );

  static FirebaseOptions get currentPlatform => web;
}
