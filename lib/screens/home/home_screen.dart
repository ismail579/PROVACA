import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../services/auth_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = AuthService.instance.currentUser?.displayName ?? '';
    final firstName = name.split(' ').first;

    return Scaffold(
      appBar: AppBar(title: const Text('Provaca')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            firstName.isEmpty ? 'Merhaba!' : 'Merhaba $firstName!',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Bugün hangi sunuma çalışıyoruz?',
            style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 24),
          Card(
            color: theme.colorScheme.primaryContainer,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.pushNamed(context, AppRoutes.setup),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: theme.colorScheme.primary,
                      child: Icon(Icons.mic, color: theme.colorScheme.onPrimary, size: 30),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Yeni prova başlat',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          const Text('Konuş, kaydet; dolgu kelimelerini ve hızını görelim.'),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Nasıl çalışır?', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const _Step(icon: Icons.mic_none, text: 'Sunumunu sesli olarak prova et.'),
          const _Step(icon: Icons.auto_awesome, text: 'Yapay zeka konuşmanı yazıya döker.'),
          const _Step(icon: Icons.speed, text: 'Dolgu kelimelerin ve konuşma hızın hesaplanır.'),
          const _Step(icon: Icons.tips_and_updates_outlined, text: 'Puan ve geliştirme önerileri alırsın.'),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Step({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(text),
    );
  }
}
