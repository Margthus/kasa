import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/search/search_query_helper.dart';
import '../../../core/security/vault_file_crypto.dart';

/// Personal Vault notları (Drift + FTS5) ve AES-256-GCM şifreli dosya deposu.
class VaultRepository {
  VaultRepository({
    required this.db,
    required this.vaultDir,
    required this.masterKeyBase64,
    VaultFileCryptoService? fileCrypto,
  }) : _fileCrypto = fileCrypto ?? VaultFileCryptoService();

  final AppDatabase db;
  final Directory vaultDir;
  final String masterKeyBase64;
  final VaultFileCryptoService _fileCrypto;

  static const _ftsSourceType = 'vault_note';
  static const encryptedExtension = '.kasaenc';

  Future<List<VaultNote>> getAllNotes() {
    return (db.select(db.vaultNotes)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<int> createNote({
    required String title,
    required String content,
    String tags = '',
  }) async {
    final now = DateTime.now();
    final id = await db.into(db.vaultNotes).insert(
          VaultNotesCompanion.insert(
            title: title.trim(),
            content: content.trim(),
            tags: Value(tags.trim()),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    await db.upsertSearchDocument(
      sourceType: _ftsSourceType,
      sourceId: '$id',
      title: title.trim(),
      body: '$tags\n$content',
    );
    return id;
  }

  Future<void> updateNote({
    required int id,
    required String title,
    required String content,
    String tags = '',
  }) async {
    await (db.update(db.vaultNotes)..where((t) => t.id.equals(id))).write(
      VaultNotesCompanion(
        title: Value(title.trim()),
        content: Value(content.trim()),
        tags: Value(tags.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );

    await db.upsertSearchDocument(
      sourceType: _ftsSourceType,
      sourceId: '$id',
      title: title.trim(),
      body: '$tags\n$content',
    );
  }

  Future<void> deleteNote(int id) async {
    await (db.delete(db.vaultNotes)..where((t) => t.id.equals(id))).go();
    await db.customStatement(
      'DELETE FROM kasa_search_fts WHERE source_type = ? AND source_id = ?',
      [_ftsSourceType, '$id'],
    );
  }

  Future<List<VaultNote>> searchNotes(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getAllNotes();

    final orderedIds = <int>[];
    try {
      final fts = await db.searchFullText(trimmed, limit: 50);
      orderedIds.addAll(
        fts
            .where((r) => r.sourceType == _ftsSourceType)
            .map((r) => int.tryParse(r.sourceId))
            .whereType<int>(),
      );
    } catch (_) {
      // Aşağıdaki kısmi arama devreye girer.
    }

    final all = await getAllNotes();
    final byId = {for (final n in all) n.id: n};
    final result = <VaultNote>[];
    final seen = <int>{};

    for (final id in orderedIds) {
      final note = byId[id];
      if (note != null && seen.add(id)) {
        result.add(note);
      }
    }

    for (final n in all) {
      if (seen.contains(n.id)) continue;
      if (SearchQueryHelper.matchesAllTokens(
        trimmed,
        [n.title, n.content, n.tags],
      )) {
        seen.add(n.id);
        result.add(n);
      }
    }

    return result;
  }

  /// Verilen ham dosyayı AES-256-GCM ile şifreleyip `.kasaenc` olarak kasaya yazar.
  Future<File> saveEncryptedFile({
    required String fileName,
    required Uint8List plainBytes,
  }) async {
    final safeName = p.basename(fileName);
    final dest = File(p.join(vaultDir.path, '$safeName$encryptedExtension'));
    return _fileCrypto.encryptToFile(
      plainBytes: plainBytes,
      destinationFile: dest,
      base64MasterKey: masterKeyBase64,
    );
  }

  /// Şifreli `.kasaenc` dosyasını AES-256-GCM ile doğrular ve çözer.
  Future<Uint8List> readDecryptedFile(File encryptedFile) {
    return _fileCrypto.decryptFromFile(
      encryptedFile: encryptedFile,
      base64MasterKey: masterKeyBase64,
    );
  }

  Future<List<File>> listEncryptedFiles() async {
    if (!await vaultDir.exists()) return const [];
    final files = <File>[];
    await for (final entity in vaultDir.list()) {
      if (entity is File && entity.path.endsWith(encryptedExtension)) {
        files.add(entity);
      }
    }
    return files;
  }

  Future<void> deleteEncryptedFile(File encryptedFile) async {
    if (await encryptedFile.exists()) {
      await encryptedFile.delete();
    }
  }
}
