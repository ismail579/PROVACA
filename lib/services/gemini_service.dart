import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/feedback.dart';
import 'analysis_service.dart';

/// Gemini ile iki iş yapılır:
///  1) Ses kaydını kelimesi kelimesine yazıya dökmek.
///  2) Metin ve bizim hesapladığımız ölçümlere bakıp puan ve öneri üretmek.
/// Gemini'ye Firebase AI Logic üzerinden erişilir; API anahtarı uygulamada tutulmaz.
class GeminiService {
  GeminiService._();
  static final GeminiService instance = GeminiService._();

  static const _modelName = 'gemini-3.8-flash';

  final _ai = FirebaseAI.googleAI();

  late final GenerativeModel _transcriber = _ai.generativeModel(
    model: _modelName,
    generationConfig: GenerationConfig(temperature: 0),
  );

  late final GenerativeModel _coach = _ai.generativeModel(
    model: _modelName,
    generationConfig: GenerationConfig(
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
    ),
  );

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
    final response = await _transcriber.generateContent([
      Content.multi([TextPart(prompt), InlineDataPart(mimeType, audio)]),
    ]);
    return (response.text ?? '').trim();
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
    final response = await _coach.generateContent([Content.text(prompt)]);
    final json = jsonDecode(response.text ?? '{}') as Map<String, dynamic>;
    return AiFeedback.fromMap(json);
  }

  /// Hata mesajını kullanıcıya anlaşılır hale getirir.
  static String errorMessage(Object e) {
    if (e is QuotaExceeded) {
      return 'Yapay zeka kullanım sınırı doldu. Bir dakika sonra tekrar dene.';
    }
    if (e is ServerException) {
      return 'Yapay zeka servisine ulaşılamadı: ${e.message}';
    }
    if (e is FirebaseAIException) return 'Yapay zeka hatası: ${e.message}';
    if (e is FormatException) return 'Yapay zeka cevabı okunamadı, tekrar dene.';
    return 'Analiz sırasında bir hata oluştu: $e';
  }
}
