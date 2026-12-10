import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/feedback.dart';
import '../models/rehearsal.dart';

/// Provaların telefondaki SQLite kopyası.
/// İnternet yokken geçmiş ve istatistikler buradan gösterilir.
class LocalDbService {
  LocalDbService._();
  static final LocalDbService instance = LocalDbService._();

  Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'provaca.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE rehearsals (
            id            TEXT PRIMARY KEY,
            uid           TEXT NOT NULL,
            title         TEXT NOT NULL,
            created_at    INTEGER NOT NULL,
            duration_sec  INTEGER NOT NULL,
            target_sec    INTEGER,
            transcript    TEXT NOT NULL,
            word_count    INTEGER NOT NULL,
            wpm           REAL NOT NULL,
            filler_counts TEXT NOT NULL,
            score         INTEGER NOT NULL,
            feedback      TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_rehearsals_uid ON rehearsals(uid, created_at)');
      },
    );
    return _db!;
  }

  Map<String, Object?> _toRow(String uid, Rehearsal r) => {
        'id': r.id,
        'uid': uid,
        'title': r.title,
        'created_at': r.createdAt.millisecondsSinceEpoch,
        'duration_sec': r.durationSec,
        'target_sec': r.targetSec,
        'transcript': r.transcript,
        'word_count': r.wordCount,
        'wpm': r.wpm,
        'filler_counts': jsonEncode(r.fillerCounts),
        'score': r.feedback.score,
        'feedback': jsonEncode(r.feedback.toMap()),
      };

  Rehearsal _fromRow(Map<String, Object?> row) => Rehearsal(
        id: row['id'] as String,
        title: row['title'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
        durationSec: row['duration_sec'] as int,
        targetSec: row['target_sec'] as int?,
        transcript: row['transcript'] as String,
        wordCount: row['word_count'] as int,
        wpm: (row['wpm'] as num).toDouble(),
        fillerCounts: (jsonDecode(row['filler_counts'] as String) as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toInt())),
        feedback: AiFeedback.fromMap(jsonDecode(row['feedback'] as String) as Map<String, dynamic>),
      );

  /// Tek provayı ekler ya da günceller.
  Future<void> upsert(String uid, Rehearsal r) async {
    final db = await _database;
    await db.insert('rehearsals', _toRow(uid, r), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Firestore'dan gelen listeyi yerel kopyaya aynen yansıtır
  /// (başka cihazda silinen provalar burada da silinir).
  Future<void> replaceAll(String uid, List<Rehearsal> list) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('rehearsals', where: 'uid = ?', whereArgs: [uid]);
      final batch = txn.batch();
      for (final r in list) {
        batch.insert('rehearsals', _toRow(uid, r));
      }
      await batch.commit(noResult: true);
    });
  }

  /// En yeniden eskiye provalar.
  Future<List<Rehearsal>> getAll(String uid) async {
    final db = await _database;
    final rows = await db.query(
      'rehearsals',
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'created_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete('rehearsals', where: 'id = ?', whereArgs: [id]);
  }
}
