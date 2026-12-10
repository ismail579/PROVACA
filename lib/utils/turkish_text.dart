/// Türkçe küçük harfe çevirme. Dart'ın toLowerCase() fonksiyonu
/// "I" harfini "i" yapar; Türkçede doğrusu "ı"dır. "İ" de "i" olmalıdır.
String trLower(String s) =>
    s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

/// Kelimenin başındaki ve sonundaki noktalama işaretlerini atar.
/// "yani," -> "yani", "(şey)" -> "şey"
String stripPunctuation(String word) =>
    word.replaceAll(RegExp(r"^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$", unicode: true), '');

/// Metni kelimelere böler, küçük harfe çevirir ve noktalamayı temizler.
List<String> normalizeWords(String text) => text
    .split(RegExp(r'\s+'))
    .map((w) => stripPunctuation(trLower(w)))
    .where((w) => w.isNotEmpty)
    .toList();
