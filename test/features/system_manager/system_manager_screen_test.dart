import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/theme/kasa_theme.dart';
import 'package:kasa/features/settings/presentation/settings_screen.dart';
import 'package:kasa/features/system_manager/presentation/system_manager_controller.dart';
import 'package:kasa/features/system_manager/presentation/system_manager_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
      'Paket Marketi filters by category, ISO 639-3 language, and includes Mini & Maxi Wikipedia',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          installedPackagesRepositoryProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: KasaTheme.dark(),
          home: const SystemManagerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Paket Marketi'), findsOneWidget);

    // Bilgi Arşivi kategorisine filtrele
    await tester.tap(find.widgetWithText(FilterChip, 'Bilgi Arşivi'));
    await tester.pumpAndSettle();

    expect(find.text('Vikipedi Türkçe (Mini)'), findsOneWidget);
    expect(find.text('Vikipedi Türkçe (Tam • Resimli / Maxi)'), findsOneWidget);

    // İngilizce dil filtresine geç (ISO 639-3: ENG)
    await tester.tap(find.widgetWithText(ChoiceChip, 'ENG • English'));
    await tester.pumpAndSettle();

    expect(find.text('Wikipedia English (Mini)'), findsOneWidget);
    expect(
      find.text('Wikipedia English (Full • Illustrated / Maxi)'),
      findsOneWidget,
    );
    expect(find.text('Vikipedi Türkçe (Mini)'), findsNothing);

    // Arama kutusuyla Maxi filtrele
    await tester.enterText(find.byType(TextField), 'Maxi');
    await tester.pumpAndSettle();

    expect(
      find.text('Wikipedia English (Full • Illustrated / Maxi)'),
      findsOneWidget,
    );
    expect(find.text('Wikipedia English (Mini)'), findsNothing);
  });

  testWidgets('SettingsScreen switches app language live from TR to EN',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: KasaTheme.dark(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ayarlar'), findsOneWidget);
    expect(find.text('Türkçe'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Español'), findsNothing);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Appearance & Battery Profile'), findsOneWidget);
  });
}
