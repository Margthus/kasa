import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../search/search_query_helper.dart';

part 'app_database.g.dart';

class InstalledPackages extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get packageType => text()();
  TextColumn get version => text()();
  IntColumn get sizeBytes => integer()();
  TextColumn get sha256 => text()();
  TextColumn get localPath => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('available'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class VaultNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get content => text()();
  TextColumn get tags => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class SurvivalGuides extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get slug => text().unique()();
  TextColumn get category => text()();
  TextColumn get title => text()();
  TextColumn get bodyMarkdown => text()();
  BoolColumn get isBundled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class MapWaypoints extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get category => text().withDefault(const Constant('Genel'))();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class ChatMessages extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get role => text()(); // user | assistant | system
  TextColumn get content => text()();
  TextColumn get modelName => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// FTS5 arama sonucu modeli.
class FtsSearchResult {
  const FtsSearchResult({
    required this.sourceType,
    required this.sourceId,
    required this.title,
    required this.snippet,
  });

  final String sourceType;
  final String sourceId;
  final String title;
  final String snippet;
}

@DriftDatabase(
  tables: [
    InstalledPackages,
    VaultNotes,
    SurvivalGuides,
    MapWaypoints,
    ChatMessages,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Testler için bellek içi SQLite veritabanı.
  factory AppDatabase.inMemory() {
    return AppDatabase(NativeDatabase.memory());
  }

  /// Kalıcı yerel veritabanını arka plan Isolate üzerinde açar.
  /// SQLiteMC / SQLCipher hook aktif edildiğinde `PRAGMA key` otomatik uygulanır.
  factory AppDatabase.openEncrypted({
    required File dbFile,
    required String encryptionKey,
  }) {
    final executor = LazyDatabase(() async {
      return NativeDatabase.createInBackground(
        dbFile,
        setup: (rawDb) {
          final escapedKey = encryptionKey.replaceAll("'", "''");
          rawDb.execute("PRAGMA key = '$escapedKey';");
          rawDb.execute('PRAGMA foreign_keys = ON;');
          rawDb.execute('PRAGMA journal_mode = WAL;');
        },
      );
    });
    return AppDatabase(executor);
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement('''
            CREATE VIRTUAL TABLE IF NOT EXISTS kasa_search_fts USING fts5(
              source_type UNINDEXED,
              source_id UNINDEXED,
              title,
              body,
              tokenize = 'unicode61'
            );
          ''');
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(mapWaypoints);
          }
          if (from < 3) {
            await m.createTable(chatMessages);
          }
        },
      );

  /// FTS5 indeksine içerik ekler veya günceller.
  Future<void> upsertSearchDocument({
    required String sourceType,
    required String sourceId,
    required String title,
    required String body,
  }) async {
    await customStatement(
      'DELETE FROM kasa_search_fts WHERE source_type = ? AND source_id = ?',
      [sourceType, sourceId],
    );
    await customStatement(
      'INSERT INTO kasa_search_fts (source_type, source_id, title, body) VALUES (?, ?, ?, ?)',
      [sourceType, sourceId, title, body],
    );
  }

  /// SQLite FTS5 üzerinde önek (prefix) + Türkçe uyumlu kısmi metin araması yapar.
  ///
  /// [rawFtsQuery] `true` verildiğinde sorgu doğrudan FTS5 `MATCH` ifadesi olarak
  /// çalıştırılır (örn. RAG `OR` sorguları için). Varsayılan olarak kullanıcı
  /// girdisi otomatik önek sorgusuna çevrilir ve gerekirse alt-dize/aksan-bağımsız
  /// eşleşmelerle tamamlanır.
  Future<List<FtsSearchResult>> searchFullText(
    String query, {
    int limit = 25,
    bool rawFtsQuery = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final merged = <String, FtsSearchResult>{};

    final ftsQuery = rawFtsQuery
        ? trimmed
        : SearchQueryHelper.buildFtsPrefixQuery(trimmed);

    if (ftsQuery.isNotEmpty) {
      try {
        final rows = await customSelect(
          '''
          SELECT
            source_type,
            source_id,
            title,
            snippet(kasa_search_fts, 3, '[', ']', '...', 12) AS snippet
          FROM kasa_search_fts
          WHERE kasa_search_fts MATCH ?
          ORDER BY rank
          LIMIT ?
          ''',
          variables: [
            Variable.withString(ftsQuery),
            Variable.withInt(limit),
          ],
        ).get();

        for (final row in rows) {
          final item = FtsSearchResult(
            sourceType: row.read<String>('source_type'),
            sourceId: row.read<String>('source_id'),
            title: row.read<String>('title'),
            snippet: row.read<String>('snippet'),
          );
          merged['${item.sourceType}::${item.sourceId}'] = item;
        }
      } catch (_) {
        // Özel karakter / FTS5 sözdizimi hatasında aşağıdaki kısmi eşleştirme devreye girer.
      }
    }

    if (!rawFtsQuery && merged.length < limit) {
      final allRows = await customSelect(
        '''
        SELECT source_type, source_id, title, body
        FROM kasa_search_fts
        ''',
      ).get();

      for (final row in allRows) {
        if (merged.length >= limit) break;
        final sourceType = row.read<String>('source_type');
        final sourceId = row.read<String>('source_id');
        final key = '$sourceType::$sourceId';
        if (merged.containsKey(key)) continue;

        final title = row.read<String>('title');
        final body = row.read<String>('body');
        if (SearchQueryHelper.matchesAllTokens(trimmed, [title, body])) {
          merged[key] = FtsSearchResult(
            sourceType: sourceType,
            sourceId: sourceId,
            title: title,
            snippet: SearchQueryHelper.buildExcerpt(body, trimmed),
          );
        }
      }
    }

    return merged.values.take(limit).toList();
  }
}
