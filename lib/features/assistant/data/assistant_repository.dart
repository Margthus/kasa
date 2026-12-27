import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../domain/local_model_info.dart';

/// Yerel GGUF model dosyalarını (`StoragePaths.modelsDir`) ve şifreli sohbet
/// geçmişini (`ChatMessages` tablosu) yönetir.
class AssistantRepository {
  const AssistantRepository({
    required this.db,
    required this.modelsDir,
  });

  final AppDatabase db;
  final Directory modelsDir;

  Future<List<LocalModelInfo>> listInstalledModels() async {
    if (!await modelsDir.exists()) return const [];
    final models = <LocalModelInfo>[];

    await for (final entity in modelsDir.list()) {
      if (entity is! File) continue;
      if (!entity.path.toLowerCase().endsWith('.gguf')) continue;

      final stat = await entity.stat();
      final base = p.basename(entity.path);
      models.add(
        LocalModelInfo(
          id: base,
          name: p.basenameWithoutExtension(entity.path),
          filePath: entity.path,
          sizeBytes: stat.size,
        ),
      );
    }

    models.sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
    return models;
  }

  Future<LocalModelInfo> importLocalGguf(File sourceFile) async {
    await modelsDir.create(recursive: true);
    final fileName = p.basename(sourceFile.path);
    final dest = File(p.join(modelsDir.path, fileName));
    if (sourceFile.path != dest.path) {
      await sourceFile.copy(dest.path);
    }
    final all = await listInstalledModels();
    return all.firstWhere((m) => m.id == fileName);
  }

  Future<List<AssistantMessage>> getMessages() async {
    final rows = await (db.select(db.chatMessages)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    return rows
        .map(
          (r) => AssistantMessage(
            id: r.id,
            role: r.role,
            content: r.content,
            modelName: r.modelName,
            createdAt: r.createdAt,
          ),
        )
        .toList();
  }

  Future<int> saveMessage({
    required String role,
    required String content,
    required String modelName,
  }) {
    return db.into(db.chatMessages).insert(
          ChatMessagesCompanion.insert(
            role: role,
            content: content,
            modelName: Value(modelName),
            createdAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> clearHistory() {
    return db.delete(db.chatMessages).go();
  }
}
