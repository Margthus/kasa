import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/downloads/download_package.dart';
import '../../../core/storage/storage_paths.dart';
import '../domain/market_package.dart';
import '../domain/package_download_state.dart';

/// Kurulu paket kayıtlarını Drift veritabanında tutar ve disk kullanımını hesaplar.
class InstalledPackagesRepository {
  const InstalledPackagesRepository({
    required this.db,
    required this.storagePaths,
  });

  final AppDatabase db;
  final StoragePaths storagePaths;

  Future<List<InstalledPackage>> getAllInstalled() {
    return db.select(db.installedPackages).get();
  }

  Future<void> markInstalled({
    required MarketPackage package,
    required String localPath,
    required int actualSizeBytes,
  }) async {
    await db.into(db.installedPackages).insertOnConflictUpdate(
          InstalledPackagesCompanion(
            id: Value(package.id),
            name: Value(package.name),
            packageType: Value(package.type.name),
            version: Value(package.version),
            sizeBytes: Value(actualSizeBytes),
            sha256: Value(package.sha256),
            localPath: Value(localPath),
            status: const Value('installed'),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> removeInstalled(String packageId) async {
    final existing = await (db.select(db.installedPackages)
          ..where((t) => t.id.equals(packageId)))
        .getSingleOrNull();

    if (existing?.localPath != null) {
      final file = File(existing!.localPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }

    await (db.delete(db.installedPackages)
          ..where((t) => t.id.equals(packageId)))
        .go();
  }

  Future<StorageSummary> calculateStorageSummary() async {
    final installed = await getAllInstalled();
    final bytesByType = <KasaPackageType, int>{
      for (final type in KasaPackageType.values) type: 0,
    };

    var totalBytes = 0;
    var validCount = 0;

    for (final row in installed) {
      final type = KasaPackageType.values.firstWhere(
        (e) => e.name == row.packageType,
        orElse: () => KasaPackageType.survivalPack,
      );

      var size = row.sizeBytes;
      if (row.localPath != null && row.localPath!.startsWith('maplibre-region:')) {
        validCount++;
      } else if (row.localPath != null) {
        final file = File(row.localPath!);
        if (await file.exists()) {
          size = await file.length();
          validCount++;
        } else {
          continue;
        }
      }

      bytesByType[type] = (bytesByType[type] ?? 0) + size;
      totalBytes += size;
    }

    return StorageSummary(
      totalBytes: totalBytes,
      installedCount: validCount,
      bytesByType: bytesByType,
    );
  }
}
