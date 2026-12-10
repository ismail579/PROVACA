import 'package:flutter/material.dart';

import '../../services/analysis_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/turkish_text.dart';

/// Kullanıcının kendine özgü dolgu kelimelerini yönettiği ekran
/// ("aslında", "bir şekilde", "falan" gibi). Liste Firestore'da saklanır.
class FillersScreen extends StatefulWidget {
  const FillersScreen({super.key});

  @override
  State<FillersScreen> createState() => _FillersScreenState();
}

class _FillersScreenState extends State<FillersScreen> {
  final _input = TextEditingController();
  List<String>? _fillers;
  bool _saving = false;

  static const _suggestions = ['aslında', 'falan', 'bir şekilde', 'açıkçası', 'tamam', 'mesela'];

  @override
  void initState() {
    super.initState();
    FirestoreService.instance.getCustomFillers().then((list) {
      if (mounted) setState(() => _fillers = list);
    }).catchError((Object e) {
      if (mounted) setState(() => _fillers = []);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _save(List<String> list) async {
    setState(() {
      _fillers = list;
      _saving = true;
    });
    try {
      await FirestoreService.instance.setCustomFillers(list);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Kaydedilemedi, internet bağlantını kontrol et.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _add(String raw) {
    final word = trLower(raw.trim()).replaceAll(RegExp(r'\s+'), ' ');
    if (word.isEmpty) return;
    final list = _fillers ?? [];
    if (list.contains(word) || AnalysisService.defaultFillers.contains(word)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('"$word" zaten listede.')));
      return;
    }
    _input.clear();
    _save([...list, word]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = _fillers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dolgu kelimelerim'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        ],
      ),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Konuşurken farkında olmadan tekrarladığın kelimeleri ekle. '
                  'Sonraki provalarda bunlar da sayılır ve metinde işaretlenir.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _input,
                  textInputAction: TextInputAction.done,
                  onSubmitted: _add,
                  decoration: InputDecoration(
                    labelText: 'Kelime veya ifade ekle',
                    hintText: 'Örn. aslında',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () => _add(_input.text),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Her zaman sayılanlar', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in [...AnalysisService.defaultFillers, 'ııı / eee'])
                      Chip(
                        label: Text(f),
                        side: BorderSide.none,
                        backgroundColor: theme.colorScheme.secondaryContainer,
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Senin eklediklerin', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                if (list.isEmpty)
                  Text('Henüz kelime eklemedin.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in list)
                        InputChip(
                          label: Text(f),
                          onDeleted: () => _save(list.where((x) => x != f).toList()),
                        ),
                    ],
                  ),
                const SizedBox(height: 24),
                Text('Öneriler', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in _suggestions.where((s) => !list.contains(s)))
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(s),
                        onPressed: () => _add(s),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
