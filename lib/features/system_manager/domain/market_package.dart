import '../../../core/downloads/download_package.dart';
import '../../../core/l10n/app_strings.dart';

/// Paket Marketi kataloğundaki indirilebilir bir veri paketi.
class MarketPackage {
  const MarketPackage({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.languageCode,
    required this.version,
    required this.sizeBytes,
    required this.sha256,
    required this.downloadUrl,
    required this.fileName,
    this.minRamGb,
    this.tags = const [],
    this.supportedLanguages = const [],
    this.isMostStable = false,
  });

  final String id;
  final String name;
  final String description;
  final KasaPackageType type;

  /// `'global'`, `'tur'`, `'eng'`, `'deu'`, ...
  final String languageCode;
  final String version;
  final int sizeBytes;
  final String sha256;
  final String downloadUrl;
  final String fileName;
  final int? minRamGb;
  final List<String> tags;
  final List<String> supportedLanguages;
  final bool isMostStable;

  bool matchesLanguage(String code) {
    if (languageCode == code) return true;
    if (supportedLanguages.contains(code)) return true;
    // Çok dilli (global) AI modelleri her dil filtresinde görünür kalır.
    if (type == KasaPackageType.aiModel && languageCode == 'global') {
      return true;
    }
    return false;
  }

  factory MarketPackage.fromJson(Map<String, dynamic> json) {
    return MarketPackage(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      type: KasaPackageType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => KasaPackageType.survivalPack,
      ),
      languageCode: (json['languageCode'] as String?) ?? 'global',
      version: json['version'] as String,
      sizeBytes: (json['sizeBytes'] as num).toInt(),
      sha256: (json['sha256'] as String?) ?? '',
      downloadUrl: json['downloadUrl'] as String,
      fileName: json['fileName'] as String,
      minRamGb: (json['minRamGb'] as num?)?.toInt(),
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
      isMostStable: json['isMostStable'] == true,
    );
  }

  String get formattedSize => formatBytes(sizeBytes);

  String get languageBadge =>
      languageCode == 'global' ? 'GLOBAL' : languageCode.toUpperCase();
}

String formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unitIndex = 0;
  while (value >= 1024 && unitIndex < units.length - 1) {
    value /= 1024;
    unitIndex++;
  }
  final decimals = unitIndex <= 1 ? 0 : (value >= 100 ? 0 : 1);
  return '${value.toStringAsFixed(decimals)} ${units[unitIndex]}';
}

extension KasaPackageTypeLabel on KasaPackageType {
  String localizedName(AppStrings s) => switch (this) {
        KasaPackageType.aiModel => s.catAiModels,
        KasaPackageType.knowledgeZim => s.catKnowledge,
        KasaPackageType.videoArchive => s.catVideos,
        KasaPackageType.offlineMap => s.catMaps,
        KasaPackageType.survivalPack => s.catSurvival,
      };
}
