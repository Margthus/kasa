/// System Manager tarafından yönetilen çevrimdışı paket türleri.
enum KasaPackageType {
  aiModel,
  knowledgeZim,
  videoArchive,
  offlineMap,
  survivalPack,
}

/// Paket indirme ve doğrulama durumu.
enum PackageInstallStatus {
  available,
  downloading,
  paused,
  verifying,
  installed,
  failed,
}

/// Manifest tabanlı çevrimdışı veri paketi modeli (Faz 1 altyapısı).
class DownloadPackage {
  const DownloadPackage({
    required this.id,
    required this.name,
    required this.type,
    required this.version,
    required this.sizeBytes,
    required this.sha256,
    required this.downloadUrl,
    this.localPath,
    this.status = PackageInstallStatus.available,
  });

  final String id;
  final String name;
  final KasaPackageType type;
  final String version;
  final int sizeBytes;
  final String sha256;
  final String downloadUrl;
  final String? localPath;
  final PackageInstallStatus status;
}
