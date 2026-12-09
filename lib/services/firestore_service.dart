import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore veri yapısı:
///   users/{uid}                      -> ad, e-posta, kişisel dolgu kelimeleri
///   users/{uid}/rehearsals/{id}      -> her provanın sonucu
class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> userDoc(String uid) =>
      _db.collection('users').doc(uid);

  Future<void> createUserProfile({
    required String uid,
    required String name,
    required String email,
  }) {
    return userDoc(uid).set({
      'name': name,
      'email': email,
      'customFillers': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
