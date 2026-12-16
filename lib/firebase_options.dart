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
    apiKey: 'REPLACE_WITH_API_KEY',
    appId: 'REPLACE_WITH_APP_ID',
    messagingSenderId: 'REPLACE_WITH_SENDER_ID',
    projectId: 'REPLACE_WITH_PROJECT_ID',
    authDomain: 'REPLACE_WITH_PROJECT_ID.firebaseapp.com',
    storageBucket: 'REPLACE_WITH_PROJECT_ID.firebasestorage.app',
  );

  static FirebaseOptions get currentPlatform => web;
}
