import 'package:flutter/material.dart';

import '../../models/rehearsal_settings.dart';

/// Ses kayıt ekranı (3. aşamada mikrofon ve sayaç eklenecek).
class RecordScreen extends StatelessWidget {
  final RehearsalSettings settings;
  const RecordScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(settings.title)),
      body: const Center(child: Text('Kayıt ekranı hazırlanıyor')),
    );
  }
}
