import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/rehearsal.dart';
import 'firestore_service.dart';
import 'local_db_service.dart';

/// Ekranlar provalara bu sınıf üzerinden ulaşır.
/// Ana kaynak Firestore'dur; her güncellemede veriler SQLite'a da yazılır.
/// Firestore'a ulaşılamazsa SQLite'taki son kopya gösterilir.
class RehearsalRepository {
  RehearsalRepository._();
  static final RehearsalRepository instance = RehearsalRepository._();

  final _remote = FirestoreService.instance;
  final _local = LocalDbService.instance;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  /// Önce yerel kopyayı hemen gösterir, sonra Firestore'dan gelen canlı veriyle günceller.
  Stream<List<Rehearsal>> watch() async* {
    final uid = _uid;
    yield await _local.getAll(uid);
    try {
      await for (final list in _remote.watchRehearsals()) {
        await _local.replaceAll(uid, list);
        yield list;
      }
    } catch (e) {
      // İnternet yok ya da başka bir hata: yerel kopyada kal.
      debugPrint('Firestore dinlenemedi, yerel kopya kullanılıyor: $e');
      yield await _local.getAll(uid);
    }
  }

  Future<Rehearsal> save(Rehearsal r) async {
    final saved = await _remote.saveRehearsal(r);
    await _local.upsert(_uid, saved);
    return saved;
  }

  Future<void> delete(String id) async {
    await _remote.deleteRehearsal(id);
    await _local.delete(id);
  }
}
