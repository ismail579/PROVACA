import 'package:flutter_test/flutter_test.dart';
import 'package:provaca/services/analysis_service.dart';
import 'package:provaca/utils/turkish_text.dart';

void main() {
  test('Türkçe küçük harf: I -> ı, İ -> i', () {
    expect(trLower('IŞIK İSTANBUL'), 'ışık istanbul');
  });

  test('Varsayılan dolgu kelimeleri ve duraksamalar sayılır', () {
    final m = AnalysisService.analyze(
      transcript: 'Merhaba, ııı bugün şey anlatacağım. Yani, işte bu proje eee hani çok önemli. Yani.',
      duration: const Duration(seconds: 30),
    );
    expect(m.fillerCounts['yani'], 2);
    expect(m.fillerCounts['şey'], 1);
    expect(m.fillerCounts['işte'], 1);
    expect(m.fillerCounts['hani'], 1);
    expect(m.fillerCounts[AnalysisService.hesitationKey], 2); // ııı + eee
    expect(m.fillerTotal, 7);
  });

  test('Duraksamalar kelime sayısına ve hıza katılmaz', () {
    final m = AnalysisService.analyze(
      transcript: 'bir iki ııı üç dört eee beş altı',
      duration: const Duration(minutes: 1),
    );
    expect(m.wordCount, 6);
    expect(m.wpm, 6);
  });

  test('Kullanıcının çok kelimeli dolgu ifadesi bulunur', () {
    final m = AnalysisService.analyze(
      transcript: 'Bu konuyu bir şekilde anlattım, bir şekilde bitti.',
      duration: const Duration(seconds: 20),
      customFillers: ['Bir şekilde'],
    );
    expect(m.fillerCounts['bir şekilde'], 2);
  });

  test('Renklendirme metni bozmaz', () {
    const text = 'Yani, bu   ııı güzel.';
    final m = AnalysisService.analyze(transcript: text, duration: const Duration(seconds: 5));
    expect(m.segments.map((s) => s.text).join(), text);
    expect(m.segments.where((s) => s.isFiller).map((s) => s.text), ['Yani,', 'ııı']);
  });

  test('"e" ve "a" gibi tek harfler dolgu sayılmaz', () {
    expect(AnalysisService.isHesitation('e'), isFalse);
    expect(AnalysisService.isHesitation('eee'), isTrue);
    expect(AnalysisService.isHesitation('ıı'), isTrue);
    expect(AnalysisService.isHesitation('hmm'), isTrue);
    expect(AnalysisService.isHesitation('ama'), isFalse);
  });
}
