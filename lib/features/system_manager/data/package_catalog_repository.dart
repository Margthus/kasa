import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/downloads/download_package.dart';
import '../domain/market_package.dart';

/// Doğrulanmış gerçek HuggingFace GGUF modelleri ve uzak manifest desteği.
/// Bilgi Arşivi (Kiwix), Survival (Kiwix Afet/Tıp) ve 250 Ülke Haritası
/// canlı API'lerden (`KiwixOpdsService`, `WorldMapsCatalogService`) çekilir.
class PackageCatalogRepository {
  PackageCatalogRepository({http.Client? client}) : _externalClient = client;

  final http.Client? _externalClient;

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

  /// Doğrulanmış (HTTP 200) açık kaynak HuggingFace GGUF AI modelleri.
  List<MarketPackage> getVerifiedAiModels() {
    return const [
      MarketPackage(
        id: 'ai-qwen25-0.5b-q4',
        name: 'Qwen 2.5 0.5B Instruct (Q4_K_M)',
        description:
            'Ultra-compact 469 MB multilingual offline model — fast test & runs on any 2 GB+ RAM Android.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.5.0',
        sizeBytes: 491400032,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf',
        fileName: 'qwen2.5-0.5b-instruct-q4_k_m.gguf',
        minRamGb: 2,
        tags: ['GGUF', '0.5B', 'HuggingFace'],
      ),
      MarketPackage(
        id: 'ai-llama32-1b-q4',
        name: 'Llama 3.2 1B Instruct (Q4_K_M)',
        description:
            'Lightweight Meta Llama 3.2 1B offline model for low-RAM Android devices.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '3.2.0',
        sizeBytes: 807694464,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf',
        fileName: 'llama-3.2-1b-instruct-q4_k_m.gguf',
        minRamGb: 3,
        tags: ['GGUF', '1B', 'HuggingFace'],
      ),
      MarketPackage(
        id: 'ai-gemma3-1b-q4',
        name: 'Gemma 3 1B Instruct (Q4_K_M)',
        description:
            'Google Gemma 3 1B multilingual offline model — fast and accurate for 3 GB+ RAM devices.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '3.0.0',
        sizeBytes: 806058272,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/unsloth/gemma-3-1b-it-GGUF/resolve/main/gemma-3-1b-it-Q4_K_M.gguf',
        fileName: 'gemma-3-1b-it-q4_k_m.gguf',
        minRamGb: 3,
        tags: ['GGUF', '1B', 'Gemma', 'Google'],
      ),
      MarketPackage(
        id: 'ai-qwen25-1.5b-q4',
        name: 'Qwen 2.5 1.5B Instruct (Q4_K_M)',
        description:
            'Strong multilingual (TR/EN/ES/FR/DE/AR/ZH) offline assistant balanced for 4 GB+ RAM.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.5.0',
        sizeBytes: 1117320736,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf',
        fileName: 'qwen2.5-1.5b-instruct-q4_k_m.gguf',
        minRamGb: 4,
        tags: ['GGUF', '1.5B', 'Türkçe Önerilen'],
      ),
      MarketPackage(
        id: 'ai-gemma2-2b-q4',
        name: 'Gemma 2 2B Instruct (Q4_K_M)',
        description:
            'Google Gemma 2 2B offline model with strong reasoning and clean responses for 4 GB+ RAM.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.0.0',
        sizeBytes: 1708582752,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/bartowski/gemma-2-2b-it-GGUF/resolve/main/gemma-2-2b-it-Q4_K_M.gguf',
        fileName: 'gemma-2-2b-it-q4_k_m.gguf',
        minRamGb: 4,
        tags: ['GGUF', '2B', 'Gemma', 'Google'],
      ),
      MarketPackage(
        id: 'ai-qwen25-3b-q4',
        name: 'Qwen 2.5 3B Instruct (Q4_K_M)',
        description:
            'High-quality Turkish & multilingual reasoning; recommended for 6 GB+ RAM devices.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '2.5.0',
        sizeBytes: 2104932768,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/Qwen/Qwen2.5-3B-Instruct-GGUF/resolve/main/qwen2.5-3b-instruct-q4_k_m.gguf',
        fileName: 'qwen2.5-3b-instruct-q4_k_m.gguf',
        minRamGb: 6,
        tags: ['GGUF', '3B', 'En İyi Türkçe'],
      ),
      MarketPackage(
        id: 'ai-gemma3-4b-q4',
        name: 'Gemma 3 4B Instruct (Q4_K_M)',
        description:
            'Google Gemma 3 4B high-capability offline model for 6 GB+ RAM devices.',
        type: KasaPackageType.aiModel,
        languageCode: 'global',
        version: '3.0.0',
        sizeBytes: 2489894016,
        sha256: '',
        downloadUrl:
            'https://huggingface.co/unsloth/gemma-3-4b-it-GGUF/resolve/main/gemma-3-4b-it-Q4_K_M.gguf',
        fileName: 'gemma-3-4b-it-q4_k_m.gguf',
        minRamGb: 6,
        tags: ['GGUF', '4B', 'Gemma', 'Google'],
      ),
    ];
  }

  /// Çevrimdışı açılışta gösterilen başlangıç kataloğu (sıfır uydurma veri).
  List<MarketPackage> getBuiltInCatalog() => getVerifiedAiModels();
}
