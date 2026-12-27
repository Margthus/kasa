import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/database_provider.dart';
import '../../../core/downloads/download_package.dart';
import '../data/installed_packages_repository.dart';
import '../data/package_catalog_repository.dart';
import '../data/resumable_download_service.dart';
import '../domain/market_package.dart';
import '../domain/package_download_state.dart';

final packageCatalogRepositoryProvider = Provider<PackageCatalogRepository>(
  (ref) => PackageCatalogRepository(),
);

final installedPackagesRepositoryProvider =
    FutureProvider<InstalledPackagesRepository?>((ref) async {
  try {
    final db = await ref.watch(appDatabaseProvider.future);
    final paths = await ref.watch(storagePathsProvider.future);
    return InstalledPackagesRepository(db: db, storagePaths: paths);
  } catch (_) {
    return null;
  }
});

final resumableDownloadServiceProvider = Provider<ResumableDownloadService>(
  (ref) {
    final service = ResumableDownloadService();
    ref.onDispose(service.dispose);
    return service;
  },
);

class SystemManagerState {
  const SystemManagerState({
    required this.catalog,
    this.selectedCategory,
    this.selectedLanguageCode,
    this.searchQuery = '',
    this.downloads = const {},
    this.storageSummary = StorageSummary.empty,
    this.isSyncing = false,
  });

  final List<MarketPackage> catalog;
  final KasaPackageType? selectedCategory;
  final String? selectedLanguageCode;
  final String searchQuery;
  final Map<String, PackageDownloadState> downloads;
  final StorageSummary storageSummary;
  final bool isSyncing;

  List<MarketPackage> get filteredCatalog {
    final query = searchQuery.trim().toLowerCase();
    return catalog.where((pkg) {
      if (selectedCategory != null && pkg.type != selectedCategory) {
        return false;
      }
      if (selectedLanguageCode != null &&
          pkg.languageCode != selectedLanguageCode) {
        return false;
      }
      if (query.isEmpty) return true;
      return pkg.name.toLowerCase().contains(query) ||
          pkg.description.toLowerCase().contains(query) ||
          pkg.languageCode.toLowerCase().contains(query) ||
          pkg.tags.any((t) => t.toLowerCase().contains(query));
    }).toList();
  }

  PackageDownloadState stateFor(MarketPackage pkg) {
    return downloads[pkg.id] ??
        PackageDownloadState(
          packageId: pkg.id,
          totalBytes: pkg.sizeBytes,
        );
  }

  SystemManagerState copyWith({
    List<MarketPackage>? catalog,
    KasaPackageType? selectedCategory,
    bool clearCategory = false,
    String? selectedLanguageCode,
    bool clearLanguage = false,
    String? searchQuery,
    Map<String, PackageDownloadState>? downloads,
    StorageSummary? storageSummary,
    bool? isSyncing,
  }) {
    return SystemManagerState(
      catalog: catalog ?? this.catalog,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      selectedLanguageCode: clearLanguage
          ? null
          : (selectedLanguageCode ?? this.selectedLanguageCode),
      searchQuery: searchQuery ?? this.searchQuery,
      downloads: downloads ?? this.downloads,
      storageSummary: storageSummary ?? this.storageSummary,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}

class SystemManagerController extends Notifier<SystemManagerState> {
  @override
  SystemManagerState build() {
    final catalog =
        ref.read(packageCatalogRepositoryProvider).getBuiltInCatalog();
    Future.microtask(refreshInstalledAndStorage);
    return SystemManagerState(catalog: catalog);
  }

  void setCategory(KasaPackageType? category) {
    if (category == null) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategory: category);
    }
  }

