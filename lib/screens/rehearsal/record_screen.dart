import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../models/recording.dart';
import '../../models/rehearsal_settings.dart';
import '../../services/recorder_service.dart';
import '../../utils/format.dart';

enum _RecState { idle, recording, paused }

/// Prova kaydı: başlat / duraklat / bitir, süre sayacı ve ses seviyesi.
class RecordScreen extends StatefulWidget {
  final RehearsalSettings settings;
  const RecordScreen({super.key, required this.settings});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final _recorder = RecorderService();
  final _stopwatch = Stopwatch();
  Timer? _ticker;
  StreamSubscription<double>? _levelSub;
  _RecState _state = _RecState.idle;

  /// Son ~40 ses seviyesi, dalga çubukları için (0..1 arası).
  final Queue<double> _levels = Queue.of(List.filled(40, 0.0));

  Duration get _elapsed => _stopwatch.elapsed;

  @override
  void dispose() {
    _ticker?.cancel();
    _levelSub?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final ok = await _recorder.ensurePermission();
    if (!ok) {
      _snack('Prova kaydı için mikrofon izni gerekiyor.');
      return;
    }
    await _recorder.start();
    _stopwatch
      ..reset()
      ..start();
    // Ekrandaki süreyi her 200 ms'de bir yeniler.
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => setState(() {}));
    _levelSub = _recorder.levels().listen((db) {
      // dBFS'i 0..1 aralığına çevir: -50 dB ve altı sessiz kabul edilir.
      final v = ((db + 50) / 50).clamp(0.0, 1.0);
      setState(() {
        _levels.removeFirst();
        _levels.addLast(v);
      });
    });
    setState(() => _state = _RecState.recording);
  }

  Future<void> _togglePause() async {
    if (_state == _RecState.recording) {
      await _recorder.pause();
      _stopwatch.stop();
      setState(() => _state = _RecState.paused);
    } else {
      await _recorder.resume();
      _stopwatch.start();
      setState(() => _state = _RecState.recording);
    }
  }

  Future<void> _finish() async {
    if (_elapsed < const Duration(seconds: 5)) {
      _snack('Analiz için en az 5 saniye konuşmalısın.');
      return;
    }
    _ticker?.cancel();
    await _levelSub?.cancel();
    _stopwatch.stop();
    final path = await _recorder.stop();
    if (!mounted || path == null) return;
    final recording = Recording(path: path, duration: _elapsed, settings: widget.settings);
    Navigator.pushReplacementNamed(context, AppRoutes.analyze, arguments: recording);
  }

  /// Kayıt sürerken geri tuşuna basılırsa onay istenir.
  Future<bool> _confirmExit() async {
    if (_state == _RecState.idle) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Prova iptal edilsin mi?'),
        content: const Text('Kayıt silinecek ve analiz yapılmayacak.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Devam et')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('İptal et')),
        ],
      ),
    );
    if (ok == true) {
      _ticker?.cancel();
      await _levelSub?.cancel();
      await _recorder.cancel();
      return true;
    }
    return false;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = widget.settings.targetSeconds;
    final overTarget = target != null && _elapsed.inSeconds > target;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmExit()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.settings.title)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Text(
                  formatDuration(_elapsed),
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w300,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: overTarget ? theme.colorScheme.error : null,
                  ),
                ),
                if (target != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    overTarget
                        ? 'Hedef süreyi aştın (${formatDuration(Duration(seconds: target))})'
                        : 'Hedef: ${formatDuration(Duration(seconds: target))}',
                    style: TextStyle(color: overTarget ? theme.colorScheme.error : theme.colorScheme.outline),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: (_elapsed.inSeconds / target).clamp(0.0, 1.0),
                    color: overTarget ? theme.colorScheme.error : null,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
                const SizedBox(height: 40),
                _LevelBars(levels: _levels.toList(), active: _state == _RecState.recording),
                const SizedBox(height: 16),
                Text(
                  switch (_state) {
                    _RecState.idle => 'Hazır olduğunda kayda başla',
                    _RecState.recording => 'Dinliyorum...',
                    _RecState.paused => 'Duraklatıldı',
                  },
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                _Controls(
                  state: _state,
                  onStart: _start,
                  onTogglePause: _togglePause,
                  onFinish: _finish,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelBars extends StatelessWidget {
  final List<double> levels;
  final bool active;
  const _LevelBars({required this.levels, required this.active});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 80,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final l in levels)
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 4,
              height: 6 + (active ? l : 0) * 74,
              decoration: BoxDecoration(
                color: color.withValues(alpha: active ? 0.9 : 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  final _RecState state;
  final VoidCallback onStart;
  final VoidCallback onTogglePause;
  final VoidCallback onFinish;

  const _Controls({
    required this.state,
    required this.onStart,
    required this.onTogglePause,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (state == _RecState.idle) {
      return SizedBox(
        width: 88,
        height: 88,
        child: FloatingActionButton.large(
          heroTag: 'rec',
          onPressed: onStart,
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
          child: const Icon(Icons.mic, size: 40),
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton.filledTonal(
          iconSize: 32,
          padding: const EdgeInsets.all(16),
          onPressed: onTogglePause,
          icon: Icon(state == _RecState.recording ? Icons.pause : Icons.play_arrow),
          tooltip: state == _RecState.recording ? 'Duraklat' : 'Devam et',
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(160, 56)),
          onPressed: onFinish,
          icon: const Icon(Icons.stop),
          label: const Text('Bitir ve analiz et'),
        ),
      ],
    );
  }
}
