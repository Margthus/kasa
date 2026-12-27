import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../../../core/downloads/download_package.dart';
import '../domain/market_package.dart';

/// Dünyadaki tüm (~250) ülkelerin gerçek koordinat ve yüzölçümü verisini
/// canlı çekerek MapLibre `OfflineManager` ile indirilebilir harita paketlerine dönüştürür.
class WorldMapsCatalogService {
  WorldMapsCatalogService({http.Client? client}) : _externalClient = client;

  static const _primaryUrl =
      'https://raw.githubusercontent.com/mledoze/countries/master/countries.json';
  static const _fallbackCdnUrl =
      'https://cdn.jsdelivr.net/gh/mledoze/countries@master/countries.json';

  final http.Client? _externalClient;

  Future<List<MarketPackage>> fetchAllCountryMaps() async {
    final client = _externalClient ?? http.Client();
    try {
      http.Response response;
      try {
        response = await client.get(Uri.parse(_primaryUrl));
        if (response.statusCode != 200) {
          response = await client.get(Uri.parse(_fallbackCdnUrl));
        }
      } catch (_) {
        response = await client.get(Uri.parse(_fallbackCdnUrl));
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Dünya harita kataloğu alınamadı (HTTP ${response.statusCode})',
        );
      }

      return parseCountriesJson(response.body);
    } finally {
      if (_externalClient == null) {
        client.close();
      }
    }
  }

  /// `mledoze/countries` JSON dizisini [MarketPackage] listesine dönüştürür.
  List<MarketPackage> parseCountriesJson(String jsonBody) {
    final rawList = jsonDecode(jsonBody) as List<dynamic>;
    final packages = <MarketPackage>[];

    for (final item in rawList) {
      final map = item as Map<String, dynamic>;
      final cca3 = (map['cca3'] as String? ?? '').trim();
      final latlng = (map['latlng'] as List<dynamic>?) ?? const [];
      if (cca3.isEmpty || latlng.length < 2) continue;

      final lat = (latlng[0] as num).toDouble();
      final lon = (latlng[1] as num).toDouble();
      final areaKm2 = ((map['area'] as num?)?.toDouble() ?? 50000).clamp(
        100.0,
        18000000.0,
      );

      final nameObj = (map['name'] as Map<String, dynamic>?) ?? const {};
      final commonName = (nameObj['common'] as String? ?? cca3).trim();

      final translations =
          (map['translations'] as Map<String, dynamic>?) ?? const {};
      final turObj = translations['tur'] as Map<String, dynamic>?;
      final turName = (turObj?['common'] as String? ?? '').trim();

      final flag = (map['flag'] as String? ?? '').trim();
      final region = (map['region'] as String? ?? 'World').trim();
      final subregion = (map['subregion'] as String? ?? '').trim();

      final languagesMap =
          (map['languages'] as Map<String, dynamic>?) ?? const {};
      final primaryIso3 = languagesMap.keys.isNotEmpty
          ? languagesMap.keys.first.toLowerCase()
          : 'global';

      // Ülke yüzölçümünden güvenli bounding box (west, south, east, north) hesapla.
      final sideKm = math.sqrt(areaKm2);
      final halfLatDeg = (sideKm / 222.0).clamp(0.35, 16.0);
      final cosLat = math.cos(lat * math.pi / 180.0).abs().clamp(0.25, 1.0);
      final halfLonDeg = (halfLatDeg / cosLat).clamp(0.45, 24.0);

      final west = (lon - halfLonDeg).clamp(-179.0, 179.0);
      final east = (lon + halfLonDeg).clamp(-179.0, 179.0);
      final south = (lat - halfLatDeg).clamp(-70.0, 75.0);
      final north = (lat + halfLatDeg).clamp(-70.0, 75.0);

      // Küçük ülkeler için daha yüksek sokak zoom'u, büyük ülkeler için dengeli zoom.
      final maxZoom = areaKm2 < 80000
          ? 12
          : (areaKm2 < 1000000 ? 10 : 8);
      final minZoom = areaKm2 < 80000 ? 5 : 3;

      // Yaklaşık vektör tile boyut tahmini (MB).
      final estimatedMb = (areaKm2 < 50000
              ? 35
              : (areaKm2 < 500000 ? 95 : (areaKm2 < 2000000 ? 160 : 240))) *
          1024 *
          1024;

      final displayName = turName.isNotEmpty &&
              turName.toLowerCase() != commonName.toLowerCase()
          ? '$flag $turName ($commonName)'.trim()
          : '$flag $commonName'.trim();

      final url =
          'kasa-map://bounds?west=${west.toStringAsFixed(3)}&south=${south.toStringAsFixed(3)}&east=${east.toStringAsFixed(3)}&north=${north.toStringAsFixed(3)}&minZoom=$minZoom&maxZoom=$maxZoom';

      packages.add(
        MarketPackage(
          id: 'map-country-${cca3.toLowerCase()}',
          name: displayName,
          description:
              '$region${subregion.isNotEmpty ? ' • $subregion' : ''} • OpenFreeMap çevrimdışı vektör harita (Zoom $minZoom–$maxZoom).',
          type: KasaPackageType.offlineMap,
          languageCode: primaryIso3,
          version: 'OSM Live',
          sizeBytes: estimatedMb,
          sha256: '',
          downloadUrl: url,
          fileName: '${cca3.toLowerCase()}_offline_region',
          tags: [
            'MapLibre',
            'OSM',
            region,
            cca3,
          ],
        ),
      );
    }

    packages.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return packages;
  }
}
