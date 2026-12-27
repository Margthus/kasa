import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/database_provider.dart';
import '../../../core/search/search_query_helper.dart';
import '../../../core/downloads/download_package.dart';
import '../../survival/presentation/survival_controller.dart';
import '../data/installed_packages_repository.dart';
import '../data/kiwix_opds_service.dart';
import '../data/maplibre_region_downloader.dart';
import '../data/package_catalog_repository.dart';
import '../data/resumable_download_service.dart';
import '../data/torrent_download_service.dart';
import '../data/world_maps_catalog_service.dart';
import '../domain/market_package.dart';
import '../domain/package_download_state.dart';

final packageCatalogRepositoryProvider = Provider<PackageCatalogRepository>(
  (ref) => PackageCatalogRepository(),
);

final kiwixOpdsServiceProvider = Provider<KiwixOpdsService>(
  (ref) => KiwixOpdsService(),
);

final worldMapsCatalogServiceProvider = Provider<WorldMapsCatalogService>(
  (ref) => WorldMapsCatalogService(),
);

final torrentDownloadServiceProvider = Provider<TorrentDownloadService>(
  (ref) => TorrentDownloadService(),
);

final mapLibreRegionDownloaderProvider = Provider<MapLibreRegionDownloader>(
  (ref) {
    final svc = MapLibreRegionDownloader();
    ref.onDispose(svc.dispose);
    return svc;
  },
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

enum PackageSortOrder {
  defaultOrder,
  sizeAsc,
  sizeDesc,
}

class SystemManagerState {
  const SystemManagerState({
    required this.catalog,
    this.availableLanguages = KiwixOpdsService.defaultLanguages,
    this.hasLiveLanguages = false,
    this.selectedCategory,
    this.selectedLanguageCode,
    this.sortOrder = PackageSortOrder.defaultOrder,
    this.searchQuery = '',
    this.downloads = const {},
    this.storageSummary = StorageSummary.empty,
    this.isSyncing = false,
    this.isFetchingKiwix = false,
    this.kiwixLiveCount = 0,
    this.kiwixError,
  });

  final List<MarketPackage> catalog;
  final List<KiwixLanguageOption> availableLanguages;
  final bool hasLiveLanguages;
  final KasaPackageType? selectedCategory;
  final String? selectedLanguageCode;
  final PackageSortOrder sortOrder;
  final String searchQuery;
  final Map<String, PackageDownloadState> downloads;
  final StorageSummary storageSummary;
  final bool isSyncing;
  final bool isFetchingKiwix;
  final int kiwixLiveCount;
  final String? kiwixError;

  List<MarketPackage> get filteredCatalog {
    final query = searchQuery.trim();
    bool matchesQuery(MarketPackage pkg) {
      if (query.isEmpty) return true;
      return SearchQueryHelper.matchesAllTokens(
        query,
        [pkg.name, pkg.description, pkg.languageCode, ...pkg.tags],
      );
    }

    var result = catalog.where((pkg) {
      if (selectedCategory != null && pkg.type != selectedCategory) {
        return false;
      }
      if (selectedLanguageCode != null &&
          !pkg.matchesLanguage(selectedLanguageCode!)) {
        return false;
      }
      return matchesQuery(pkg);
    }).toList();

    // Seçili dilde özel harita yoksa global haritaları yedek olarak göster;
    // Survival, Video ve Bilgi Arşivi her zaman seçili dile göre kesin filtrelenir.
    if (result.isEmpty &&
        selectedLanguageCode != null &&
        selectedLanguageCode != 'global' &&
        selectedCategory == KasaPackageType.offlineMap) {
      result = catalog.where((pkg) {
        return pkg.type == KasaPackageType.offlineMap &&
            pkg.languageCode == 'global' &&
            matchesQuery(pkg);
      }).toList();
    }

    switch (sortOrder) {
      case PackageSortOrder.sizeAsc:
        result.sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
      case PackageSortOrder.sizeDesc:
        result.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
      case PackageSortOrder.defaultOrder:
        break;
    }

    return result;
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
    List<KiwixLanguageOption>? availableLanguages,
    bool? hasLiveLanguages,
    KasaPackageType? selectedCategory,
    bool clearCategory = false,
    String? selectedLanguageCode,
    bool clearLanguage = false,
    PackageSortOrder? sortOrder,
    String? searchQuery,
    Map<String, PackageDownloadState>? downloads,
    StorageSummary? storageSummary,
    bool? isSyncing,
    bool? isFetchingKiwix,
    int? kiwixLiveCount,
    String? kiwixError,
    bool clearKiwixError = false,
  }) {
    return SystemManagerState(
      catalog: catalog ?? this.catalog,
      availableLanguages: availableLanguages ?? this.availableLanguages,
      hasLiveLanguages: hasLiveLanguages ?? this.hasLiveLanguages,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      selectedLanguageCode: clearLanguage
          ? null
          : (selectedLanguageCode ?? this.selectedLanguageCode),
      sortOrder: sortOrder ?? this.sortOrder,
      searchQuery: searchQuery ?? this.searchQuery,
      downloads: downloads ?? this.downloads,
      storageSummary: storageSummary ?? this.storageSummary,
      isSyncing: isSyncing ?? this.isSyncing,
      isFetchingKiwix: isFetchingKiwix ?? this.isFetchingKiwix,
      kiwixLiveCount: kiwixLiveCount ?? this.kiwixLiveCount,
      kiwixError: clearKiwixError ? null : (kiwixError ?? this.kiwixError),
    );
  }
}

