import 'package:material_ui/material_ui.dart';

enum KasaThemeMode {
  dark('Koyu • Rust Turuncusu'),
  emergencyOled('Acil Durum • OLED Siyah'),
  light('Açık');

  const KasaThemeMode(this.label);
  final String label;
}

class KasaTheme {
  /// KASA marka rengi: Endüstriyel Rust turuncusu.
  static const rustOrange = Color(0xFFD94E28);
  static const rustOrangeBright = Color(0xFFEA623C);
  static const darkBackground = Color(0xFF0B0C0E);
  static const darkSurface = Color(0xFF14161A);
  static const darkSurfaceVariant = Color(0xFF1C1F24);
  static const tacticalTeal = Color(0xFF2FA386);

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: rustOrange,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF4A1B0E),
      onPrimaryContainer: Color(0xFFFFDBD1),
      secondary: tacticalTeal,
      onSecondary: Colors.black,
      surface: darkSurface,
      onSurface: Color(0xFFECEEF2),
      surfaceContainerHighest: darkSurfaceVariant,
      onSurfaceVariant: Color(0xFFA0A7B4),
      outline: Color(0xFF2B303A),
      error: Color(0xFFEF5350),
      onError: Colors.black,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkBackground,
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF252932)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: Color(0xFFECEEF2),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: rustOrange,
          foregroundColor: Colors.white,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: rustOrange,
        foregroundColor: Colors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkSurfaceVariant,
        selectedColor: rustOrange.withValues(alpha: 0.22),
        side: const BorderSide(color: Color(0xFF2B303A)),
        labelStyle: const TextStyle(color: Color(0xFFECEEF2)),
      ),
    );
  }

  /// OLED ekranlarda minimum pil tüketimi için saf siyah + Rust turuncusu kontrast.
  static ThemeData emergencyOled() {
    const scheme = ColorScheme.dark(
      primary: rustOrangeBright,
      onPrimary: Colors.black,
      secondary: tacticalTeal,
      onSecondary: Colors.black,
      surface: Colors.black,
      onSurface: Colors.white,
      outline: rustOrange,
      error: Color(0xFFFF5252),
      onError: Colors.black,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.black,
      cardTheme: CardThemeData(
        color: Colors.black,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: rustOrange, width: 1.2),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: rustOrange,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
      ),
    );
  }
}
