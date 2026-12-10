import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../models/rehearsal.dart';
import '../../services/firestore_service.dart';
import '../../utils/format.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/score_ring.dart';

/// Geçmiş provalar. Firestore'u canlı dinler: yeni prova kaydedilince
/// liste kendiliğinden güncellenir.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geçmiş')),
      body: StreamBuilder<List<Rehearsal>>(
        stream: FirestoreService.instance.watchRehearsals(),
        builder: (context, snap) {
          if (snap.hasError) {
            return EmptyState(
              icon: Icons.cloud_off,
              title: 'Provalar yüklenemedi',
              message: '${snap.error}',
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.history,
              title: 'Henüz prova yok',
              message: 'İlk provanı yaptığında sonuçların burada listelenecek.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _RehearsalTile(rehearsal: list[i]),
          );
        },
      ),
    );
  }
}

class _RehearsalTile extends StatelessWidget {
  final Rehearsal rehearsal;
  const _RehearsalTile({required this.rehearsal});

  @override
  Widget build(BuildContext context) {
    final r = rehearsal;
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: ScoreRing(score: r.feedback.score, size: 48),
        title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${formatDate(r.createdAt)} · ${formatDuration(Duration(seconds: r.durationSec))}\n'
          '${r.wpm.round()} kel/dk · ${r.fillerTotal} dolgu',
          style: theme.textTheme.bodySmall,
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(context, AppRoutes.detail, arguments: r),
      ),
    );
  }
}