class SystemManagerController extends Notifier<SystemManagerState> {
  StreamSubscription<TorrentProgressEvent>? _torrentSub;
  final Set<String> _syncedLanguageKeys = <String>{};
  final Set<String> _inFlightLanguageKeys = <String>{};
  bool _hasLoadedWorldMaps = false;

  @override
  SystemManagerState build() {
    final catalog =
        ref.read(packageCatalogRepositoryProvider).getBuiltInCatalog();
    final torrentService = ref.read(torrentDownloadServiceProvider);
    if (torrentService.isSupported) {
      _torrentSub?.cancel();
      _torrentSub = torrentService.events.listen(_handleTorrentEvent);
      ref.onDispose(() {
        _torrentSub?.cancel();
      });
    }
    Future.microtask(() async {
      await refreshInstalledAndStorage();
      await _autoSyncKiwixForKey('__all__');
    });
    return SystemManagerState(catalog: catalog);
  }

  Future<void> _autoSyncKiwixForKey(String langKey) async {
    if (_syncedLanguageKeys.contains(langKey) ||
        _inFlightLanguageKeys.contains(langKey)) {
      return;
    }
    await syncKiwixCatalog(
      silent: true,
      languageOverride: langKey == '__all__' ? null : langKey,
    );
  }

  Future<void> _handleTorrentEvent(TorrentProgressEvent event) async {
    if (event.id.isEmpty) return;
    final pkg = state.catalog.where((p) => p.id == event.id).firstOrNull;

    switch (event.status) {
      case 'downloading':
        _updatePackageState(
          event.id,
          (state.downloads[event.id] ??
                  PackageDownloadState(packageId: event.id))
              .copyWith(
            status: PackageInstallStatus.downloading,
            downloadedBytes: event.downloadedBytes,
            totalBytes:
                event.totalBytes > 0 ? event.totalBytes : (pkg?.sizeBytes ?? 0),
            bytesPerSecond: event.bytesPerSecond,
            isTorrent: true,
            peers: event.peers,
            clearError: true,
          ),
        );
      case 'paused':
        _updatePackageState(
          event.id,
          (state.downloads[event.id] ??
                  PackageDownloadState(packageId: event.id))
              .copyWith(
            status: PackageInstallStatus.paused,
            downloadedBytes: event.downloadedBytes,
            totalBytes:
                event.totalBytes > 0 ? event.totalBytes : (pkg?.sizeBytes ?? 0),
            bytesPerSecond: 0,
            isTorrent: true,
            clearError: true,
          ),
        );
      case 'cancelled':
        _updatePackageState(
          event.id,
          PackageDownloadState(
            packageId: event.id,
            status: PackageInstallStatus.available,
            totalBytes: pkg?.sizeBytes ?? 0,
          ),
        );
      case 'completed':
        final localPath = event.localPath;
        if (pkg != null && localPath != null) {
          final repo = await _getInstalledRepo();
          final file = File(localPath);
          final actualSize =
              await file.exists() ? await file.length() : event.totalBytes;
          await repo?.markInstalled(
            package: pkg,
            localPath: localPath,
            actualSizeBytes: actualSize,
          );
          _updatePackageState(
            event.id,
            PackageDownloadState(
              packageId: event.id,
              status: PackageInstallStatus.installed,
              downloadedBytes: actualSize,
              totalBytes: actualSize,
              isTorrent: true,
              localPath: localPath,
            ),
          );
          if (pkg.type == KasaPackageType.survivalPack) {
            ref.invalidate(survivalRepositoryProvider);
          }
          await refreshInstalledAndStorage();
        }
    }
  }

