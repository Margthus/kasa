import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// KASA'nın büyük veri paketleri ve şifreli kasa dosyaları için merkezi dizin yönetimi.
class StoragePaths {
  const StoragePaths._({
    required this.rootDir,
    required this.modelsDir,
    required this.zimDir,
    required this.mapsDir,
    required this.vaultDir,
    required this.databaseDir,
  });

  final Directory rootDir;
  final Directory modelsDir;
  final Directory zimDir;
  final Directory mapsDir;
  final Directory vaultDir;
  final Directory databaseDir;

  static Future<StoragePaths> initialize() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final root = Directory(p.join(baseDir.path, 'kasa_data'));

    final models = Directory(p.join(root.path, 'models'));
    final zim = Directory(p.join(root.path, 'knowledge_zim'));
    final maps = Directory(p.join(root.path, 'maps'));
    final vault = Directory(p.join(root.path, 'vault'));
    final db = Directory(p.join(root.path, 'db'));

    for (final dir in [root, models, zim, maps, vault, db]) {
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    }

    return StoragePaths._(
      rootDir: root,
      modelsDir: models,
      zimDir: zim,
      mapsDir: maps,
      vaultDir: vault,
      databaseDir: db,
    );
  }
}
