import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/database/app_database.dart';
import 'package:kasa/features/assistant/data/offline_rag_service.dart';
import 'package:kasa/features/maps/data/maps_repository.dart';
import 'package:kasa/features/survival/data/survival_repository.dart';
import 'package:kasa/features/vault/data/vault_repository.dart';

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late OfflineRagService rag;

  setUp(() async {
    db = AppDatabase.inMemory();
    tempDir = await Directory.systemTemp.createTemp('kasa_rag_test_');
    rag = OfflineRagService(db: db);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('builds safe FTS5 query stripping Turkish and English stop words', () {
    final q = OfflineRagService.buildSafeFtsQuery(
      'Acil durumda kirli suyu nasıl kaynatırım?',
    );
    expect(q, contains('"kirli"*'));
    expect(q, contains('"suyu"*'));
    expect(q, contains('"kaynatırım"*'));
    expect(q, isNot(contains('"nasıl"')));
  });

  test(
      'retrieves Survival guides and Map waypoints while strictly excluding Personal Vault notes',
      () async {
    final survivalRepo = SurvivalRepository(db: db);
    await survivalRepo.importPackFromJson(
      jsonEncode({
        'guides': [
          {
            'slug': 'su-aritma',
            'category': 'Su',
            'title': 'İçme Suyu Arıtma',
            'bodyMarkdown':
                'Şüpheli suyu temiz bezden süzüp en az 1 dakika kaynatın.',
          },
        ],
      }),
    );

    final mapsRepo = MapsRepository(db: db, mapsDir: tempDir);
    await mapsRepo.addWaypoint(
      name: 'Kuzey Çeşmesi',
      category: 'Su Kaynağı',
      latitude: 41.01,
      longitude: 28.98,
      notes: 'Doğal kaynak suyu',
    );

    // Gizli Personal Vault notu aynı kelimeyi ("kaynatın" / "suyu") içerse bile RAG'a sızmamalı!
    final vaultRepo = VaultRepository(
      db: db,
      vaultDir: tempDir,
      masterKeyBase64: base64UrlEncode(List<int>.generate(32, (i) => i + 1)),
    );
    await vaultRepo.createNote(
      title: 'Gizli Kasa Şifrem',
      content: 'Banka kasası suyu ve gizli pin 998877',
    );

    final ctx = await rag.retrieve('kirli suyu nasıl kaynatın');
    expect(ctx.hasSources, isTrue);
    expect(
      ctx.sources.any((s) => s.sourceType == 'survival_guide'),
      isTrue,
    );
    expect(
      ctx.sources.any((s) => s.sourceType == 'vault_note'),
      isFalse,
    );
    expect(ctx.systemPrompt, contains('İçme Suyu Arıtma'));
    expect(ctx.systemPrompt, isNot(contains('998877')));
  });
}
