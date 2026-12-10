import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../models/rehearsal.dart';
import '../../services/rehearsal_repository.dart';
import '../../utils/format.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/score_ring.dart';

/// Geçmiş provalar. Önce telefondaki SQLite kopyası gösterilir, ardından
/// Firestore canlı dinlenir: yeni prova kaydedilince liste kendiliğinden güncellenir.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // Akış bir kez oluşturulur; her çizimde yeniden açılmaz.
  late final Stream<List<Rehearsal>> _stream = RehearsalRepository.instance.watch();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geçmiş')),
      body: StreamBuilder<List<Rehearsal>>(
        stream: _stream,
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
