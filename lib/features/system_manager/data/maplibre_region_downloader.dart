import 'dart:async';

import 'package:maplibre/maplibre.dart';

import '../../maps/data/maps_repository.dart';

class MapRegionDownloadResult {
  const MapRegionDownloadResult({
    required this.regionId,
    required this.completedBytes,
  });

  final int regionId;
  final int completedBytes;
}

/// `kasa-map://bounds?west=...&south=...&east=...&north=...&minZoom=...&maxZoom=...`
/// adreslerini MapLibre'nin yerleşik `OfflineManager` motoruyla indirir.
class MapLibreRegionDownloader {
  OfflineManager? _manager;
  final Map<String, StreamSubscription<DownloadProgress>> _activeSubs = {};

  bool get isSupported => OfflineManager.isSupported;

  static OfflineTilePyramidRegionDefinition? parseRegionUri(Uri uri) {
    if (uri.scheme != 'kasa-map') return null;
    final qp = uri.queryParameters;
    final west = double.tryParse(qp['west'] ?? '');
    final south = double.tryParse(qp['south'] ?? '');
    final east = double.tryParse(qp['east'] ?? '');
    final north = double.tryParse(qp['north'] ?? '');
    final minZoom = double.tryParse(qp['minZoom'] ?? '3') ?? 3;
    final maxZoom = double.tryParse(qp['maxZoom'] ?? '10') ?? 10;

    if (west == null || south == null || east == null || north == null) {
      return null;
    }

    return OfflineTilePyramidRegionDefinition(
      bounds: GeoBox(west: west, south: south, east: east, north: north),
      styleUrl: MapsRepository.defaultOnlineDarkStyleUrl,
      minZoom: minZoom,
      maxZoom: maxZoom,
      pixelRatio: 1.0,
    );
  }

  Future<OfflineManager> _getManager() async {
    return _manager ??= await OfflineManager.createInstance();
  }

  Future<MapRegionDownloadResult> downloadRegion({
    required String packageId,
    required String packageName,
    required Uri regionUri,
    required void Function(int downloadedBytes, double progress) onProgress,
  }) async {
    final definition = parseRegionUri(regionUri);
    if (definition == null) {
      throw ArgumentError('Geçersiz KASA harita bölgesi: $regionUri');
    }

    final manager = await _getManager();
    final completer = Completer<MapRegionDownloadResult>();
    var lastBytes = 0;
    var regionId = -1;

    final stream = manager.downloadRegion(
      definition: definition,
      metadata: {'packageId': packageId, 'name': packageName},
    );

    late StreamSubscription<DownloadProgress> sub;
    sub = stream.listen(
      (event) {
        regionId = event.region.id;
        lastBytes = event.status.completedResourceSize;
        final prog = event.progress ?? 0.0;
        onProgress(lastBytes, prog.clamp(0.0, 1.0));

        if (event.downloadCompleted && !completer.isCompleted) {
          _activeSubs.remove(packageId);
          sub.cancel();
          completer.complete(
            MapRegionDownloadResult(
              regionId: regionId,
              completedBytes: lastBytes,
            ),
          );
        }
      },
      onError: (Object error) {
        if (!completer.isCompleted) {
          _activeSubs.remove(packageId);
          completer.completeError(error);
        }
      },
      onDone: () {
        _activeSubs.remove(packageId);
        if (!completer.isCompleted) {
          completer.complete(
            MapRegionDownloadResult(
              regionId: regionId,
              completedBytes: lastBytes,
            ),
          );
        }
      },
    );

    _activeSubs[packageId] = sub;
    return completer.future;
  }

  Future<void> cancel(String packageId) async {
    final sub = _activeSubs.remove(packageId);
    await sub?.cancel();
  }

  Future<void> deleteRegion(int regionId) async {
    try {
      final manager = await _getManager();
      await manager.deleteRegion(regionId: regionId);
    } catch (_) {
      // Bölge zaten silinmiş olabilir.
    }
  }

  void dispose() {
    for (final sub in _activeSubs.values) {
      sub.cancel();
    }
    _activeSubs.clear();
    _manager?.dispose();
    _manager = null;
  }
}
