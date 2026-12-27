import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/survival_guide_item.dart';

/// İndirilen Survival paketlerini (JSON) Drift veritabanına ve SQLite FTS5 indeksine aktarır.
class SurvivalRepository {
  const SurvivalRepository({required this.db});

  final AppDatabase db;

  static const _ftsSourceType = 'survival_guide';

  /// JSON formatındaki bir Survival rehber paketini içe aktarır ve FTS5'e indeksler.
  ///
  /// Beklenen JSON formatı:
  /// `{ "guides": [ { "slug": "...", "category": "...", "title": "...", "bodyMarkdown": "..." } ] }`
  Future<int> importPackFromJson(String jsonContent) async {
    final decoded = jsonDecode(jsonContent) as Map<String, dynamic>;
    final guides = decoded['guides'] as List<dynamic>? ?? const [];
    var imported = 0;

    for (final raw in guides) {
      final map = raw as Map<String, dynamic>;
      final slug = map['slug'] as String;
      final category = map['category'] as String;
      final title = map['title'] as String;
      final body = map['bodyMarkdown'] as String;

      await db.into(db.survivalGuides).insertOnConflictUpdate(
            SurvivalGuidesCompanion(
              slug: Value(slug),
              category: Value(category),
              title: Value(title),
              bodyMarkdown: Value(body),
              isBundled: const Value(false),
              updatedAt: Value(DateTime.now()),
            ),
          );

      await db.upsertSearchDocument(
        sourceType: _ftsSourceType,
        sourceId: slug,
        title: title,
        body: '$category\n$body',
      );
      imported++;
    }

    return imported;
  }

  /// `StoragePaths.survivalDir` içindeki tüm `.json` paketlerini tarayıp içe aktarır.
  Future<int> scanAndImportDirectory(Directory survivalDir) async {
    if (!await survivalDir.exists()) return 0;
    var total = 0;
    await for (final entity in survivalDir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          total += await importPackFromJson(content);
        } catch (_) {
          // Bozuk veya tamamlanmamış dosyayı atla.
        }
      }
    }
    return total;
  }

  Future<List<SurvivalGuideItem>> getAllGuides() async {
    final rows = await (db.select(db.survivalGuides)
          ..orderBy([(t) => OrderingTerm.asc(t.category), (t) => OrderingTerm.asc(t.title)]))
        .get();
    return rows.map(_mapRow).toList();
  }

  /// SQLite FTS5 kullanarak acil durum rehberlerinde tam metin araması yapar.
  Future<List<SurvivalGuideItem>> searchGuides(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getAllGuides();

    try {
      final ftsResults = await db.searchFullText(trimmed, limit: 50);
      final slugs = ftsResults
          .where((r) => r.sourceType == _ftsSourceType)
          .map((r) => r.sourceId)
          .toList();
      if (slugs.isEmpty) return const [];

      final rows = await (db.select(db.survivalGuides)
            ..where((t) => t.slug.isIn(slugs)))
          .get();
      final bySlug = {for (final r in rows) r.slug: _mapRow(r)};
      return slugs
          .where(bySlug.containsKey)
          .map((s) => bySlug[s]!)
          .toList();
    } catch (_) {
      // Özel FTS5 karakterleri girildiyse güvenli fallback arama.
      final all = await getAllGuides();
      final q = trimmed.toLowerCase();
      return all
          .where(
            (g) =>
                g.title.toLowerCase().contains(q) ||
                g.bodyMarkdown.toLowerCase().contains(q) ||
                g.category.toLowerCase().contains(q),
          )
          .toList();
    }
  }

  SurvivalGuideItem _mapRow(SurvivalGuide row) {
    return SurvivalGuideItem(
      id: row.id,
      slug: row.slug,
      category: row.category,
      title: row.title,
      bodyMarkdown: row.bodyMarkdown,
      checklistItems: SurvivalGuideItem.extractChecklist(row.bodyMarkdown),
    );
  }
}
