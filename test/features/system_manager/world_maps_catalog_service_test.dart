import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/downloads/download_package.dart';
import 'package:kasa/features/system_manager/data/world_maps_catalog_service.dart';

void main() {
  test('WorldMapsCatalogService parses countries JSON into MapLibre bounds packages',
      () {
    const sampleJson = '''
[
  {
    "cca3": "TUR",
    "latlng": [39.0, 35.0],
    "area": 783562,
    "flag": "🇹🇷",
    "region": "Asia",
    "subregion": "Western Asia",
    "name": {"common": "Turkey"},
    "translations": {"tur": {"common": "Türkiye"}},
    "languages": {"tur": "Turkish"}
  },
  {
    "cca3": "JPN",
    "latlng": [36.0, 138.0],
    "area": 377930,
    "flag": "🇯🇵",
    "region": "Asia",
    "subregion": "Eastern Asia",
    "name": {"common": "Japan"},
    "translations": {"tur": {"common": "Japonya"}},
    "languages": {"jpn": "Japanese"}
  }
]
''';

    final service = WorldMapsCatalogService();
    final packages = service.parseCountriesJson(sampleJson);

    expect(packages, hasLength(2));

    final tur = packages.firstWhere((p) => p.id == 'map-country-tur');
    expect(tur.type, KasaPackageType.offlineMap);
    expect(tur.languageCode, 'tur');
    expect(tur.name, contains('Türkiye'));
    expect(tur.name, contains('Turkey'));

    final uri = Uri.parse(tur.downloadUrl);
    expect(uri.scheme, 'kasa-map');
    expect(uri.host, 'bounds');
    final west = double.parse(uri.queryParameters['west']!);
    final east = double.parse(uri.queryParameters['east']!);
    final south = double.parse(uri.queryParameters['south']!);
    final north = double.parse(uri.queryParameters['north']!);
    expect(west, lessThan(35.0));
    expect(east, greaterThan(35.0));
    expect(south, lessThan(39.0));
    expect(north, greaterThan(39.0));
  });
}
