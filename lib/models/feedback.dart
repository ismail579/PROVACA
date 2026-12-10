/// Gemini'nin JSON olarak döndürdüğü geri bildirim.
class AiFeedback {
  final int score;
  final String summary;
  final List<String> strengths;
  final List<String> improvements;
  final String fluency;

  const AiFeedback({
    required this.score,
    required this.summary,
    required this.strengths,
    required this.improvements,
    required this.fluency,
  });

  factory AiFeedback.fromMap(Map<String, dynamic> m) => AiFeedback(
        score: ((m['score'] as num?)?.toInt() ?? 0).clamp(0, 100),
        summary: m['summary'] as String? ?? '',
        strengths: List<String>.from(m['strengths'] as List? ?? const []),
        improvements: List<String>.from(m['improvements'] as List? ?? const []),
        fluency: m['fluency'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'score': score,
        'summary': summary,
        'strengths': strengths,
        'improvements': improvements,
        'fluency': fluency,
      };
}
