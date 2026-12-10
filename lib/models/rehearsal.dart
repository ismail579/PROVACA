import 'package:cloud_firestore/cloud_firestore.dart';

import 'feedback.dart';

/// Bir provanın tüm sonucu. Firestore'a bu haliyle kaydedilir.
class Rehearsal {
  final String? id;
  final String title;
  final DateTime createdAt;
  final int durationSec;
  final int? targetSec;
  final String transcript;
  final int wordCount;
  final double wpm;
  final Map<String, int> fillerCounts;
  final AiFeedback feedback;

  const Rehearsal({
    this.id,
    required this.title,
    required this.createdAt,
    required this.durationSec,
    this.targetSec,
    required this.transcript,
    required this.wordCount,
    required this.wpm,
    required this.fillerCounts,
    required this.feedback,
  });

  int get fillerTotal => fillerCounts.values.fold(0, (a, b) => a + b);

  /// Dakikada kaç dolgu kelimesi kullanıldı.
  double get fillersPerMinute => durationSec > 0 ? fillerTotal / (durationSec / 60) : 0;

  Rehearsal copyWith({String? id}) => Rehearsal(
        id: id ?? this.id,
        title: title,
        createdAt: createdAt,
        durationSec: durationSec,
        targetSec: targetSec,
        transcript: transcript,
        wordCount: wordCount,
        wpm: wpm,
        fillerCounts: fillerCounts,
        feedback: feedback,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'createdAt': Timestamp.fromDate(createdAt),
        'durationSec': durationSec,
        'targetSec': targetSec,
        'transcript': transcript,
        'wordCount': wordCount,
        'wpm': wpm,
        'fillerCounts': fillerCounts,
        'fillerTotal': fillerTotal,
        'score': feedback.score,
        'feedback': feedback.toMap(),
      };

  factory Rehearsal.fromMap(String id, Map<String, dynamic> m) => Rehearsal(
        id: id,
        title: m['title'] as String? ?? 'Adsız prova',
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        durationSec: (m['durationSec'] as num?)?.toInt() ?? 0,
        targetSec: (m['targetSec'] as num?)?.toInt(),
        transcript: m['transcript'] as String? ?? '',
        wordCount: (m['wordCount'] as num?)?.toInt() ?? 0,
        wpm: (m['wpm'] as num?)?.toDouble() ?? 0,
        fillerCounts: (m['fillerCounts'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, (v as num).toInt())),
        feedback: AiFeedback.fromMap(m['feedback'] as Map<String, dynamic>? ?? {}),
      );
}
