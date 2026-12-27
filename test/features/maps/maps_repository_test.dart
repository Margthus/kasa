import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/database/app_database.dart';
import 'package:kasa/features/maps/data/maps_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late MapsRepository repo;

  setUp(() async {
    db = AppDatabase.inMemory();
    tempDir = await Directory.systemTemp.createTemp('kasa_maps_test_');
    repo = MapsRepository(db: db, mapsDir: tempDir);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('saves, lists, searches via FTS5, and deletes map waypoints', () async {
    final id = await repo.addWaypoint(
      name: 'Kuzey Park Toplanma Alanı',
      category: 'Toplanma',
      latitude: 41.0082,
      longitude: 28.9784,
      notes: 'Acil durumda aile buluşma noktası',
    );

    final all = await repo.getAllWaypoints();
    expect(all, hasLength(1));
    expect(all.first.id, id);
    expect(all.first.formattedCoords, '41.00820, 28.97840');

    final ftsHits = await db.searchFullText('toplanma');
    expect(ftsHits, hasLength(1));
    expect(ftsHits.first.sourceType, 'map_waypoint');

    await repo.deleteWaypoint(id);
    expect(await repo.getAllWaypoints(), isEmpty);
  });

  test('lists offline PMTiles/MBTiles packs and builds valid MapLibre style JSON',
      () async {
    final pmFile = File(p.join(tempDir.path, 'turkey_2026.pmtiles'));
    await pmFile.writeAsBytes([1, 2, 3, 4]);

    final packs = await repo.listOfflinePacks();
    expect(packs, hasLength(1));
    expect(packs.first.format, 'pmtiles');
    expect(packs.first.name, 'turkey 2026');

    final styleJson = repo.buildOfflineStyleJson(packs.first);
    final decoded = jsonDecode(styleJson) as Map<String, dynamic>;
    expect(decoded['version'], 8);
    expect(
      (decoded['sources'] as Map<String, dynamic>)['kasa_offline']['url'],
      startsWith('pmtiles://file://'),
    );
  });
}
