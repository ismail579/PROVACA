import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../models/rehearsal_settings.dart';

/// Prova öncesi ayarlar: sunum adı ve isteğe bağlı hedef süre.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _title = TextEditingController();
  bool _useTarget = false;
  double _targetMinutes = 5;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _start() {
    final title = _title.text.trim().isEmpty ? 'Adsız prova' : _title.text.trim();
    final settings = RehearsalSettings(
      title: title,
      targetSeconds: _useTarget ? (_targetMinutes * 60).round() : null,
    );
    // Ayarlar kayıt ekranına arguments ile gönderilir. pushReplacementNamed
    // kullanıldığı için kayıttan geri dönülünce ayar ekranı yerine ana sayfa açılır.
    Navigator.pushReplacementNamed(context, AppRoutes.record, arguments: settings);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Prova ayarları')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Sunumun adı',
              hintText: 'Örn. Bitirme projesi sunumu',
              prefixIcon: Icon(Icons.title),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Hedef süre belirle'),
                  subtitle: const Text('Süreyi aşarsan sonuçta uyarı görürsün'),
                  value: _useTarget,
                  onChanged: (v) => setState(() => _useTarget = v),
                ),
                if (_useTarget)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Slider(
                            value: _targetMinutes,
                            min: 1,
                            max: 20,
                            divisions: 19,
                            label: '${_targetMinutes.round()} dk',
                            onChanged: (v) => setState(() => _targetMinutes = v),
                          ),
                        ),
                        Text('${_targetMinutes.round()} dk', style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.lightbulb_outline),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Sessiz bir ortamda, telefonu ağzından 20-30 cm uzakta tut.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: FilledButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.mic),
            label: const Text('Kayda başla'),
          ),
        ),
      ),
    );
  }
}
