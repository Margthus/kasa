import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../domain/waypoint_item.dart';

/// Offline harita paketlerini (`.pmtiles`, `.mbtiles`) ve kaydedilen
/// acil durum noktalarını (`MapWaypoints` + FTS5) yönetir.
class MapsRepository {
  const MapsRepository({
    required this.db,
    required this.mapsDir,
  });

  final AppDatabase db;
  final Directory mapsDir;

  static const _ftsSourceType = 'map_waypoint';

  /// Varsayılan ücretsiz OpenFreeMap koyu vektör stili (API anahtarı gerektirmez).
  static const defaultOnlineDarkStyleUrl =
      'https://tiles.openfreemap.org/styles/dark';

  /// Varsayılan ücretsiz OpenFreeMap açık (beyaz) vektör stili.
  static const defaultOnlineLightStyleUrl =
      'https://tiles.openfreemap.org/styles/bright';

  Future<List<WaypointItem>> getAllWaypoints() async {
    final rows = await (db.select(db.mapWaypoints)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
    return rows
        .map(
          (r) => WaypointItem(
            id: r.id,
            name: r.name,
            category: r.category,
            latitude: r.latitude,
            longitude: r.longitude,
            notes: r.notes,
          ),
        )
        .toList();
  }

  Future<int> addWaypoint({
    required String name,
    required String category,
    required double latitude,
    required double longitude,
    String notes = '',
  }) async {
    final id = await db.into(db.mapWaypoints).insert(
          MapWaypointsCompanion.insert(
            name: name.trim(),
            category: Value(category),
            latitude: latitude,
            longitude: longitude,
            notes: Value(notes.trim()),
            createdAt: Value(DateTime.now()),
          ),
        );

    await db.upsertSearchDocument(
      sourceType: _ftsSourceType,
      sourceId: '$id',
      title: name.trim(),
      body: '$category ${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)} $notes',
    );
    return id;
  }

  Future<void> deleteWaypoint(int id) async {
    await (db.delete(db.mapWaypoints)..where((t) => t.id.equals(id))).go();
    await db.customStatement(
      'DELETE FROM kasa_search_fts WHERE source_type = ? AND source_id = ?',
      [_ftsSourceType, '$id'],
    );
  }

  Future<List<OfflineMapPack>> listOfflinePacks() async {
    if (!await mapsDir.exists()) return const [];
    final packs = <OfflineMapPack>[];

    await for (final entity in mapsDir.list()) {
      if (entity is! File) continue;
      final lower = entity.path.toLowerCase();
      if (!lower.endsWith('.pmtiles') && !lower.endsWith('.mbtiles')) continue;

      final stat = await entity.stat();
      final base = p.basename(entity.path);
      final format = lower.endsWith('.pmtiles') ? 'pmtiles' : 'mbtiles';

      packs.add(
        OfflineMapPack(
          id: base,
          name: p.basenameWithoutExtension(entity.path).replaceAll('_', ' '),
          filePath: entity.path,
          format: format,
          sizeBytes: stat.size,
        ),
      );
    }

    packs.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return packs;
  }

  Future<OfflineMapPack> importLocalPack(File sourceFile) async {
    await mapsDir.create(recursive: true);
    final fileName = p.basename(sourceFile.path);
    final dest = File(p.join(mapsDir.path, fileName));
    if (sourceFile.path != dest.path) {
      await sourceFile.copy(dest.path);
    }
    final all = await listOfflinePacks();
    return all.firstWhere((p) => p.id == fileName);
  }

  /// Seçilen `.pmtiles` veya `.mbtiles` dosyası için KASA koyu veya beyaz MapLibre Style JSON üretir.
  String buildOfflineStyleJson(OfflineMapPack pack, {bool isLight = false}) {
    final sourceUrl = pack.format == 'pmtiles'
        ? 'pmtiles://file://${pack.filePath}'
        : 'mbtiles://${pack.filePath}';

    final style = <String, dynamic>{
      'version': 8,
      'name': isLight ? 'KASA Offline Light' : 'KASA Offline Dark',
      'sources': {
        'kasa_offline': {
          'type': 'vector',
          'url': sourceUrl,
        },
      },
      'layers': [
        {
          'id': 'background',
          'type': 'background',
          'paint': {
            'background-color': isLight ? '#F4F5F7' : '#0B0C0E',
          },
        },
        {
          'id': 'water',
          'type': 'fill',
          'source': 'kasa_offline',
          'source-layer': 'water',
          'paint': {
            'fill-color': isLight ? '#B7D5EE' : '#13202E',
          },
        },
        {
          'id': 'roads',
          'type': 'line',
          'source': 'kasa_offline',
          'source-layer': 'transportation',
          'paint': {
            'line-color': isLight ? '#B6BECB' : '#383E4A',
            'line-width': 1.4,
          },
        },
        {
          'id': 'buildings',
          'type': 'fill',
          'source': 'kasa_offline',
          'source-layer': 'building',
          'paint': {
            'fill-color': isLight ? '#E0E4EC' : '#1C1F26',
          },
        },
        {
          'id': 'boundaries',
          'type': 'line',
          'source': 'kasa_offline',
          'source-layer': 'boundary',
          'paint': {
            'line-color': '#D94E28',
            'line-width': 1.2,
          },
        },
      ],
    };

    return jsonEncode(style);
  }
}
