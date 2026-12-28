import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/emergency_tools_service.dart';
import '../../../core/theme/kasa_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../data/emergency_phrasebook_data.dart';

class PhrasebookScreen extends ConsumerStatefulWidget {
  const PhrasebookScreen({super.key});

  @override
  ConsumerState<PhrasebookScreen> createState() => _PhrasebookScreenState();
}

class _PhrasebookScreenState extends ConsumerState<PhrasebookScreen> {
  PhrasebookLanguage _selectedLang = kPhrasebookLanguages.first; // İngilizce
  PhraseCategory? _selectedCategory;
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _speakingPhraseId;
  Timer? _highlightTimer;
  bool _warnedMissingLang = false;

  @override
  void initState() {
    super.initState();
    // TTS motorunu sayfa açılır açılmaz ısıt ki ilk dokunuşta anında konuşsun.
    Future.microtask(() {
      ref.read(emergencyToolsServiceProvider).warmUpTts();
    });
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _searchCtrl.dispose();
    ref.read(emergencyToolsServiceProvider).stopSpeaking();
    super.dispose();
  }

  Future<void> _speakPhrase(EmergencyPhrase phrase) async {
    final text = phrase.textForTarget(_selectedLang);
    final s = ref.read(appStringsProvider);

    _highlightTimer?.cancel();
    setState(() => _speakingPhraseId = phrase.id);

    final status = await ref.read(emergencyToolsServiceProvider).speak(
      text: text,
      locale: _selectedLang.ttsLocale,
    );

    _highlightTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _speakingPhraseId == phrase.id) {
        setState(() => _speakingPhraseId = null);
      }
    });

    if (!mounted) return;
    if ((status == 'missing_data' || status == 'not_supported') &&
        !_warnedMissingLang) {
      _warnedMissingLang = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.phrasebookTtsMissing),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _stopSpeaking() async {
    _highlightTimer?.cancel();
    await ref.read(emergencyToolsServiceProvider).stopSpeaking();
    if (mounted) {
      setState(() => _speakingPhraseId = null);
    }
  }

  List<EmergencyPhrase> _filteredPhrases(KasaLanguage appLang) {
    final q = _query.trim().toLowerCase();
    return kEmergencyPhrases.where((phrase) {
      if (_selectedCategory != null && phrase.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      final appText = phrase.textForAppLanguage(appLang).toLowerCase();
      final targetText = phrase.textForTarget(_selectedLang).toLowerCase();
      return appText.contains(q) || targetText.contains(q);
    }).toList();
  }

  Color _categoryAccent(PhraseCategory cat, bool isEmergencyTheme, Color primary) {
    if (isEmergencyTheme) return primary;
    return switch (cat) {
      PhraseCategory.emergency => const Color(0xFFE05A5A),
      PhraseCategory.medical => const Color(0xFFE09F3E),
      PhraseCategory.needs => KasaTheme.tacticalTeal,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final appLang = ref.watch(kasaLanguageProvider);
    final themeMode = ref.watch(kasaThemeModeProvider);
    final isEmergency = themeMode == KasaThemeMode.emergencyOled;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final phrases = _filteredPhrases(appLang);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.phrasebookTitle,
              style: const TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              s.phrasebookSubtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          if (_speakingPhraseId != null)
            IconButton(
              tooltip: s.phrasebookStopTooltip,
              onPressed: _stopSpeaking,
              icon: Icon(
                Icons.stop_circle_rounded,
                color: colorScheme.primary,
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // EN ÜSTTE: 16 acil durum dili seçici şeridi (tam istenen sırada)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
            decoration: BoxDecoration(
              color: isEmergency
                  ? Colors.black
                  : (isDark
                        ? const Color(0xFF101217)
                        : colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.35,
                          )),
              border: Border(
                bottom: BorderSide(
                  color: colorScheme.outline.withValues(
                    alpha: isDark ? 0.55 : 0.2,
                  ),
                ),
              ),
            ),
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: kPhrasebookLanguages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final lang = kPhrasebookLanguages[index];
                  final selected = lang.id == _selectedLang.id;
                  final displayName = lang.displayName(appLang);
                  final showNative =
                      lang.nativeName.toLowerCase() != displayName.toLowerCase();

                  return Material(
                    color: selected
                        ? colorScheme.primary
                        : (isEmergency
                              ? Colors.black
                              : (isDark
                                    ? const Color(0xFF1A1E26)
                                    : colorScheme.surface)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                      side: BorderSide(
                        color: selected
                            ? colorScheme.primary
                            : colorScheme.outline.withValues(
                                alpha: isDark ? 0.65 : 0.25,
                              ),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedLang = lang;
                          _warnedMissingLang = false;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              displayName,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: selected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                              ),
                            ),
                            if (showNative) ...[
                              const SizedBox(width: 6),
                              Text(
                                lang.nativeName,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: selected
                                      ? colorScheme.onPrimary.withValues(
                                          alpha: 0.85,
                                        )
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Arama ve kategori filtreleri
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: s.phrasebookSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _CategoryPill(
                        label: s.phraseCatAll,
                        selected: _selectedCategory == null,
                        onTap: () => setState(() => _selectedCategory = null),
                      ),
                      const SizedBox(width: 8),
                      _CategoryPill(
                        label: s.phraseCatEmergency,
                        selected: _selectedCategory == PhraseCategory.emergency,
                        onTap: () => setState(
                          () => _selectedCategory = PhraseCategory.emergency,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _CategoryPill(
                        label: s.phraseCatMedical,
                        selected: _selectedCategory == PhraseCategory.medical,
                        onTap: () => setState(
                          () => _selectedCategory = PhraseCategory.medical,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _CategoryPill(
                        label: s.phraseCatNeeds,
                        selected: _selectedCategory == PhraseCategory.needs,
                        onTap: () => setState(
                          () => _selectedCategory = PhraseCategory.needs,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Acil durum cümle kartları
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
              itemCount: phrases.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final phrase = phrases[index];
                final targetText = phrase.textForTarget(_selectedLang);
                final appText = phrase.textForAppLanguage(appLang);
                final isSpeaking = _speakingPhraseId == phrase.id;
                final accent = _categoryAccent(
                  phrase.category,
                  isEmergency,
                  colorScheme.primary,
                );

                return Material(
                  color: isSpeaking
                      ? accent.withValues(alpha: isDark ? 0.18 : 0.12)
                      : (isEmergency
                            ? Colors.black
                            : (isDark
                                  ? const Color(0xFF14171D)
                                  : colorScheme.surface)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSpeaking
                          ? accent
                          : (isEmergency
                                ? colorScheme.primary.withValues(alpha: 0.7)
                                : colorScheme.outline.withValues(
                                    alpha: isDark ? 0.55 : 0.2,
                                  )),
                      width: isSpeaking ? 1.6 : 1.0,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _speakPhrase(phrase),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 46,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ÜSTTE: Seçili acil durum dilindeki metin
                                SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    targetText,
                                    textDirection: _selectedLang.textDirection,
                                    textAlign: _selectedLang.isRtl
                                        ? TextAlign.right
                                        : TextAlign.left,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      height: 1.25,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                // ALTTA: Uygulamanın seçili dilindeki karşılığı
                                Text(
                                  appText,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSpeaking
                                  ? accent
                                  : accent.withValues(
                                      alpha: isDark ? 0.16 : 0.12,
                                    ),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Icon(
                              isSpeaking
                                  ? Icons.graphic_eq_rounded
                                  : Icons.volume_up_rounded,
                              size: 22,
                              color: isSpeaking ? Colors.white : accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? colorScheme.primary.withValues(alpha: 0.18)
          : (isDark
                ? const Color(0xFF15181F)
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected
              ? colorScheme.primary
              : colorScheme.outline.withValues(alpha: isDark ? 0.55 : 0.22),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
