import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_strings.dart';

class KasaLanguageNotifier extends Notifier<KasaLanguage> {
  @override
  KasaLanguage build() => KasaLanguage.tr;

  void setLanguage(KasaLanguage language) {
    state = language;
  }
}

final kasaLanguageProvider =
    NotifierProvider<KasaLanguageNotifier, KasaLanguage>(
  KasaLanguageNotifier.new,
);

final appStringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(kasaLanguageProvider);
  return AppStrings.of(lang);
});
