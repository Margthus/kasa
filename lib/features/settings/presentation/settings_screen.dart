import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/kasa_theme.dart';
import '../../../core/theme/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(kasaThemeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Görünüm ve Pil Profili',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: RadioGroup<KasaThemeMode>(
              groupValue: currentMode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(kasaThemeModeProvider.notifier).setMode(value);
                }
              },
              child: Column(
                children: KasaThemeMode.values.map((mode) {
                  return RadioListTile<KasaThemeMode>(
                    title: Text(mode.label),
                    value: mode,
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Sistem Bilgisi',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.verified_user_outlined),
                  title: Text('Veritabanı Şifreleme'),
                  subtitle: Text('Drift + SQLCipher + Android Keystore'),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.search_rounded),
                  title: Text('Arama Motoru'),
                  subtitle: Text('SQLite FTS5 (unicode61)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
