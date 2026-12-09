import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';

/// İlerleme grafikleri (6. aşamada fl_chart ile doldurulacak).
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistik')),
      body: const EmptyState(
        icon: Icons.insights,
        title: 'Grafikler için veri yok',
        message: 'Birkaç prova yaptıktan sonra gelişimini burada göreceksin.',
      ),
    );
  }
}
