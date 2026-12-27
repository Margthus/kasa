import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../downloads/download_package.dart';

/// KASA'nın büyük veri paketleri ve şifreli kasa dosyaları için merkezi dizin yönetimi.
class StoragePaths {
  const StoragePaths._({
    required this.rootDir,
    required this.modelsDir,
    required this.zimDir,
    required this.mapsDir,
    required this.survivalDir,
    required this.vaultDir,
    required this.databaseDir,
  });

  final Directory rootDir;
  final Directory modelsDir;
  final Directory zimDir;
  final Directory mapsDir;
  final Directory survivalDir;
  final Directory vaultDir;
  final Directory databaseDir;

  Directory directoryFor(KasaPackageType type) {
    return switch (type) {
      KasaPackageType.aiModel => modelsDir,
      KasaPackageType.knowledgeZim => zimDir,
      KasaPackageType.videoArchive => zimDir,
      KasaPackageType.offlineMap => mapsDir,
      KasaPackageType.survivalPack => survivalDir,
    };
  }

  static Future<StoragePaths> initialize({Directory? customRoot}) async {
    final root = customRoot ??
        Directory(
          p.join((await getApplicationDocumentsDirectory()).path, 'kasa_data'),
        );

    final models = Directory(p.join(root.path, 'models'));
    final zim = Directory(p.join(root.path, 'knowledge_zim'));
    final maps = Directory(p.join(root.path, 'maps'));
    final survival = Directory(p.join(root.path, 'survival'));
    final vault = Directory(p.join(root.path, 'vault'));
    final db = Directory(p.join(root.path, 'db'));

    for (final dir in [root, models, zim, maps, survival, vault, db]) {
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    }

    return StoragePaths._(
      rootDir: root,
      modelsDir: models,
      zimDir: zim,
      mapsDir: maps,
      survivalDir: survival,
      vaultDir: vault,
      databaseDir: db,
    );
  }
}
