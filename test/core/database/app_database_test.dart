import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  test('inserts and queries vault notes and FTS5 full-text index', () async {
    final noteId = await db.into(db.vaultNotes).insert(
          VaultNotesCompanion.insert(
            title: 'Acil Su Arıtma Notu',
            content: 'Suyu en az 1 dakika kaynatmak mikroorganizmaları yok eder.',
            tags: const Value('su,acil'),
          ),
        );

    final notes = await db.select(db.vaultNotes).get();
    expect(notes, hasLength(1));
    expect(notes.first.id, noteId);

    await db.upsertSearchDocument(
      sourceType: 'vault_note',
      sourceId: '$noteId',
      title: 'Acil Su Arıtma Notu',
      body: 'Suyu en az 1 dakika kaynatmak mikroorganizmaları yok eder.',
    );

    final results = await db.searchFullText('kaynatmak');
    expect(results, hasLength(1));
    expect(results.first.sourceType, 'vault_note');
    expect(results.first.title, 'Acil Su Arıtma Notu');

    // Kısmi önek (prefix), 2 harfli, kelime ortası ve Türkçe aksan-bağımsız aramalar
    expect(await db.searchFullText('kay'), hasLength(1));
    expect(await db.searchFullText('su'), hasLength(1));
    expect(await db.searchFullText('natma'), hasLength(1));
    expect(await db.searchFullText('arit'), hasLength(1));
    expect(await db.searchFullText('su ar'), hasLength(1));
  });
}
