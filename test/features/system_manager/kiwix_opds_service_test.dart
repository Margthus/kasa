import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/downloads/download_package.dart';
import 'package:kasa/core/l10n/app_strings.dart';
import 'package:kasa/features/system_manager/data/kiwix_opds_service.dart';

void main() {
  final service = KiwixOpdsService();

  test('maps all 6 KasaLanguage entries to ISO 639-3 codes for Kiwix', () {
    expect(KasaLanguage.tr.iso639_3, 'tur');
    expect(KasaLanguage.en.iso639_3, 'eng');
    expect(KasaLanguage.es.iso639_3, 'spa');
    expect(KasaLanguage.fr.iso639_3, 'fra');
    expect(KasaLanguage.ar.iso639_3, 'ara');
    expect(KasaLanguage.zh.iso639_3, 'zho');

    expect(KasaLanguage.fromIso639_3('tur'), KasaLanguage.tr);
    expect(KasaLanguage.fromIso639_3('zho'), KasaLanguage.zh);
  });

  test('builds Kiwix OPDS v2 query URI with ISO 639-3 lang list', () {
    final uri = service.buildEntriesUri(
      iso639_3Languages: const ['tur', 'eng'],
      query: 'wikipedia',
      count: 25,
    );

    expect(uri.host, 'library.kiwix.org');
    expect(uri.path, '/catalog/v2/entries');
    expect(uri.queryParameters['lang'], 'tur,eng');
    expect(uri.queryParameters['q'], 'wikipedia');
    expect(uri.queryParameters['count'], '25');
  });

  test('parses Kiwix OPDS Atom XML entries (Mini & Maxi) cleanly', () {
    const sampleOpds = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry>
    <id>urn:uuid:11111111-2222-3333-4444-555555555555</id>
    <title>Vikipedi</title>
    <updated>2026-11-15T00:00:00Z</updated>
    <summary>Özgür ansiklopedi</summary>
    <language>tur</language>
    <flavour>maxi</flavour>
    <category>wikipedia</category>
    <link rel="http://opds-spec.org/acquisition/open-access"
          type="application/x-zim"
          href="https://download.kiwix.org/zim/wikipedia/wikipedia_tr_all_maxi_2026-11.zim.meta4"
          length="7516192768" />
  </entry>
  <entry>
    <id>urn:uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee</id>
    <title>Wikipedia</title>
    <updated>2026-11-12T00:00:00Z</updated>
    <summary>The free encyclopedia</summary>
    <language>eng</language>
    <flavour>mini</flavour>
    <category>wikipedia</category>
    <link rel="http://opds-spec.org/acquisition/open-access"
          type="application/x-zim"
          href="https://download.kiwix.org/zim/wikipedia/wikipedia_en_all_mini_2026-11.zim.meta4"
          length="12884901888" />
  </entry>
</feed>
''';

    final packages = service.parseOpdsXml(sampleOpds);
    expect(packages, hasLength(2));

    final trMaxi = packages.first;
    expect(trMaxi.type, KasaPackageType.knowledgeZim);
    expect(trMaxi.languageCode, 'tr');
    expect(trMaxi.name, 'Vikipedi (Maxi • Resimli)');
    expect(trMaxi.version, '2026-11-15');
    expect(trMaxi.sizeBytes, 7516192768);
    expect(trMaxi.fileName, 'wikipedia_tr_all_maxi_2026-11.zim');
    expect(trMaxi.tags, containsAll(['ZIM', 'Kiwix', 'Maxi • Resimli']));

    final enMini = packages.last;
    expect(enMini.languageCode, 'en');
    expect(enMini.name, 'Wikipedia (Mini)');
    expect(enMini.fileName, 'wikipedia_en_all_mini_2026-11.zim');
  });

  test('parses Kiwix .meta4 Metalink XML for best mirror URL and SHA-256', () {
    const sampleMeta4 = '''
<?xml version="1.0" encoding="UTF-8"?>
<metalink xmlns="urn:ietf:params:xml:ns:metalink">
  <file name="wikipedia_tr_all_maxi_2026-11.zim">
    <size>7516192768</size>
    <hash type="sha-256">abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789</hash>
    <url priority="2">https://mirror2.kiwix.org/wikipedia_tr_all_maxi_2026-11.zim</url>
    <url priority="1">https://mirror1.kiwix.org/wikipedia_tr_all_maxi_2026-11.zim</url>
  </file>
</metalink>
''';

    final resolved = service.parseMetalinkXml(
      sampleMeta4,
      fallbackUri: Uri.parse('https://download.kiwix.org/fallback.zim'),
    );

    expect(
      resolved.directUrl.toString(),
      'https://mirror1.kiwix.org/wikipedia_tr_all_maxi_2026-11.zim',
    );
    expect(
      resolved.sha256,
      'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789',
    );
    expect(resolved.sizeBytes, 7516192768);
  });
}
