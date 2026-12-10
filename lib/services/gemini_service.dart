import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../models/feedback.dart';
import 'analysis_service.dart';

/// Gemini ile iki iş yapılır:
///  1) Ses kaydını kelimesi kelimesine yazıya dökmek.
///  2) Metin ve bizim hesapladığımız ölçümlere bakıp puan ve öneri üretmek.
/// Gemini'ye Firebase AI Logic üzerinden erişilir; API anahtarı uygulamada tutulmaz.
class GeminiService {
  GeminiService._();
  static final GeminiService instance = GeminiService._();

  /// Önce ana model denenir. Google tarafında yoğunluk ("overloaded"), kota dolması
  /// ya da cevabın gecikmesi olursa aynı modelde ısrar edilmez, hemen yedek modele
  /// geçilir. Hiçbiri cevap vermezse kısa bir bekleyip tur tekrarlanır.
  static const _models = ['gemini-3.8-flash', 'gemini-3.5-flash-lite'];
  static const _retryDelays = [Duration(seconds: 2), Duration(seconds: 5)];

  /// Sorun çıkaran model bir süre "dinlenmeye" alınır; bu sürede önce diğer model
  /// denenir. Kotası dolan modelin her istekte boşuna beklemesinin önüne geçer.
  static const _quotaCooldown = Duration(minutes: 10);
  static const _busyCooldown = Duration(minutes: 1);
  final _cooldownUntil = <String, DateTime>{};

  final _ai = FirebaseAI.googleAI();

  static final _transcribeConfig = GenerationConfig(temperature: 0);

  static final _coachConfig = GenerationConfig(
    temperature: 0.4,
    responseMimeType: 'application/json',
    responseSchema: Schema.object(
      properties: {
        'score': Schema.integer(description: '0-100 arası genel puan'),
        'summary': Schema.string(description: 'Bir iki cümlelik genel değerlendirme'),
        'strengths': Schema.array(items: Schema.string(), minItems: 2, maxItems: 3),
        'improvements': Schema.array(items: Schema.string(), minItems: 3, maxItems: 3),
        'fluency': Schema.string(description: 'Akıcılık hakkında kısa yorum'),
      },
      propertyOrdering: ['score', 'summary', 'strengths', 'improvements', 'fluency'],
    ),
  );

  /// Geçici hatalar: sunucu yoğun, geçici olarak kapalı, kota dolu ya da cevap gecikti.
  static bool _isTemporary(Object e) {
    if (e is QuotaExceeded || e is TimeoutException) return true;
    final msg = e.toString().toLowerCase();
    return msg.contains('overloaded') ||
        msg.contains('unavailable') ||
        msg.contains('503') ||
        msg.contains('try again') ||
        msg.contains('deadline');
  }

  /// Dinlenmede olmayan modeller; hepsi dinlenmedeyse yine de hepsi denenir.
  List<String> _availableModels() {
    final now = DateTime.now();
    final ready = _models.where((m) => !(_cooldownUntil[m]?.isAfter(now) ?? false)).toList();
    return ready.isEmpty ? _models : ready;
  }

  /// İsteği sırayla modellere gönderir. Bir model hata verirse sıradakine geçilir.
  Future<String> _generate(
    List<Content> prompt,
    GenerationConfig config, {
    required Duration timeout,
  }) async {
    Object? lastError;
    for (var round = 0; round <= _retryDelays.length; round++) {
      if (round > 0) await Future.delayed(_retryDelays[round - 1]);
      for (final name in _availableModels()) {
        final model = _ai.generativeModel(model: name, generationConfig: config);
        final started = DateTime.now();
        try {
          final response = await model.generateContent(prompt).timeout(timeout);
          final secs = DateTime.now().difference(started).inMilliseconds / 1000;
          debugPrint('Gemini cevap verdi: $name (tur ${round + 1}, ${secs.toStringAsFixed(1)} sn)');
          _cooldownUntil.remove(name);
          return (response.text ?? '').trim();
        } catch (e) {
          if (!_isTemporary(e)) rethrow;
          debugPrint('Gemini geçici hata ($name, tur ${round + 1}): $e');
          lastError = e;
          _cooldownUntil[name] =
              DateTime.now().add(e is QuotaExceeded ? _quotaCooldown : _busyCooldown);
        }
      }
    }
    throw lastError!;
  }

  static const noSpeech = '[KONUŞMA YOK]';

