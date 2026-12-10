import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../models/feedback.dart';
import '../../models/recording.dart';
import '../../models/rehearsal.dart';
import '../../services/analysis_service.dart';
import '../../services/firestore_service.dart';
import '../../services/gemini_service.dart';
import '../../services/rehearsal_repository.dart';

/// Kayıttan sonra açılır. Sırasıyla: yazıya dökme -> yerel hesaplar ->
/// yapay zeka geri bildirimi -> Firestore'a kayıt. Bitince sonuç ekranına geçer.
class AnalyzeScreen extends StatefulWidget {
  final Recording recording;
  const AnalyzeScreen({super.key, required this.recording});

  @override
  State<AnalyzeScreen> createState() => _AnalyzeScreenState();
}

class _AnalyzeScreenState extends State<AnalyzeScreen> {
  static const _steps = [
    'Konuşman yazıya dökülüyor',
    'Dolgu kelimeleri ve hız hesaplanıyor',
    'Yapay zeka geri bildirimi hazırlanıyor',
    'Sonuç kaydediliyor',
  ];

  int _step = 0;
  String? _error;

  // Tamamlanan adımların sonuçları saklanır; "Tekrar dene" denince
  // biten adımlar (özellikle Gemini çağrıları) baştan yapılmaz.
  String? _transcript;
  SpeechMetrics? _metrics;
  AiFeedback? _feedback;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() => _error = null);
    try {
      final rec = widget.recording;

      // 1) Yazıya dökme
      if (_transcript == null) {
        setState(() => _step = 0);
        final bytes = await File(rec.path).readAsBytes();
        final text = await GeminiService.instance.transcribe(bytes);
        if (text.isEmpty || text.contains(GeminiService.noSpeech)) {
          throw const _NoSpeech();
        }
        _transcript = text;
      }
      final transcript = _transcript!;

      // 2) Dolgu kelimesi ve hız (kendi kodumuz)
      if (_metrics == null) {
        setState(() => _step = 1);
        final custom = await FirestoreService.instance.getCustomFillers();
        _metrics = AnalysisService.analyze(
          transcript: transcript,
          duration: rec.duration,
          customFillers: custom,
        );
      }
      final metrics = _metrics!;

      // 3) Gemini geri bildirimi
      if (_feedback == null) {
        setState(() => _step = 2);
        _feedback = await GeminiService.instance.coach(
          transcript: transcript,
          metrics: metrics,
          duration: rec.duration,
          targetSec: rec.settings.targetSeconds,
        );
      }
      final feedback = _feedback!;

      // 4) Kayıt
      setState(() => _step = 3);
      final saved = await RehearsalRepository.instance.save(Rehearsal(
        title: rec.settings.title,
        createdAt: DateTime.now(),
        durationSec: rec.duration.inSeconds,
        targetSec: rec.settings.targetSeconds,
        transcript: transcript,
        wordCount: metrics.wordCount,
        wpm: metrics.wpm,
        fillerCounts: metrics.fillerCounts,
        feedback: feedback,
      ));

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.result, arguments: saved);
    } on _NoSpeech {
      setState(() => _error = 'Kayıtta anlaşılır bir konuşma bulunamadı. '
          'Mikrofona daha yakın ve sesli konuşarak tekrar dene.');
    } catch (e) {
      debugPrint('Analiz hatası: $e');
      setState(() => _error = GeminiService.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      // Analiz sürerken geri tuşu kapalı, hata olursa açılır.
      canPop: _error != null,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Analiz'),
          automaticallyImplyLeading: _error != null,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Icon(
                _error == null ? Icons.auto_awesome : Icons.error_outline,
                size: 64,
                color: _error == null ? theme.colorScheme.primary : theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                _error == null ? 'Provan inceleniyor' : 'Analiz tamamlanamadı',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 32),
              for (var i = 0; i < _steps.length; i++) _StepRow(
                text: _steps[i],
                state: _error != null && i == _step
                    ? _StepState.failed
                    : i < _step
                        ? _StepState.done
                        : i == _step
                            ? _StepState.running
                            : _StepState.waiting,
              ),
              if (_error != null) ...[
                const SizedBox(height: 24),
                Text(_error!, textAlign: TextAlign.center),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _run,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tekrar dene'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Vazgeç'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NoSpeech implements Exception {
  const _NoSpeech();
}

enum _StepState { waiting, running, done, failed }

class _StepRow extends StatelessWidget {
  final String text;
  final _StepState state;
  const _StepRow({required this.text, required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final Widget leading = switch (state) {
      _StepState.running =>
        const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
      _StepState.done => Icon(Icons.check_circle, color: scheme.primary),
      _StepState.failed => Icon(Icons.cancel, color: scheme.error),
      _StepState.waiting => Icon(Icons.radio_button_unchecked, color: scheme.outlineVariant),
    };
    return ListTile(
      leading: leading,
      title: Text(
        text,
        style: TextStyle(
          color: state == _StepState.waiting ? scheme.outline : null,
          fontWeight: state == _StepState.running ? FontWeight.w600 : null,
        ),
      ),
    );
  }
}
