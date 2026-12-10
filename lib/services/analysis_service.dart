import '../utils/turkish_text.dart';

/// Metnin bir parçası: dolgu kelimesi mi değil mi (sonuç ekranında renklendirmek için).
class TextSegment {
  final String text;
  final bool isFiller;
  const TextSegment(this.text, this.isFiller);
}

/// Yerel analiz sonucu. Bu hesaplar yapay zekaya bırakılmaz,
/// her seferinde aynı sonucu veren kendi Dart kodumuzla yapılır.
class SpeechMetrics {
  /// Anlamlı kelime sayısı ("ııı" gibi duraksamalar hariç).
  final int wordCount;

  /// Dakikadaki kelime sayısı (WPM).
  final double wpm;

  /// Her dolgu kelimesinin kaç kez geçtiği. Örn. {"yani": 4, "ııı": 7}
  final Map<String, int> fillerCounts;

  /// Renklendirilmiş metin parçaları.
  final List<TextSegment> segments;

  const SpeechMetrics({
    required this.wordCount,
    required this.wpm,
    required this.fillerCounts,
    required this.segments,
  });

  int get fillerTotal => fillerCounts.values.fold(0, (a, b) => a + b);
}

class AnalysisService {
  /// Varsayılan dolgu kelimeleri (raporda belirtilenler).
  static const defaultFillers = ['şey', 'yani', 'işte', 'hani'];

  /// "ııı", "eee", "ıımm", "hmm" gibi duraksama sesleri tek başlık altında sayılır.
  static const hesitationKey = 'ııı';
  static final _hesitation =
      RegExp(r'^(ı{2,}m*|ı+m{1,}|e{2,}m*|e+h+|a{2,}|ah+|hı+m*|h?m{2,}|ö{2,}h*)$');

  /// Türkçe sunumlar için rahat dinlenen hız aralığı (kelime/dakika).
  /// Türkçe kelimeler eklerle uzadığı için İngilizceden daha düşük tutuldu.
  static const idealMinWpm = 90;
  static const idealMaxWpm = 130;

  static bool isHesitation(String normalizedWord) => _hesitation.hasMatch(normalizedWord);

  /// Asıl hesaplama. [customFillers] kullanıcının profilde eklediği kelimelerdir,
  /// birden fazla kelimeden oluşabilir ("bir şekilde" gibi).
  static SpeechMetrics analyze({
    required String transcript,
    required Duration duration,
    List<String> customFillers = const [],
  }) {
    // Aranacak dolgu ifadeleri, kelime listesi olarak. Uzun ifadeler önce denenir.
    final phrases = {
      ...defaultFillers,
      ...customFillers.map((f) => trLower(f.trim())).where((f) => f.isNotEmpty),
    }.map(normalizeWords).where((p) => p.isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    // Metni boşlukları da koruyarak parçala; böylece ekranda aynen gösterebiliriz.
    final raw = RegExp(r'\S+|\s+').allMatches(transcript).map((m) => m.group(0)!).toList();
    // Sadece kelime olan parçaların indeksleri ve normalize halleri.
    final wordIdx = <int>[];
    final norm = <String>[];
    for (var i = 0; i < raw.length; i++) {
      if (raw[i].trim().isEmpty) continue;
      final n = stripPunctuation(trLower(raw[i]));
      if (n.isEmpty) continue;
      wordIdx.add(i);
      norm.add(n);
    }

    final counts = <String, int>{};
    final fillerRaw = <int>{}; // dolgu olarak işaretlenen raw indeksleri
    var meaningfulWords = 0;

    var w = 0;
    while (w < norm.length) {
      if (isHesitation(norm[w])) {
        counts[hesitationKey] = (counts[hesitationKey] ?? 0) + 1;
        fillerRaw.add(wordIdx[w]);
        w++;
        continue;
      }
      List<String>? hit;
      for (final p in phrases) {
        if (w + p.length > norm.length) continue;
        var same = true;
        for (var k = 0; k < p.length; k++) {
          if (norm[w + k] != p[k]) {
            same = false;
            break;
          }
        }
        if (same) {
          hit = p;
          break;
        }
      }
      if (hit != null) {
        final key = hit.join(' ');
        counts[key] = (counts[key] ?? 0) + 1;
        // Çok kelimeli ifadede aradaki boşluklar da renklensin.
        for (var i = wordIdx[w]; i <= wordIdx[w + hit.length - 1]; i++) {
          fillerRaw.add(i);
        }
        meaningfulWords += hit.length;
        w += hit.length;
      } else {
        meaningfulWords++;
        w++;
      }
    }

    // Yan yana aynı türdeki parçaları birleştir.
    final segments = <TextSegment>[];
    for (var i = 0; i < raw.length; i++) {
      final f = fillerRaw.contains(i);
      if (segments.isNotEmpty && segments.last.isFiller == f) {
        segments[segments.length - 1] = TextSegment(segments.last.text + raw[i], f);
      } else {
        segments.add(TextSegment(raw[i], f));
      }
    }

    final minutes = duration.inMilliseconds / 60000;
    final wpm = minutes > 0 ? meaningfulWords / minutes : 0.0;

    // Çoktan aza sırala.
    final sorted = Map.fromEntries(
      counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );

    return SpeechMetrics(
      wordCount: meaningfulWords,
      wpm: wpm,
      fillerCounts: sorted,
      segments: segments,
    );
  }

  static String speedLabel(double wpm) {
    if (wpm < idealMinWpm) return 'Yavaş';
    if (wpm > idealMaxWpm) return 'Hızlı';
    return 'İdeal';
  }
}