  void setLanguageFilter(String? languageCode) {
    if (languageCode == null) {
      state = state.copyWith(clearLanguage: true);
    } else {
      state = state.copyWith(selectedLanguageCode: languageCode);
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<void> refreshInstalledAndStorage() async {
    state = state.copyWith(isSyncing: true);
    try {
      final repo = await _getInstalledRepo();
      if (repo == null) {
        state = state.copyWith(isSyncing: false);
        return;
      }

      final installedRows = await repo.getAllInstalled();
      final summary = await repo.calculateStorageSummary();
      final updatedDownloads =
          Map<String, PackageDownloadState>.from(state.downloads);

      for (final row in installedRows) {
        final exists =
            row.localPath != null && await File(row.localPath!).exists();
        if (exists) {
          updatedDownloads[row.id] = PackageDownloadState(
            packageId: row.id,
            status: PackageInstallStatus.installed,
            downloadedBytes: row.sizeBytes,
            totalBytes: row.sizeBytes,
            localPath: row.localPath,
          );
        }
      }

      // Yarım kalmış .part dosyalarını "paused" olarak işaretle.
      for (final pkg in state.catalog) {
        if (updatedDownloads[pkg.id]?.status ==
            PackageInstallStatus.installed) {
          continue;
        }
        final targetDir = repo.storagePaths.directoryFor(pkg.type);
        final partFile = File(p.join(targetDir.path, '${pkg.fileName}.part'));
        if (await partFile.exists()) {
          final partialBytes = await partFile.length();
          if (partialBytes > 0) {
            updatedDownloads[pkg.id] = PackageDownloadState(
              packageId: pkg.id,
              status: PackageInstallStatus.paused,
              downloadedBytes: partialBytes,
              totalBytes: pkg.sizeBytes,
            );
          }
        }
      }

      state = state.copyWith(
        downloads: updatedDownloads,
        storageSummary: summary,
        isSyncing: false,
      );
    } catch (_) {
      state = state.copyWith(isSyncing: false);
    }
  }

  Future<void> startOrResumeDownload(MarketPackage pkg) async {
    final repo = await _getInstalledRepo();
    if (repo == null) return;

    final downloader = ref.read(resumableDownloadServiceProvider);
    final destination = File(
      p.join(repo.storagePaths.directoryFor(pkg.type).path, pkg.fileName),
    );

    _updatePackageState(
      pkg.id,
      state.stateFor(pkg).copyWith(
            status: PackageInstallStatus.downloading,
            clearError: true,
          ),
    );

    try {
      final downloadedFile = await downloader.downloadWithResume(
        id: pkg.id,
        url: Uri.parse(pkg.downloadUrl),
        destinationFile: destination,
        expectedSha256: pkg.sha256,
        onProgress: (downloaded, total) {
          _updatePackageState(
            pkg.id,
            state.stateFor(pkg).copyWith(
                  status: PackageInstallStatus.downloading,
                  downloadedBytes: downloaded,
                  totalBytes: total > 0 ? total : pkg.sizeBytes,
                ),
          );
        },
        onVerifying: () {
          _updatePackageState(
            pkg.id,
            state.stateFor(pkg).copyWith(
                  status: PackageInstallStatus.verifying,
                ),
          );
        },
      );

      final actualSize = await downloadedFile.length();
      await repo.markInstalled(
        package: pkg,
        localPath: downloadedFile.path,
        actualSizeBytes: actualSize,
      );

      _updatePackageState(
        pkg.id,
        PackageDownloadState(
          packageId: pkg.id,
          status: PackageInstallStatus.installed,
          downloadedBytes: actualSize,
          totalBytes: actualSize,
          localPath: downloadedFile.path,
        ),
      );
      await refreshInstalledAndStorage();
    } on DownloadPausedException {
      _updatePackageState(
        pkg.id,
        state.stateFor(pkg).copyWith(
              status: PackageInstallStatus.paused,
              clearError: true,
            ),
      );
    } on DownloadCancelledException {
      _updatePackageState(
        pkg.id,
        PackageDownloadState(
          packageId: pkg.id,
          status: PackageInstallStatus.available,
          totalBytes: pkg.sizeBytes,
        ),
      );
    } catch (e) {
      _updatePackageState(
        pkg.id,
        state.stateFor(pkg).copyWith(
              status: PackageInstallStatus.failed,
              errorMessage: e.toString(),
            ),
      );
    }
  }

  void pauseDownload(String packageId) {
    ref.read(resumableDownloadServiceProvider).pause(packageId);
  }

  Future<void> cancelDownload(MarketPackage pkg) async {
    final repo = await _getInstalledRepo();
    if (repo == null) return;

    final destination = File(
      p.join(repo.storagePaths.directoryFor(pkg.type).path, pkg.fileName),
    );
    await ref.read(resumableDownloadServiceProvider).cancel(pkg.id, destination);

    _updatePackageState(
      pkg.id,
      PackageDownloadState(
        packageId: pkg.id,
        status: PackageInstallStatus.available,
        totalBytes: pkg.sizeBytes,
      ),
    );
  }

  Future<void> deletePackage(MarketPackage pkg) async {
    final repo = await _getInstalledRepo();
    if (repo == null) return;

    await repo.removeInstalled(pkg.id);
    _updatePackageState(
      pkg.id,
      PackageDownloadState(
        packageId: pkg.id,
        status: PackageInstallStatus.available,
        totalBytes: pkg.sizeBytes,
      ),
    );
    await refreshInstalledAndStorage();
  }

  void _updatePackageState(String id, PackageDownloadState newState) {
    final next = Map<String, PackageDownloadState>.from(state.downloads);
    next[id] = newState;
    state = state.copyWith(downloads: next);
  }

  Future<InstalledPackagesRepository?> _getInstalledRepo() async {
    try {
      return await ref.read(installedPackagesRepositoryProvider.future);
    } catch (_) {
      return null;
    }
  }
}

final systemManagerControllerProvider =
    NotifierProvider<SystemManagerController, SystemManagerState>(
  SystemManagerController.new,
);
