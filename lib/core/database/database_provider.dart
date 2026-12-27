import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../security/vault_key_service.dart';
import '../storage/storage_paths.dart';
import 'app_database.dart';

final vaultKeyServiceProvider = Provider<VaultKeyService>((ref) {
  return VaultKeyService();
});

final storagePathsProvider = FutureProvider<StoragePaths>((ref) async {
  return StoragePaths.initialize();
});

final appDatabaseProvider = FutureProvider<AppDatabase>((ref) async {
  final paths = await ref.watch(storagePathsProvider.future);
  final keyService = ref.watch(vaultKeyServiceProvider);
  final key = await keyService.getOrCreateDatabaseKey();
  final dbFile = File(p.join(paths.databaseDir.path, 'kasa.db'));

  final db = AppDatabase.openEncrypted(
    dbFile: dbFile,
    encryptionKey: key,
  );
  ref.onDispose(db.close);
  return db;
});
