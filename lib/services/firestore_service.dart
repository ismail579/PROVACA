import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/rehearsal.dart';

/// Firestore veri yapısı:
///   users/{uid}                      -> ad, e-posta, kişisel dolgu kelimeleri
///   users/{uid}/rehearsals/{id}      -> her provanın sonucu
/// Ses dosyası Firestore'a yüklenmez, sadece metin ve sonuçlar saklanır.
class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  DocumentReference<Map<String, dynamic>> userDoc(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> get _rehearsals =>
      userDoc(_uid).collection('rehearsals');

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

  /// Kullanıcının profilde eklediği dolgu kelimeleri.
  Future<List<String>> getCustomFillers() async {
    final snap = await userDoc(_uid).get();
    return List<String>.from(snap.data()?['customFillers'] as List? ?? const []);
  }

  Future<void> setCustomFillers(List<String> fillers) =>
      userDoc(_uid).set({'customFillers': fillers}, SetOptions(merge: true));

  /// Provayı kaydeder ve belge kimliğiyle birlikte geri döndürür.
  Future<Rehearsal> saveRehearsal(Rehearsal r) async {
    final ref = await _rehearsals.add(r.toMap());
    return r.copyWith(id: ref.id);
  }

  /// En yeniden eskiye provalar. Yeni prova eklenince liste kendiliğinden güncellenir.
  Stream<List<Rehearsal>> watchRehearsals() => _rehearsals
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Rehearsal.fromMap(d.id, d.data())).toList());

  Future<void> deleteRehearsal(String id) => _rehearsals.doc(id).delete();
}
