import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';

/// Geçmiş provalar listesi (5. aşamada Firestore + SQLite ile doldurulacak).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geçmiş')),
      body: const EmptyState(
        icon: Icons.history,
        title: 'Henüz prova yok',
        message: 'İlk provanı yaptığında sonuçların burada listelenecek.',
      ),
    );
  }
}
