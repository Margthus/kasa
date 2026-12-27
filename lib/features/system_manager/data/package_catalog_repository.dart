import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/downloads/download_package.dart';
import '../domain/market_package.dart';

/// Uzak manifest URL'sinden veya yerleşik global başlangıç kataloğundan
/// indirilebilir KASA paketlerini yükler.
class PackageCatalogRepository {
  PackageCatalogRepository({http.Client? client}) : _externalClient = client;

  final http.Client? _externalClient;

  /// Uzak bir JSON manifest dosyasından paket listesi çeker.
  Future<List<MarketPackage>> fetchFromManifestUrl(Uri manifestUri) async {
    final client = _externalClient ?? http.Client();
    try {
      final response = await client.get(manifestUri);
      if (response.statusCode != 200) {
        throw Exception('Manifest yüklenemedi (HTTP ${response.statusCode})');
      }
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final list = decoded['packages'] as List<dynamic>? ?? const [];
      return list
          .map((e) => MarketPackage.fromJson(e as Map<String, dynamic>))
          .toList();
    } finally {
      if (_externalClient == null) {
        client.close();
      }
    }
  }

  /// Tüm desteklenen diller (TR, EN, ES, FR, AR, ZH) ve global paketleri içeren
  /// Paket Marketi başlangıç kataloğu.
  List<MarketPackage> getBuiltInCatalog() {
    const mb = 1024 * 1024;
    const gb = 1024 * 1024 * 1024;

    return const [
      // ==================== AI MODELLERİ (GLOBAL / ÇOK DİLLİ) ====================
      MarketPackage(
        id: 'ai-qwen25-0.5b-q4',
        name: 'Qwen 2.5 0.5B Instruct (Q4_K_M)',
        description:
            'Ultra-compact 469 MB multilingual offline model — instant download & runs on any 2 GB+ RAM Android.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.5.0',
        sizeBytes: 491400032,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf',
        fileName: 'qwen2.5-0.5b-instruct-q4_k_m.gguf',
        minRamGb: 2,
        tags: ['GGUF', '0.5B', 'Ultra Hızlı'],
      ),
      MarketPackage(
        id: 'ai-qwen25-1.5b-q4',
        name: 'Qwen 2.5 1.5B Instruct (Q4_K_M)',
        description:
            'Multilingual (EN/TR/ES/FR/AR/ZH) compact offline assistant optimized for mobile RAM.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.5.0',
        sizeBytes: 1117320736,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf',
        fileName: 'qwen2.5-1.5b-instruct-q4_k_m.gguf',
        minRamGb: 4,
        tags: ['GGUF', '1.5B', 'Multilingual'],
      ),
      MarketPackage(
        id: 'ai-llama32-1b-q4',
        name: 'Llama 3.2 1B Instruct (Q4_K_M)',
        description:
            'Ultra-lightweight fast offline model for low-RAM and older Android devices.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '3.2.0',
        sizeBytes: 807694464,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf',
        fileName: 'llama-3.2-1b-instruct-q4_k_m.gguf',
        minRamGb: 3,
        tags: ['GGUF', '1B', 'Fast'],
      ),
      MarketPackage(
        id: 'ai-qwen25-3b-q4',
        name: 'Qwen 2.5 3B Instruct (Q4_K_M)',
        description:
            'Higher reasoning and summarization quality across 29+ languages; 6 GB+ RAM recommended.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.5.0',
        sizeBytes: 2104932768,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/Qwen/Qwen2.5-3B-Instruct-GGUF/resolve/main/qwen2.5-3b-instruct-q4_k_m.gguf',
        fileName: 'qwen2.5-3b-instruct-q4_k_m.gguf',
        minRamGb: 6,
        tags: ['GGUF', '3B', 'Multilingual'],
      ),

      // ==================== WİKİPEDİA (TÜRKÇE: MİNİ + MAXİ RESİMLİ) ====================
      MarketPackage(
        id: 'zim-wikipedia-tr-mini',
        name: 'Vikipedi Türkçe (Mini)',
        description:
            'Tüm Türkçe Vikipedi maddelerinin giriş özetleri. Düşük depolama alanı kaplar.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'tur',
        version: '2026-10',
        sizeBytes: 420 * mb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_tr_all_mini.zim',
        fileName: 'wikipedia_tr_all_mini.zim',
        tags: ['ZIM', 'Mini', 'Kiwix'],
      ),
      MarketPackage(
        id: 'zim-wikipedia-tr-maxi',
        name: 'Vikipedi Türkçe (Tam • Resimli / Maxi)',
        description:
            'Tüm Türkçe Vikipedi maddeleri, tam metinler ve görselleriyle eksiksiz çevrimdışı arşiv.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'tur',
        version: '2026-10',
        sizeBytes: 7 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_tr_all_maxi.zim',
        fileName: 'wikipedia_tr_all_maxi.zim',
        tags: ['ZIM', 'Maxi', 'Resimli'],
      ),

      // ==================== WIKIPEDIA (ENGLISH: MINI + MAXI ILLUSTRATED) ====================
      MarketPackage(
        id: 'zim-wikipedia-en-mini',
        name: 'Wikipedia English (Mini)',
        description:
            'Lead sections of all English Wikipedia articles in a compact offline ZIM archive.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'eng',
        version: '2026-10',
        sizeBytes: 12 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_en_all_mini.zim',
        fileName: 'wikipedia_en_all_mini.zim',
        tags: ['ZIM', 'Mini', 'Kiwix'],
      ),
      MarketPackage(
        id: 'zim-wikipedia-en-maxi',
        name: 'Wikipedia English (Full • Illustrated / Maxi)',
        description:
            'Complete English Wikipedia with full articles and illustrations for deep offline reference.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'eng',
        version: '2026-10',
        sizeBytes: 105 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_en_all_maxi.zim',
        fileName: 'wikipedia_en_all_maxi.zim',
        tags: ['ZIM', 'Maxi', 'Illustrated'],
      ),

      // ==================== WIKIPEDIA (ESPAÑOL: MINI + MAXI) ====================
      MarketPackage(
        id: 'zim-wikipedia-es-mini',
        name: 'Wikipedia Español (Mini)',
        description:
            'Resúmenes de todos los artículos de Wikipedia en español con bajo uso de espacio.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'spa',
        version: '2026-10',
        sizeBytes: 2 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_es_all_mini.zim',
        fileName: 'wikipedia_es_all_mini.zim',
        tags: ['ZIM', 'Mini', 'Kiwix'],
      ),
      MarketPackage(
        id: 'zim-wikipedia-es-maxi',
        name: 'Wikipedia Español (Completa • Ilustrada / Maxi)',
        description:
            'Wikipedia completa en español con textos íntegros e imágenes sin conexión.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'spa',
        version: '2026-10',
        sizeBytes: 24 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_es_all_maxi.zim',
        fileName: 'wikipedia_es_all_maxi.zim',
        tags: ['ZIM', 'Maxi', 'Ilustrada'],
      ),

      // ==================== WIKIPEDIA (FRANÇAIS: MINI + MAXI) ====================
      MarketPackage(
        id: 'zim-wikipedia-fr-mini',
        name: 'Wikipédia Français (Mini)',
        description:
            'Introductions de tous les articles Wikipédia en français, format léger hors-ligne.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'fra',
        version: '2026-10',
        sizeBytes: 3 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_fr_all_mini.zim',
        fileName: 'wikipedia_fr_all_mini.zim',
        tags: ['ZIM', 'Mini', 'Kiwix'],
      ),
      MarketPackage(
        id: 'zim-wikipedia-fr-maxi',
        name: 'Wikipédia Français (Complète • Illustrée / Maxi)',
        description:
            'Wikipédia française complète avec tous les articles et images hors-ligne.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'fra',
        version: '2026-10',
        sizeBytes: 36 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_fr_all_maxi.zim',
        fileName: 'wikipedia_fr_all_maxi.zim',
        tags: ['ZIM', 'Maxi', 'Illustrée'],
      ),

      // ==================== WIKIPEDIA (العربية: MINI + MAXI) ====================
      MarketPackage(
        id: 'zim-wikipedia-ar-mini',
        name: 'ويكيبيديا العربية (Mini)',
        description:
            'ملخصات جميع مقالات ويكيبيديا العربية بحجم خفيف للعمل بدون إنترنت.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'ara',
        version: '2026-10',
        sizeBytes: 1200 * mb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_ar_all_mini.zim',
        fileName: 'wikipedia_ar_all_mini.zim',
        tags: ['ZIM', 'Mini', 'Kiwix'],
      ),
      MarketPackage(
        id: 'zim-wikipedia-ar-maxi',
        name: 'ويكيبيديا العربية (كاملة بالصور / Maxi)',
        description:
            'موسوعة ويكيبيديا العربية الكاملة مع النصوص والصور بدون اتصال.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'ara',
        version: '2026-10',
        sizeBytes: 15 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_ar_all_maxi.zim',
        fileName: 'wikipedia_ar_all_maxi.zim',
        tags: ['ZIM', 'Maxi', 'بالصور'],
      ),

      // ==================== WIKIPEDIA (中文: MINI + MAXI) ====================
      MarketPackage(
        id: 'zim-wikipedia-zh-mini',
        name: '维基百科 中文 (Mini)',
        description: '中文维基百科全站词条摘要，占用空间小，适合快速离线查询。',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'zho',
        version: '2026-10',
        sizeBytes: 1800 * mb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_zh_all_mini.zim',
        fileName: 'wikipedia_zh_all_mini.zim',
        tags: ['ZIM', 'Mini', 'Kiwix'],
      ),
      MarketPackage(
        id: 'zim-wikipedia-zh-maxi',
        name: '维基百科 中文 (完整图文版 / Maxi)',
        description: '包含完整正文与插图的中文维基百科离线完整版。',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'zho',
        version: '2026-10',
        sizeBytes: 22 * gb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_zh_all_maxi.zim',
        fileName: 'wikipedia_zh_all_maxi.zim',
        tags: ['ZIM', 'Maxi', '图文版'],
      ),

      // ==================== WIKIMED (MEDICAL) ====================
      MarketPackage(
        id: 'zim-wikimed-en',
        name: 'WikiMed Medical Encyclopedia (EN)',
        description:
            'Offline illustrated medical reference covering diseases, trauma, and pharmacology.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'eng',
        version: '2026-09',
        sizeBytes: 1850 * mb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_en_medicine_maxi.zim',
        fileName: 'wikipedia_en_medicine_maxi.zim',
        tags: ['ZIM', 'Medical', 'Illustrated'],
      ),
      MarketPackage(
        id: 'zim-wikimed-tr',
        name: 'WikiMed Tıp Ansiklopedisi (TR)',
        description:
            'İnternet olmadan temel sağlık, hastalıklar, ilaçlar ve acil tıp referans arşivi.',
        type: KasaPackageType.knowledgeZim,
        languageCode: 'tur',
        version: '2026-09',
        sizeBytes: 290 * mb,
        sha256: '',
        downloadUrl:
            'https://download.kiwix.org/zim/wikipedia/wikipedia_tr_medicine_maxi.zim',
        fileName: 'wikipedia_tr_medicine_maxi.zim',
        tags: ['ZIM', 'Tıp', 'Resimli'],
      ),

      // ==================== OFFLINE HARİTALAR (MAPLIBRE OFFLINE REGIONS) ====================
      MarketPackage(
        id: 'map-istanbul-vector',
        name: 'İstanbul Detaylı Vektör Haritası',
        description:
            'İstanbul ve çevresi sokak/bina düzeyinde çevrimdışı vektör harita (Zoom 5–13).',
        type: KasaPackageType.offlineMap,
        languageCode: 'tur',
        version: '2026.12',
        sizeBytes: 65 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=28.50&south=40.80&east=29.50&north=41.35&minZoom=5&maxZoom=13',
        fileName: 'istanbul_offline_region',
        tags: ['MapLibre', 'OSM', 'Sokak Detayı'],
      ),
      MarketPackage(
        id: 'map-ankara-vector',
        name: 'Ankara Detaylı Vektör Haritası',
        description:
            'Ankara merkez ve ilçeleri sokak düzeyinde çevrimdışı vektör harita (Zoom 5–13).',
        type: KasaPackageType.offlineMap,
        languageCode: 'tur',
        version: '2026.12',
        sizeBytes: 48 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=32.45&south=39.65&east=33.25&north=40.15&minZoom=5&maxZoom=13',
        fileName: 'ankara_offline_region',
        tags: ['MapLibre', 'OSM', 'Sokak Detayı'],
      ),
      MarketPackage(
        id: 'map-turkey-vector',
        name: 'Türkiye Tam Vektör Haritası',
        description:
            'OpenStreetMap tabanlı tüm Türkiye yol, yerleşim ve arazi vektör harita paketi (Zoom 3–10).',
        type: KasaPackageType.offlineMap,
        languageCode: 'tur',
        version: '2026.12',
        sizeBytes: 140 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=25.60&south=35.80&east=44.85&north=42.15&minZoom=3&maxZoom=10',
        fileName: 'turkey_offline_region',
        tags: ['MapLibre', 'OSM', 'Türkiye'],
      ),
      MarketPackage(
        id: 'map-world-overview',
        name: 'World Base Vector Map',
        description:
            'Global countries, major cities, highways, and terrain overview (Zoom 0–6).',
        type: KasaPackageType.offlineMap,
        languageCode: 'global',
        version: '2026.12',
        sizeBytes: 85 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=-179.0&south=-60.0&east=179.0&north=75.0&minZoom=0&maxZoom=6',
        fileName: 'world_offline_region',
        tags: ['MapLibre', 'OSM', 'World'],
      ),
      MarketPackage(
        id: 'map-europe-vector',
        name: 'Europe Vector Map',
        description:
            'OpenStreetMap vector map covering Europe roads, cities, and regions (Zoom 3–8).',
        type: KasaPackageType.offlineMap,
        languageCode: 'global',
        version: '2026.12',
        sizeBytes: 180 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=-10.5&south=35.0&east=32.0&north=65.0&minZoom=3&maxZoom=8',
        fileName: 'europe_offline_region',
        tags: ['MapLibre', 'OSM', 'Europe'],
      ),
      MarketPackage(
        id: 'map-north-america-vector',
        name: 'North America Vector Map',
        description:
            'Offline OSM vector map for US, Canada, and Mexico (Zoom 3–8).',
        type: KasaPackageType.offlineMap,
        languageCode: 'global',
        version: '2026.12',
        sizeBytes: 210 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=-130.0&south=24.0&east=-65.0&north=55.0&minZoom=3&maxZoom=8',
        fileName: 'north_america_offline_region',
        tags: ['MapLibre', 'OSM', 'Americas'],
      ),
      MarketPackage(
        id: 'map-middle-east-vector',
        name: 'Middle East Vector Map',
        description:
            'Offline vector map for the Middle East & Arabian Peninsula (Zoom 3–8).',
        type: KasaPackageType.offlineMap,
        languageCode: 'ara',
        version: '2026.12',
        sizeBytes: 95 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=34.0&south=12.0&east=60.0&north=38.0&minZoom=3&maxZoom=8',
        fileName: 'middle_east_offline_region',
        tags: ['MapLibre', 'OSM', 'MENA'],
      ),
      MarketPackage(
        id: 'map-east-asia-vector',
        name: 'East Asia Vector Map',
        description: 'Offline OSM vector map covering East Asia regions (Zoom 3–8).',
        type: KasaPackageType.offlineMap,
        languageCode: 'zho',
        version: '2026.12',
        sizeBytes: 190 * mb,
        sha256: '',
        downloadUrl:
            'kasa-map://bounds?west=100.0&south=18.0&east=146.0&north=48.0&minZoom=3&maxZoom=8',
        fileName: 'east_asia_offline_region',
        tags: ['MapLibre', 'OSM', 'Asia'],
      ),

      // ==================== SURVIVAL REHBERLERİ (6 DİL) ====================
      MarketPackage(
        id: 'survival-core-tr',
        name: 'Temel Acil Durum & İlk Yardım Paketi (TR)',
        description:
            'Deprem, ilk yardım, su arıtma, barınma ve acil haberleşme rehberleri.',
        type: KasaPackageType.survivalPack,
        languageCode: 'tur',
        version: '1.0.0',
        sizeBytes: 14 * mb,
        sha256: '',
        downloadUrl: 'https://packs.kasa-offline.invalid/survival-core-tr.json',
        fileName: 'survival-core-tr.json',
        tags: ['İlk Yardım', 'Deprem', 'Su'],
      ),
      MarketPackage(
        id: 'survival-core-en',
        name: 'Essential Survival & First Aid Pack (EN)',
        description:
            'Verified emergency guides for trauma first aid, water purification, shelter, and comms.',
        type: KasaPackageType.survivalPack,
        languageCode: 'eng',
        version: '1.0.0',
        sizeBytes: 16 * mb,
        sha256: '',
        downloadUrl: 'https://packs.kasa-offline.invalid/survival-core-en.json',
        fileName: 'survival-core-en.json',
        tags: ['First Aid', 'Water', 'Shelter'],
      ),
      MarketPackage(
        id: 'survival-core-es',
        name: 'Guía Esencial de Supervivencia y Primeros Auxilios (ES)',
        description:
            'Primeros auxilios, purificación de agua, refugio y comunicaciones de emergencia.',
        type: KasaPackageType.survivalPack,
        languageCode: 'spa',
        version: '1.0.0',
        sizeBytes: 15 * mb,
        sha256: '',
        downloadUrl: 'https://packs.kasa-offline.invalid/survival-core-es.json',
        fileName: 'survival-core-es.json',
        tags: ['Primeros Auxilios', 'Agua'],
      ),
      MarketPackage(
        id: 'survival-core-fr',
        name: 'Guide Essentiel de Survie et Premiers Secours (FR)',
        description:
            'Premiers secours, purification de l’eau, abri et radiocommunications d’urgence.',
        type: KasaPackageType.survivalPack,
        languageCode: 'fra',
        version: '1.0.0',
        sizeBytes: 15 * mb,
        sha256: '',
        downloadUrl: 'https://packs.kasa-offline.invalid/survival-core-fr.json',
        fileName: 'survival-core-fr.json',
        tags: ['Secours', 'Eau', 'Abri'],
      ),
      MarketPackage(
        id: 'survival-core-ar',
        name: 'دليل النجاة والإسعافات الأولية الأساسي (AR)',
        description:
            'إرشادات الطوارئ للإسعافات الأولية وتنقية المياه والمأوى والاتصالات.',
        type: KasaPackageType.survivalPack,
        languageCode: 'ara',
        version: '1.0.0',
        sizeBytes: 15 * mb,
        sha256: '',
        downloadUrl: 'https://packs.kasa-offline.invalid/survival-core-ar.json',
        fileName: 'survival-core-ar.json',
        tags: ['إسعافات', 'طوارئ'],
      ),
      MarketPackage(
        id: 'survival-core-zh',
        name: '基础应急生存与急救指南包 (ZH)',
        description: '涵盖外伤急救、净水、庇护所搭建与应急通信的离线指南。',
        type: KasaPackageType.survivalPack,
        languageCode: 'zho',
        version: '1.0.0',
        sizeBytes: 15 * mb,
        sha256: '',
        downloadUrl: 'https://packs.kasa-offline.invalid/survival-core-zh.json',
        fileName: 'survival-core-zh.json',
        tags: ['急救', '净水', '应急'],
      ),
    ];
  }
}