  void setCategory(KasaPackageType? category) {
    if (category == null) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategory: category);
    }
    if (_syncedLanguageKeys.isEmpty && _inFlightLanguageKeys.isEmpty) {
      unawaited(_autoSyncKiwixForKey(state.selectedLanguageCode ?? '__all__'));
    }
  }

  void setLanguageFilter(String? languageCode) {
    if (languageCode == null) {
      state = state.copyWith(clearLanguage: true);
    } else {
      state = state.copyWith(selectedLanguageCode: languageCode);
      if (languageCode != 'global') {
        unawaited(_autoSyncKiwixForKey(languageCode));
      }
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSortOrder(PackageSortOrder order) {
    state = state.copyWith(sortOrder: order);
  }

  /// Kiwix'in desteklediği tüm dilleri `/catalog/v2/languages` üzerinden çeker.
  Future<void> loadAllKiwixLanguages() async {
    if (state.hasLiveLanguages) return;
    try {
      final languages =
          await ref.read(kiwixOpdsServiceProvider).fetchSupportedLanguages();
      if (languages.isNotEmpty) {
        state = state.copyWith(
          availableLanguages: languages,
          hasLiveLanguages: true,
        );
      }
    } catch (_) {
      // Çevrimdışı durumda varsayılan dil listesi korunur.
    }
  }

  /// Resmi Kiwix OPDS v2 API'sinden (`library.kiwix.org/catalog/v2/entries`)
  /// canlı ZIM ve acil durum/tıp (Survival) arşivlerini çeker.
  /// Her dil için uygulama oturumu boyunca yalnızca bir kez otomatik çalışır.
  Future<void> syncKiwixCatalog({
    bool silent = false,
    String? languageOverride,
  }) async {
    final selectedLang = languageOverride ?? state.selectedLanguageCode;
    final syncKey = (selectedLang != null && selectedLang != 'global')
        ? selectedLang
        : '__all__';
    if (_inFlightLanguageKeys.contains(syncKey)) return;
    _inFlightLanguageKeys.add(syncKey);
    state = state.copyWith(isFetchingKiwix: true, clearKiwixError: true);

    try {
      final kiwix = ref.read(kiwixOpdsServiceProvider);
      final worldMaps = ref.read(worldMapsCatalogServiceProvider);
      if (!state.hasLiveLanguages) {
        await loadAllKiwixLanguages();
      }

      final List<String>? isoLanguages =
          (selectedLang != null && selectedLang != 'global')
              ? [selectedLang]
              : null;

      final shouldFetchWorldMaps = !_hasLoadedWorldMaps;

      final results = await Future.wait<List<MarketPackage>>([
        kiwix
            .fetchEntries(
              iso639_3Languages: isoLanguages,
              count: 40,
              targetType: KasaPackageType.knowledgeZim,
              preferredLanguageCode:
                  (selectedLang != null && selectedLang != 'global')
                      ? selectedLang
                      : null,
            )
            .catchError((_) => const <MarketPackage>[]),
        kiwix
            .fetchSurvivalEntries(
              iso639_3Languages: isoLanguages,
            )
            .catchError((_) => const <MarketPackage>[]),
        kiwix
            .fetchVideoEntries(
              iso639_3Languages: isoLanguages,
            )
            .catchError((_) => const <MarketPackage>[]),
        if (shouldFetchWorldMaps)
          worldMaps
              .fetchAllCountryMaps()
              .catchError((_) => const <MarketPackage>[]),
      ]);

      if (!ref.mounted) return;

      final worldMapEntries = shouldFetchWorldMaps && results.length > 3
          ? results[3]
          : const <MarketPackage>[];
      if (worldMapEntries.isNotEmpty) {
        _hasLoadedWorldMaps = true;
      }

      final fetched = <MarketPackage>[
        ...results[0],
        ...results[1],
        ...results[2],
        ...worldMapEntries,
      ];

      if (fetched.isEmpty) {
        state = state.copyWith(
          isFetchingKiwix: _inFlightLanguageKeys.length > 1,
        );
        return;
      }

      _syncedLanguageKeys.add(syncKey);

      // Mevcut katalog + yeni canlı girdileri tekilleştirerek birleştir.
      // Belirli bir dil istendiyse çok dilli ZIM'lerin dil eşleşmesini güncelle.
      final byId = <String, MarketPackage>{
        for (final pkg in state.catalog) pkg.id: pkg,
      };
      for (final pkg in fetched) {
        if (selectedLang != null && selectedLang != 'global') {
          byId[pkg.id] = pkg;
        } else {
          byId.putIfAbsent(pkg.id, () => pkg);
        }
      }

      state = state.copyWith(
        catalog: byId.values.toList(),
        kiwixLiveCount: state.kiwixLiveCount + fetched.length,
        isFetchingKiwix: _inFlightLanguageKeys.length > 1,
      );
      await refreshInstalledAndStorage();
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isFetchingKiwix: _inFlightLanguageKeys.length > 1,
        kiwixError: silent
            ? null
            : 'Kiwix canlı kataloğuna ulaşılamadı (çevrimdışı katalog aktif).',
      );
    } finally {
      _inFlightLanguageKeys.remove(syncKey);
      if (ref.mounted && _inFlightLanguageKeys.isEmpty && state.isFetchingKiwix) {
        state = state.copyWith(isFetchingKiwix: false);
      }
    }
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
        final isMapRegion =
            row.localPath != null && row.localPath!.startsWith('maplibre-region:');
        final exists = isMapRegion ||
            (row.localPath != null && await File(row.localPath!).exists());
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

    final current = state.stateFor(pkg);
    final torrentService = ref.read(torrentDownloadServiceProvider);

    // Eğer bu paket zaten Torrent ile duraklatılmışsa doğrudan native resume yap.
    if (current.isTorrent &&
        current.status == PackageInstallStatus.paused &&
        torrentService.isSupported) {
      await torrentService.resumeTorrent(pkg.id);
      _updatePackageState(
        pkg.id,
        current.copyWith(
          status: PackageInstallStatus.downloading,
          clearError: true,
        ),
      );
      return;
    }

    final targetDir = repo.storagePaths.directoryFor(pkg.type);
    final destination = File(p.join(targetDir.path, pkg.fileName));

    _updatePackageState(
      pkg.id,
      current.copyWith(
        status: PackageInstallStatus.downloading,
        clearError: true,
      ),
    );

    final parsedUri = Uri.parse(pkg.downloadUrl);

    // MapLibre çevrimdışı harita bölgesi (`kasa-map://bounds?...`)
    if (parsedUri.scheme == 'kasa-map') {
      final mapDownloader = ref.read(mapLibreRegionDownloaderProvider);
      try {
        final result = await mapDownloader.downloadRegion(
          packageId: pkg.id,
          packageName: pkg.name,
          regionUri: parsedUri,
          onProgress: (downloadedBytes, progress) {
            final estimatedTotal = progress > 0.02
                ? (downloadedBytes / progress).round()
                : pkg.sizeBytes;
            _updatePackageState(
              pkg.id,
              state.stateFor(pkg).copyWith(
                    status: PackageInstallStatus.downloading,
                    downloadedBytes: downloadedBytes,
                    totalBytes: estimatedTotal > 0 ? estimatedTotal : pkg.sizeBytes,
                    clearError: true,
                  ),
            );
          },
        );

        final regionMarker = 'maplibre-region:${result.regionId}';
        await repo.markInstalled(
          package: pkg,
          localPath: regionMarker,
          actualSizeBytes: result.completedBytes,
        );
        _updatePackageState(
          pkg.id,
          PackageDownloadState(
            packageId: pkg.id,
            status: PackageInstallStatus.installed,
            downloadedBytes: result.completedBytes,
            totalBytes: result.completedBytes,
            localPath: regionMarker,
          ),
        );
        await refreshInstalledAndStorage();
      } catch (e) {
        _updatePackageState(
          pkg.id,
          state.stateFor(pkg).copyWith(
                status: PackageInstallStatus.failed,
                errorMessage: e.toString(),
              ),
        );
      }
      return;
    }

    // Android'de Kiwix ZIM paketleri (Bilgi Arşivi, Video ve Survival) için önce resmi `.zim.torrent` + `libtorrent4j` dene.
    if (torrentService.isSupported &&
        (pkg.type == KasaPackageType.knowledgeZim ||
            pkg.type == KasaPackageType.videoArchive ||
            pkg.type == KasaPackageType.survivalPack) &&
        parsedUri.host.contains('kiwix.org')) {
      try {
        final torrentFile = await torrentService.fetchKiwixTorrentFile(
          packageId: pkg.id,
          packageUri: parsedUri,
          saveDir: targetDir,
        );
        if (torrentFile != null) {
          // .meta4 içindeki doğrudan hızlı mirror'ları (redirect olmadan) WebSeed olarak ekle.
          var directUrlSeeds = <String>[];
          try {
            final meta4Uri = pkg.downloadUrl.endsWith('.meta4')
                ? parsedUri
                : Uri.parse('${pkg.downloadUrl}.meta4');
            final resolved = await ref
                .read(kiwixOpdsServiceProvider)
                .resolveMetalink(meta4Uri);
            directUrlSeeds =
                resolved.mirrorUrls.map((u) => u.toString()).toList();
          } catch (_) {
            // Metalink alınamazsa .torrent içindeki varsayılan WebSeed'ler kullanılır.
          }

          _updatePackageState(
            pkg.id,
            state.stateFor(pkg).copyWith(
                  status: PackageInstallStatus.downloading,
                  isTorrent: true,
                  clearError: true,
                ),
          );
          await torrentService.startTorrent(
            id: pkg.id,
            torrentFile: torrentFile,
            saveDir: targetDir,
            urlSeeds: directUrlSeeds,
          );
          return;
        }
      } catch (_) {
        // Torrent başlatılamazsa sessizce 4x Multi-Mirror HTTP fallback'e geç.
      }
    }

    final downloader = ref.read(resumableDownloadServiceProvider);

    try {
      var targetUri = parsedUri;
      var mirrorUrls = <Uri>[];
      var expectedSha256 = pkg.sha256;

      // Kiwix `.meta4` veya `.zim` (kiwix.org) bağlantılarından tüm aynaları ve SHA-256'yı çöz.
      final Uri? meta4Uri;
      if (pkg.downloadUrl.endsWith('.meta4')) {
        meta4Uri = targetUri;
      } else if (targetUri.host.contains('kiwix.org') &&
          pkg.downloadUrl.endsWith('.zim')) {
        meta4Uri = Uri.parse('${pkg.downloadUrl}.meta4');
      } else {
        meta4Uri = null;
      }

      if (meta4Uri != null) {
        final resolved =
            await ref.read(kiwixOpdsServiceProvider).resolveMetalink(meta4Uri);
        targetUri = resolved.directUrl;
        mirrorUrls = resolved.mirrorUrls;
        if (resolved.sha256.isNotEmpty) {
          expectedSha256 = resolved.sha256;
        }
      }

      final downloadedFile = await downloader.downloadWithResume(
        id: pkg.id,
        url: targetUri,
        mirrorUrls: mirrorUrls,
        destinationFile: destination,
        expectedSha256: expectedSha256,
        onProgress: (downloaded, total, bytesPerSecond) {
          _updatePackageState(
            pkg.id,
            state.stateFor(pkg).copyWith(
                  status: PackageInstallStatus.downloading,
                  downloadedBytes: downloaded,
                  totalBytes: total > 0 ? total : pkg.sizeBytes,
                  bytesPerSecond: bytesPerSecond,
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
      if (pkg.type == KasaPackageType.survivalPack) {
        ref.invalidate(survivalRepositoryProvider);
      }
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
    final dl = state.downloads[packageId];
    if (dl?.isTorrent == true) {
      ref.read(torrentDownloadServiceProvider).pauseTorrent(packageId);
      return;
    }
    ref.read(resumableDownloadServiceProvider).pause(packageId);
  }

  Future<void> cancelDownload(MarketPackage pkg) async {
    if (pkg.downloadUrl.startsWith('kasa-map://')) {
      await ref.read(mapLibreRegionDownloaderProvider).cancel(pkg.id);
      _updatePackageState(
        pkg.id,
        PackageDownloadState(
          packageId: pkg.id,
          status: PackageInstallStatus.available,
          totalBytes: pkg.sizeBytes,
        ),
      );
      return;
    }

    final dl = state.downloads[pkg.id];
    if (dl?.isTorrent == true) {
      await ref.read(torrentDownloadServiceProvider).cancelTorrent(pkg.id);
      return;
    }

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

    final localPath = state.downloads[pkg.id]?.localPath;
    if (localPath != null && localPath.startsWith('maplibre-region:')) {
      final regionId =
          int.tryParse(localPath.substring('maplibre-region:'.length));
      if (regionId != null) {
        await ref.read(mapLibreRegionDownloaderProvider).deleteRegion(regionId);
      }
    }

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
