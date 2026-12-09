import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/recording.dart';
import '../../utils/format.dart';

/// Analiz ekranı (4. aşamada Gemini bağlanacak). Şimdilik kaydın alındığını gösterir.
class AnalyzeScreen extends StatelessWidget {
  final Recording recording;
  const AnalyzeScreen({super.key, required this.recording});

  @override
  Widget build(BuildContext context) {
    final size = File(recording.path).lengthSync();
    return Scaffold(
      appBar: AppBar(title: const Text('Analiz')),
      body: Center(
        child: Text(
          'Kayıt alındı\n'
          'Süre: ${formatDuration(recording.duration)}\n'
          'Boyut: ${(size / 1024).toStringAsFixed(0)} KB',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
