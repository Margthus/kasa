import '../../../core/downloads/download_package.dart';

/// Tek bir paketin canlı indirme / doğrulama / kurulum durumu.
class PackageDownloadState {
  const PackageDownloadState({
    required this.packageId,
    this.status = PackageInstallStatus.available,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.bytesPerSecond = 0,
    this.isTorrent = false,
    this.peers = 0,
    this.localPath,
    this.errorMessage,
  });

  final String packageId;
  final PackageInstallStatus status;
  final int downloadedBytes;
  final int totalBytes;
  final double bytesPerSecond;
  final bool isTorrent;
  final int peers;
  final String? localPath;
  final String? errorMessage;

  double get progress {
    if (totalBytes <= 0) return 0;
    return (downloadedBytes / totalBytes).clamp(0.0, 1.0);
  }

  PackageDownloadState copyWith({
    PackageInstallStatus? status,
    int? downloadedBytes,
    int? totalBytes,
    double? bytesPerSecond,
    bool? isTorrent,
    int? peers,
    String? localPath,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PackageDownloadState(
      packageId: packageId,
      status: status ?? this.status,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      bytesPerSecond: bytesPerSecond ?? this.bytesPerSecond,
      isTorrent: isTorrent ?? this.isTorrent,
      peers: peers ?? this.peers,
      localPath: localPath ?? this.localPath,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Cihazda kurulu KASA paketlerinin depolama özeti.
class StorageSummary {
  const StorageSummary({
    required this.totalBytes,
    required this.installedCount,
    required this.bytesByType,
  });

  static const empty = StorageSummary(
    totalBytes: 0,
    installedCount: 0,
    bytesByType: {},
  );

  final int totalBytes;
  final int installedCount;
  final Map<KasaPackageType, int> bytesByType;
}
