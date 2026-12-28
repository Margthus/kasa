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

  Future<void> _openLanguagePicker(
    BuildContext context,
    WidgetRef ref,
    KasaLanguage currentLang,
    AppStrings s,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _LanguagePickerSheet(
        currentLang: currentLang,
        title: s.languageSection,
        searchHint: s.searchLanguageHint,
        onSelected: (lang) {
          ref.read(kasaLanguageProvider.notifier).setLanguage(lang);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(kasaThemeModeProvider);
    final currentLang = ref.watch(kasaLanguageProvider);
    final s = ref.watch(appStringsProvider);
    final colorScheme = Theme.of(context).colorScheme;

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
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(
                Icons.language_rounded,
                color: colorScheme.primary,
              ),
              title: Text(
                currentLang.nativeName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${currentLang.englishName} • ${KasaLanguage.values.length}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      currentLang.shortCode,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              onTap: () => _openLanguagePicker(context, ref, currentLang, s),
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

class _LanguagePickerSheet extends StatefulWidget {
  const _LanguagePickerSheet({
    required this.currentLang,
    required this.title,
    required this.searchHint,
    required this.onSelected,
  });

  final KasaLanguage currentLang;
  final String title;
  final String searchHint;
  final ValueChanged<KasaLanguage> onSelected;

  @override
  State<_LanguagePickerSheet> createState() => _LanguagePickerSheetState();
}

class _LanguagePickerSheetState extends State<_LanguagePickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();
    final filtered = KasaLanguage.values.where((lang) {
      if (q.isEmpty) return true;
      return lang.nativeName.toLowerCase().contains(q) ||
          lang.englishName.toLowerCase().contains(q) ||
          lang.code.toLowerCase().contains(q) ||
          lang.iso639_3.toLowerCase().contains(q);
    }).toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.title} (${KasaLanguage.values.length})',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _query = val),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final lang = filtered[index];
                  final selected = lang == widget.currentLang;
                  return ListTile(
                    leading: Container(
                      width: 38,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? colorScheme.primary
                            : colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        lang.shortCode,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? colorScheme.onPrimary
                              : colorScheme.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      lang.nativeName,
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(lang.englishName),
                    trailing: selected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: colorScheme.primary,
                          )
                        : null,
                    onTap: () => widget.onSelected(lang),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
