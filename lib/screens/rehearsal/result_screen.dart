import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../models/rehearsal.dart';
import '../../services/analysis_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/format.dart';
import '../../widgets/score_ring.dart';

/// Prova sonucu. Analizden hemen sonra da, geçmişten bir prova açıldığında da
/// bu ekran kullanılır ([fromHistory] ile ayrılır).
class ResultScreen extends StatelessWidget {
  final Rehearsal rehearsal;
  final bool fromHistory;
  const ResultScreen({super.key, required this.rehearsal, this.fromHistory = false});

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Prova silinsin mi?'),
        content: const Text('Bu işlem geri alınamaz.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok != true || rehearsal.id == null) return;
    await FirestoreService.instance.deleteRehearsal(rehearsal.id!);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = rehearsal;
    final fb = r.feedback;

    // Metni renklendirmek için yerel analiz tekrar çalıştırılır. Kayıtlı dolgu
    // kelimeleri de verilir ki kişisel kelimeler de işaretlensin.
    final metrics = AnalysisService.analyze(
      transcript: r.transcript,
      duration: Duration(seconds: r.durationSec),
      customFillers: r.fillerCounts.keys.toList(),
    );

    final overTarget = r.targetSec != null && r.durationSec > r.targetSec!;

    return Scaffold(
      appBar: AppBar(
        title: Text(r.title),
        actions: [
          if (fromHistory)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Sil',
              onPressed: () => _delete(context),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(child: ScoreRing(score: fb.score, size: 140)),
          const SizedBox(height: 16),
          if (fb.summary.isNotEmpty)
            Text(fb.summary, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.timer_outlined,
                  label: 'Süre',
                  value: formatDuration(Duration(seconds: r.durationSec)),
                  note: r.targetSec == null
                      ? 'Hedef yok'
                      : overTarget
                          ? 'Hedefi aştın'
                          : 'Hedef ${formatDuration(Duration(seconds: r.targetSec!))}',
                  warn: overTarget,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricCard(
                  icon: Icons.speed,
                  label: 'Hız',
                  value: '${r.wpm.round()}',
                  note: 'kel/dk · ${AnalysisService.speedLabel(r.wpm)}',
                  warn: AnalysisService.speedLabel(r.wpm) != 'İdeal',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricCard(
                  icon: Icons.record_voice_over_outlined,
                  label: 'Dolgu',
                  value: '${r.fillerTotal}',
                  note: '${r.fillersPerMinute.toStringAsFixed(1)} / dk',
                  warn: r.fillersPerMinute > 4,
                ),
              ),
            ],
          ),
          if (r.fillerCounts.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Dolgu kelimeleri', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in r.fillerCounts.entries)
                  Chip(
                    label: Text('${e.key}  ×${e.value}'),
                    backgroundColor: theme.colorScheme.errorContainer,
                    side: BorderSide.none,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          _Section(
            title: 'Güçlü yönlerin',
            icon: Icons.thumb_up_alt_outlined,
            items: fb.strengths,
            color: Colors.green,
          ),
          _Section(
            title: 'Geliştirebileceklerin',
            icon: Icons.trending_up,
            items: fb.improvements,
            color: theme.colorScheme.tertiary,
            numbered: true,
          ),
          if (fb.fluency.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.waves),
                title: const Text('Akıcılık'),
                subtitle: Text(fb.fluency),
              ),
            ),
          const SizedBox(height: 20),
          Text('Konuşma metni', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Dolgu kelimeleri renkli gösterilir.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
                  children: [
                    for (final s in metrics.segments)
                      TextSpan(
                        text: s.text,
                        style: s.isFiller
                            ? TextStyle(
                                color: theme.colorScheme.onErrorContainer,
                                backgroundColor: theme.colorScheme.errorContainer,
                                fontWeight: FontWeight.w600,
                              )
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: fromHistory
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Ana sayfa'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.setup),
                        icon: const Icon(Icons.replay),
                        label: const Text('Tekrar prova'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String note;
  final bool warn;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.note,
    this.warn = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Icon(icon, color: warn ? theme.colorScheme.error : theme.colorScheme.primary),
            const SizedBox(height: 6),
            Text(value,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            Text(label, style: theme.textTheme.labelMedium),
            const SizedBox(height: 2),
            Text(
              note,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: warn ? theme.colorScheme.error : theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;
  final Color color;
  final bool numbered;

  const _Section({
    required this.title,
    required this.icon,
    required this.items,
    required this.color,
    this.numbered = false,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(title, style: theme.textTheme.titleMedium),
            ]),
            const SizedBox(height: 8),
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(numbered ? '${i + 1}.' : '•',
                          style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                    ),
                    Expanded(child: Text(items[i])),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
