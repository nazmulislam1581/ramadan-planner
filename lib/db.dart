import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';

/// Firestore এ ইউজারের নিজের ডেটা পড়া-লেখা।
class Db {
  static final _fs = FirebaseFirestore.instance;

  static String get uid => FirebaseAuth.instance.currentUser!.uid;
  static DocumentReference<Map<String, dynamic>> get _user => _fs.collection('users').doc(uid);
  static String dayId(int day) => day.toString().padLeft(2, '0');

  static Stream<UserProfile> profileStream() =>
      _user.snapshots().map((s) => UserProfile.fromMap(s.data()));

  static Future<void> createProfile(String name, String email) => _user.set({
        'name': name,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  static Future<void> updateProfile({String? name, String? ramadanStart, bool clearStart = false}) => _user.set({
        if (name != null) 'name': name,
        if (ramadanStart != null) 'ramadanStart': ramadanStart,
        if (clearStart) 'ramadanStart': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  static Future<DayEntry> loadDay(int day) async {
    final s = await _user.collection('days').doc(dayId(day)).get();
    return DayEntry.fromMap(s.data());
  }

  static Future<void> saveDay(int day, DayEntry e) =>
      _user.collection('days').doc(dayId(day)).set({...e.toMap(), 'updatedAt': FieldValue.serverTimestamp()});

  static Stream<Map<int, DayEntry>> allDaysStream() => _user.collection('days').snapshots().map((q) => {
        for (final d in q.docs)
          if (int.tryParse(d.id) != null) int.parse(d.id): DayEntry.fromMap(d.data()),
      });

  static Future<Goals> loadGoals() async {
    final s = await _user.collection('meta').doc('goals').get();
    return Goals.fromMap(s.data());
  }

  static Future<void> saveGoals(Goals g) => _user.collection('meta').doc('goals').set(g.toMap());
}