  /// Ses dosyasını Türkçe metne çevirir. Duraksamalar ("ııı", "eee") da yazılır,
  /// çünkü dolgu analizi için bunlara ihtiyacımız var.
  Future<String> transcribe(Uint8List audio, {String mimeType = 'audio/mp4'}) async {
    const prompt = '''
Bu ses kaydı Türkçe bir sunum provasıdır. Konuşmayı kelimesi kelimesine yazıya dök.
Kurallar:
- Hiçbir kelimeyi düzeltme, atlama veya ekleme yapma. Dil bilgisi hatalarını olduğu gibi bırak.
- "ııı", "eee", "ımm", "hmm" gibi duraksama seslerini duyduğun yerde aynen yaz (örn. "ııı").
- "şey", "yani", "işte", "hani" gibi kelimeleri mutlaka yaz.
- Uygun yerlere nokta ve virgül koy, paragraf yapma.
- Konuşmacı etiketi, zaman damgası veya açıklama ekleme. Sadece metni döndür.
- Kayıtta anlaşılır konuşma yoksa sadece $noSpeech yaz.
''';
    // Kayıt 32 kbps (saniyede ~4 KB). Uzun kayıtlarda cevap da uzun süreceği için
    // bekleme sınırı kaydın uzunluğuna göre artar: 40 sn + her dakika için 6 sn.
    final audioSec = audio.length ~/ 4000;
    return _generate(
      [Content.multi([TextPart(prompt), InlineDataPart(mimeType, audio)])],
      _transcribeConfig,
      timeout: Duration(seconds: 40 + audioSec ~/ 10),
    );
  }

  /// Metin ve ölçümlere göre koç geri bildirimi üretir.
  Future<AiFeedback> coach({
    required String transcript,
    required SpeechMetrics metrics,
    required Duration duration,
    int? targetSec,
  }) async {
    final fillers = metrics.fillerCounts.isEmpty
        ? 'yok'
        : metrics.fillerCounts.entries.map((e) => '"${e.key}": ${e.value}').join(', ');
    final target = targetSec == null
        ? 'belirlenmedi'
        : '$targetSec saniye (gerçekleşen ${duration.inSeconds} saniye)';

    final prompt = '''
Sen Türkçe sunum becerileri konusunda deneyimli, samimi ama dürüst bir koçsun.
Bir üniversite öğrencisinin sunum provasını değerlendireceksin. Öğrenciye "sen" diye hitap et.

Ölçümler (bunlar kod ile hesaplandı, doğru kabul et):
- Süre: ${duration.inSeconds} saniye
- Hedef süre: $target
- Kelime sayısı: ${metrics.wordCount}
- Konuşma hızı: ${metrics.wpm.round()} kelime/dakika (Türkçe sunum için rahat aralık ${AnalysisService.idealMinWpm}-${AnalysisService.idealMaxWpm})
- Dolgu kelimeleri: $fillers (toplam ${metrics.fillerTotal})

Konuşma metni:
"""
$transcript
"""

Puanlama: içeriğin anlaşılırlığı ve düzeni %40, akıcılık ve dolgu kelimeleri %30,
konuşma hızı %15, süreye uyum %15. Çok kısa veya içeriksiz provalara düşük puan ver.
"strengths" için 2-3 somut güçlü yön, "improvements" için tam 3 tane uygulanabilir öneri yaz.
Önerilerde mümkünse metinden kısa örnek ver. Her madde en fazla 2 cümle olsun.
''';
    final text = await _generate(
      [Content.text(prompt)],
      _coachConfig,
      timeout: const Duration(seconds: 40),
    );
    final json = jsonDecode(text.isEmpty ? '{}' : text) as Map<String, dynamic>;
    return AiFeedback.fromMap(json);
  }

  /// Hata mesajını kullanıcıya anlaşılır hale getirir.
  static String errorMessage(Object e) {
    if (e is QuotaExceeded) {
      return 'Yapay zekanın ücretsiz kullanım sınırı doldu. Biraz sonra tekrar dene.';
    }
    if (e is TimeoutException) {
      return 'Yapay zeka zamanında cevap vermedi. İnternetini kontrol edip tekrar dene.';
    }
    if (_isTemporary(e)) {
      return 'Yapay zeka servisi şu an çok yoğun. Birkaç saniye sonra tekrar dene.';
    }
    if (e is ServerException) {
      return 'Yapay zeka servisine ulaşılamadı: ${e.message}';
    }
    if (e is FirebaseAIException) return 'Yapay zeka hatası: ${e.message}';
    if (e is FormatException) return 'Yapay zeka cevabı okunamadı, tekrar dene.';
    return 'Analiz sırasında bir hata oluştu: $e';
  }
}
