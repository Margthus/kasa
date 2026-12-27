import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/search/search_query_helper.dart';
import '../domain/survival_guide_item.dart';

/// İndirilen Survival paketlerini (JSON) Drift veritabanına ve SQLite FTS5 indeksine aktarır.
class SurvivalRepository {
  const SurvivalRepository({required this.db});

  final AppDatabase db;

  static const _ftsSourceType = 'survival_guide';

  static const _legacyPackIds = <String>[
    'survival-core-tr',
    'survival-wilderness-tr',
    'survival-core-en',
  ];

  static const _legacySlugs = <String>[
    'deprem-ani-ve-sonrasi',
    'ciddi-kanama-kontrolu',
    'su-aritma-yontemleri',
    'hipotermi-ve-barinma',
    'acil-haberlesme-ve-sos',
    'dogada-yon-bulma',
    'guvenli-ates-yakma',
    'earthquake-protocol-en',
    'bleeding-control-en',
    'water-purification-en',
  ];

  /// Eski sürümlerde indirilen yerleşik JSON Survival paketlerini diskten,
  /// SQLite `survival_guides`, `installed_packages` ve FTS5 indeksinden tamamen siler.
  Future<void> purgeLegacyPacks(Directory survivalDir) async {
    if (await survivalDir.exists()) {
      for (final id in _legacyPackIds) {
        final file = File(p.join(survivalDir.path, '$id.json'));
        if (await file.exists()) {
          try {
            await file.delete();
          } catch (_) {}
        }
      }
    }

    await (db.delete(db.survivalGuides)
          ..where((t) => t.slug.isIn(_legacySlugs)))
        .go();

    await (db.delete(db.installedPackages)
          ..where((t) => t.id.isIn(_legacyPackIds)))
        .go();

    for (final slug in _legacySlugs) {
      await db.customStatement(
        'DELETE FROM kasa_search_fts WHERE source_type = ? AND source_id = ?',
        [_ftsSourceType, slug],
      );
    }
  }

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

  /// SQLite FTS5 + kısmi Türkçe arama kullanarak acil durum rehberlerinde arama yapar.
  Future<List<SurvivalGuideItem>> searchGuides(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getAllGuides();

    final orderedSlugs = <String>[];
    try {
      final ftsResults = await db.searchFullText(trimmed, limit: 50);
      orderedSlugs.addAll(
        ftsResults
            .where((r) => r.sourceType == _ftsSourceType)
            .map((r) => r.sourceId),
      );
    } catch (_) {
      // Aşağıdaki kısmi arama devreye girer.
    }

    final all = await getAllGuides();
    final bySlug = {for (final g in all) g.slug: g};
    final result = <SurvivalGuideItem>[];
    final seen = <String>{};

    for (final slug in orderedSlugs) {
      final guide = bySlug[slug];
      if (guide != null && seen.add(slug)) {
        result.add(guide);
      }
    }

    for (final g in all) {
      if (seen.contains(g.slug)) continue;
      if (SearchQueryHelper.matchesAllTokens(
        trimmed,
        [g.title, g.bodyMarkdown, g.category],
      )) {
        seen.add(g.slug);
        result.add(g);
      }
    }

    return result;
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
