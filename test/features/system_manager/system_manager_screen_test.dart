import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/downloads/download_package.dart';
import 'package:kasa/core/theme/kasa_theme.dart';
import 'package:kasa/features/settings/presentation/settings_screen.dart';
import 'package:kasa/features/system_manager/data/kiwix_opds_service.dart';
import 'package:kasa/features/system_manager/data/world_maps_catalog_service.dart';
import 'package:kasa/features/system_manager/domain/market_package.dart';
import 'package:kasa/features/system_manager/presentation/system_manager_controller.dart';
import 'package:kasa/features/system_manager/presentation/system_manager_screen.dart';
import 'package:material_ui/material_ui.dart';

class _FakeKiwixOpdsService extends KiwixOpdsService {
  @override
  Future<List<KiwixLanguageOption>> fetchSupportedLanguages() async =>
      KiwixOpdsService.defaultLanguages;

  @override
  Future<List<MarketPackage>> fetchEntries({
    List<String>? iso639_3Languages,
    String? query,
    String? category,
    int count = 40,
    int start = 0,
    KasaPackageType targetType = KasaPackageType.knowledgeZim,
    String? preferredLanguageCode,
  }) async {
    return const [
      MarketPackage(
        id: 'kiwix-wiki-tr-mini',
        name: 'Vikipedi Türkçe (Mini)',
        description: 'Official Kiwix Turkish Wikipedia',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'tur',
        version: '2026-09',
        sizeBytes: 1100000000,
        sha256: '',
        downloadUrl: 'https://download.kiwix.org/zim/wikipedia/wikipedia_tr_all_mini.zim',
        fileName: 'wikipedia_tr_all_mini.zim',
        tags: ['Kiwix', 'ZIM'],
      ),
      MarketPackage(
        id: 'kiwix-wiki-en-maxi',
        name: 'Wikipedia English (Maxi)',
        description: 'Official Kiwix English Wikipedia Illustrated',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'eng',
        version: '2026-09',
        sizeBytes: 95000000000,
        sha256: '',
        downloadUrl: 'https://download.kiwix.org/zim/wikipedia/wikipedia_en_all_maxi.zim',
        fileName: 'wikipedia_en_all_maxi.zim',
        tags: ['Kiwix', 'ZIM', 'Maxi'],
      ),
    ];
  }

  @override
  Future<List<MarketPackage>> fetchSurvivalEntries({
    List<String>? iso639_3Languages,
  }) async {
    return const [
      MarketPackage(
        id: 'kiwix-ready-gov',
        name: 'Ready.gov Disaster Preparedness',
        description: 'Official US FEMA disaster preparedness archive',
        type: KasaPackageType.survivalPack,
        languageCode: 'eng',
        version: '2026-08',
        sizeBytes: 120000000,
        sha256: '',
        downloadUrl: 'https://download.kiwix.org/zim/other/ready.gov_en_all.zim',
        fileName: 'ready.gov_en_all.zim',
        tags: ['Kiwix', 'Survival', 'ZIM'],
      ),
    ];
  }

  @override
  Future<List<MarketPackage>> fetchVideoEntries({
    List<String>? iso639_3Languages,
  }) async {
    return const [
      MarketPackage(
        id: 'kiwix-ted-microbes',
        name: 'A collection of TED videos about microbes',
        description: 'TED Talks offline video archive',
        type: KasaPackageType.videoArchive,
        languageCode: 'eng',
        version: '2026-08',
        sizeBytes: 540000000,
        sha256: '',
        downloadUrl: 'https://download.kiwix.org/zim/ted/ted_en_microbes.zim',
        fileName: 'ted_en_microbes.zim',
        tags: ['Video', 'Kiwix', 'ted'],
      ),
    ];
  }
}

class _FakeWorldMapsCatalogService extends WorldMapsCatalogService {
  @override
  Future<List<MarketPackage>> fetchAllCountryMaps() async {
    return const [
      MarketPackage(
        id: 'map-country-tur',
        name: '🇹🇷 Türkiye (Turkey)',
        description: 'Asia • Western Asia • OpenFreeMap çevrimdışı vektör harita.',
        type: KasaPackageType.offlineMap,
        languageCode: 'tur',
        version: 'OSM Live',
        sizeBytes: 160 * 1024 * 1024,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=25.6&south=35.8&east=44.8&north=42.1&minZoom=3&maxZoom=10',
        fileName: 'tur_offline_region',
        tags: ['MapLibre', 'OSM', 'TUR'],
      ),
    ];
  }
}

void main() {
  testWidgets(
      'Paket Marketi loads live Kiwix, Survival, and World Map sources and filters cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          installedPackagesRepositoryProvider.overrideWith((ref) async => null),
          kiwixOpdsServiceProvider.overrideWithValue(_FakeKiwixOpdsService()),
          worldMapsCatalogServiceProvider
              .overrideWithValue(_FakeWorldMapsCatalogService()),
        ],
        child: MaterialApp(
          theme: KasaTheme.dark(),
          home: const SystemManagerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kaynaklar'), findsOneWidget);

    // Bilgi Arşivi kategorisine açılır menüden filtrele
    await tester.tap(find.byKey(const ValueKey('category_filter_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bilgi Arşivi').last);
    await tester.pumpAndSettle();

    expect(find.text('Vikipedi Türkçe (Mini)'), findsOneWidget);
    expect(find.text('Wikipedia English (Maxi)'), findsOneWidget);

    // Aramalı dil seçiciyi aç ve 'eng' arayarak İngilizce'yi seç
    await tester.tap(find.byKey(const ValueKey('language_filter_dropdown')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('language_search_field')),
      'eng',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENG • English').last);
    await tester.pumpAndSettle();

    expect(find.text('Wikipedia English (Maxi)'), findsOneWidget);
    expect(find.text('Vikipedi Türkçe (Mini)'), findsNothing);

    // Videolar kategorisine geç ve TED video arşivini doğrula
    await tester.tap(find.byKey(const ValueKey('category_filter_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Videolar').last);
    await tester.pumpAndSettle();

    expect(
      find.text('A collection of TED videos about microbes'),
      findsOneWidget,
    );

    // Boyuta göre sıralama menüsünü doğrula
    await tester.tap(find.byKey(const ValueKey('sort_order_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boyut: Küçükten Büyüğe').last);
    await tester.pumpAndSettle();

    // Haritalar kategorisine geç ve Türkiye canlı haritasını doğrula
    await tester.tap(find.byKey(const ValueKey('language_filter_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tüm Diller').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('category_filter_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haritalar').last);
    await tester.pumpAndSettle();

    expect(find.text('🇹🇷 Türkiye (Turkey)'), findsOneWidget);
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

    // Dil seçici penceresini aç ve English seç.
    await tester.tap(find.text('Türkçe'));
    await tester.pumpAndSettle();

    expect(find.text('Español'), findsOneWidget);
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Appearance & Battery Profile'), findsOneWidget);
  });
}
