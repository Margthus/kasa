import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/search/search_query_helper.dart';
import '../domain/knowledge_item.dart';
import 'zim_header_parser.dart';

/// Knowledge Base içindeki `.zim` (Kiwix) ve `.pdf` dosyalarını yönetir,
/// FTS5 arama indeksini güncel tutar.
class KnowledgeRepository {
  const KnowledgeRepository({
    required this.db,
    required this.knowledgeDir,
  });

  final AppDatabase db;
  final Directory knowledgeDir;

  static const _ftsSourceType = 'knowledge_doc';

  Future<List<KnowledgeItem>> listAllItems() async {
    if (!await knowledgeDir.exists()) return const [];
    final items = <KnowledgeItem>[];

    await for (final entity in knowledgeDir.list()) {
      if (entity is! File) continue;
      final lower = entity.path.toLowerCase();
      if (!lower.endsWith('.zim') && !lower.endsWith('.pdf')) continue;

      final stat = await entity.stat();
      final baseName = p.basename(entity.path);
      final title = p.basenameWithoutExtension(entity.path).replaceAll('_', ' ');

      if (lower.endsWith('.zim')) {
        final header = await ZimHeaderParser.parseFile(entity);
        items.add(
          KnowledgeItem(
            id: baseName,
            title: title,
            filePath: entity.path,
            type: KnowledgeItemType.zim,
            sizeBytes: stat.size,
            articleCount: header?.articleCount,
            zimVersion: header?.versionString,
          ),
        );
      } else {
        items.add(
          KnowledgeItem(
            id: baseName,
            title: title,
            filePath: entity.path,
            type: KnowledgeItemType.pdf,
            sizeBytes: stat.size,
          ),
        );
      }

      await db.upsertSearchDocument(
        sourceType: _ftsSourceType,
        sourceId: baseName,
        title: title,
        body: '$baseName ${lower.endsWith('.zim') ? 'zim kiwix' : 'pdf dokuman'}',
      );
    }

    items.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return items;
  }

  /// Kullanıcının cihazdan seçtiği bir PDF veya ZIM dosyasını Knowledge Base dizinine kopyalar.
  Future<KnowledgeItem> importLocalFile(File sourceFile) async {
    await knowledgeDir.create(recursive: true);
    final fileName = p.basename(sourceFile.path);
    final dest = File(p.join(knowledgeDir.path, fileName));
    if (sourceFile.path != dest.path) {
      await sourceFile.copy(dest.path);
    }

    final items = await listAllItems();
    return items.firstWhere((e) => e.id == fileName);
  }

  /// SQLite FTS5 + kısmi Türkçe arama ile Knowledge Base öğelerinde arama yapar.
  Future<List<KnowledgeItem>> searchItems(String query) async {
    final trimmed = query.trim();
    final all = await listAllItems();
    if (trimmed.isEmpty) return all;

    final hitIds = <String>{};
    try {
      final hits = await db.searchFullText(trimmed, limit: 50);
      hitIds.addAll(
        hits.where((h) => h.sourceType == _ftsSourceType).map((h) => h.sourceId),
      );
    } catch (_) {
      // Kısmi eşleştirme ile devam edilir.
    }

    return all
        .where(
          (item) =>
              hitIds.contains(item.id) ||
              SearchQueryHelper.matchesAllTokens(
                trimmed,
                [item.title, item.id],
              ),
        )
        .toList();
  }

  Future<void> deleteItem(KnowledgeItem item) async {
    final file = File(item.filePath);
    if (await file.exists()) {
      await file.delete();
    }
    await db.customStatement(
      'DELETE FROM kasa_search_fts WHERE source_type = ? AND source_id = ?',
      [_ftsSourceType, item.id],
    );
  }
}
