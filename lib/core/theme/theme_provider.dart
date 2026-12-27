import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'kasa_theme.dart';

class KasaThemeNotifier extends Notifier<KasaThemeMode> {
  @override
  KasaThemeMode build() => KasaThemeMode.dark;

  void setMode(KasaThemeMode mode) {
    state = mode;
  }

  void toggleEmergencyOled() {
    state = state == KasaThemeMode.emergencyOled
        ? KasaThemeMode.dark
        : KasaThemeMode.emergencyOled;
  }
}

final kasaThemeModeProvider =
    NotifierProvider<KasaThemeNotifier, KasaThemeMode>(KasaThemeNotifier.new);

final activeThemeDataProvider = Provider<ThemeData>((ref) {
  final mode = ref.watch(kasaThemeModeProvider);
  return switch (mode) {
    KasaThemeMode.dark => KasaTheme.dark(),
    KasaThemeMode.emergencyOled => KasaTheme.emergencyOled(),
    KasaThemeMode.light => KasaTheme.light(),
  };
});
