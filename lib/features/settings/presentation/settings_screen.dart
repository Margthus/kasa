import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/kasa_theme.dart';
import '../../../core/theme/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  String _themeLabel(KasaThemeMode mode, AppStrings s) {
    return switch (mode) {
      KasaThemeMode.dark => s.themeDarkLabel,
      KasaThemeMode.emergencyOled => s.themeOledLabel,
      KasaThemeMode.light => s.themeLightLabel,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(kasaThemeModeProvider);
    final currentLang = ref.watch(kasaLanguageProvider);
    final s = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            s.languageSection,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: RadioGroup<KasaLanguage>(
              groupValue: currentLang,
              onChanged: (value) {
                if (value != null) {
                  ref.read(kasaLanguageProvider.notifier).setLanguage(value);
                }
              },
              child: Column(
                children: KasaLanguage.values.map((lang) {
                  return RadioListTile<KasaLanguage>(
                    title: Text(lang.nativeName),
                    secondary: Text(
                      lang.shortCode,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    value: lang,
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s.appearanceSection,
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
                    title: Text(_themeLabel(mode, s)),
                    value: mode,
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s.systemInfoSection,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(s.dbEncryptionTitle),
                  subtitle: const Text('Drift + SQLCipher + Android Keystore'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.search_rounded),
                  title: Text(s.searchEngineTitle),
                  subtitle: const Text('SQLite FTS5 (unicode61)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
