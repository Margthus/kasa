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
        id: 'ai-qwen25-1.5b-q4',
        name: 'Qwen 2.5 1.5B Instruct (Q4_K_M)',
        description:
            'Multilingual (EN/TR/ES/FR/AR/ZH) compact offline assistant optimized for mobile RAM.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.5.0',
        sizeBytes: 1120 * mb,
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
        sizeBytes: 808 * mb,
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
        sizeBytes: 2050 * mb,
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

      // ==================== OFFLINE HARİTALAR (GLOBAL & BÖLGESEL PMTILES) ====================
      MarketPackage(
        id: 'map-world-overview',
        name: 'World Base Vector Map',
        description:
            'Global countries, major cities, highways, and terrain overview (zoom 0–8).',
        type: KasaPackageType.offlineMap,
        languageCode: 'global',
        version: '2026.12',
        sizeBytes: 650 * mb,
        sha256: '',
        downloadUrl: 'https://maps.kasa-offline.invalid/world-base-2026.pmtiles',
        fileName: 'world-base-2026.pmtiles',
        tags: ['PMTiles', 'OSM', 'World'],
      ),
      MarketPackage(
        id: 'map-europe-vector',
        name: 'Europe Full Vector Map',
        description:
            'Detailed OpenStreetMap vector map covering Europe roads, towns, and POIs.',
        type: KasaPackageType.offlineMap,
        languageCode: 'global',
        version: '2026.12',
        sizeBytes: 14 * gb,
        sha256: '',
        downloadUrl: 'https://maps.kasa-offline.invalid/europe-2026.pmtiles',
        fileName: 'europe-2026.pmtiles',
        tags: ['PMTiles', 'OSM', 'Europe'],
      ),
      MarketPackage(
        id: 'map-north-america-vector',
        name: 'North America Vector Map',
        description:
            'Detailed offline OSM vector map for US, Canada, and Mexico.',
        type: KasaPackageType.offlineMap,
        languageCode: 'global',
        version: '2026.12',
        sizeBytes: 12 * gb,
        sha256: '',
        downloadUrl:
            'https://maps.kasa-offline.invalid/north-america-2026.pmtiles',
        fileName: 'north-america-2026.pmtiles',
        tags: ['PMTiles', 'OSM', 'Americas'],
      ),
      MarketPackage(
        id: 'map-turkey-vector',
        name: 'Türkiye Tam Vektör Haritası',
        description:
            'OpenStreetMap tabanlı tüm Türkiye yol, yerleşim ve arazi vektör harita paketi.',
        type: KasaPackageType.offlineMap,
        languageCode: 'tur',
        version: '2026.12',
        sizeBytes: 780 * mb,
        sha256: '',
        downloadUrl: 'https://maps.kasa-offline.invalid/turkey-2026.pmtiles',
        fileName: 'turkey-2026.pmtiles',
        tags: ['PMTiles', 'OSM', 'Türkiye'],
      ),
      MarketPackage(
        id: 'map-middle-east-vector',
        name: 'Middle East Vector Map',
        description:
            'Offline vector map for the Middle East & Arabian Peninsula.',
        type: KasaPackageType.offlineMap,
        languageCode: 'ara',
        version: '2026.12',
        sizeBytes: 1900 * mb,
        sha256: '',
        downloadUrl:
            'https://maps.kasa-offline.invalid/middle-east-2026.pmtiles',
        fileName: 'middle-east-2026.pmtiles',
        tags: ['PMTiles', 'OSM', 'MENA'],
      ),
      MarketPackage(
        id: 'map-east-asia-vector',
        name: 'East Asia Vector Map',
        description: 'Offline OSM vector map covering East Asia regions.',
        type: KasaPackageType.offlineMap,
        languageCode: 'zho',
        version: '2026.12',
        sizeBytes: 8 * gb,
        sha256: '',
        downloadUrl: 'https://maps.kasa-offline.invalid/east-asia-2026.pmtiles',
        fileName: 'east-asia-2026.pmtiles',
        tags: ['PMTiles', 'OSM', 'Asia'],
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
