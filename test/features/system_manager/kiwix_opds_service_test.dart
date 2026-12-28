import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/downloads/download_package.dart';
import 'package:kasa/core/l10n/app_strings.dart';
import 'package:kasa/features/system_manager/data/kiwix_opds_service.dart';

void main() {
  final service = KiwixOpdsService();

  test('app UI exposes 18 languages with ISO 639-3 codes', () {
    expect(KasaLanguage.values, hasLength(18));
    expect(KasaLanguage.tr.iso639_3, 'tur');
    expect(KasaLanguage.en.iso639_3, 'eng');
    for (final lang in KasaLanguage.values) {
      expect(AppStrings.of(lang).settingsTitle, isNotEmpty);
    }
  });

  test('parses Kiwix /catalog/v2/languages OPDS feed sorted by entry count', () {
    const sampleLanguagesXml = '''
<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom"
      xmlns:dc="http://purl.org/dc/terms/"
      xmlns:thr="http://purl.org/syndication/thread/1.0">
  <entry>
    <title>Turkish</title>
    <dc:language>tur</dc:language>
    <link rel="subsection" href="/catalog/v2/entries?lang=tur" thr:count="185" />
  </entry>
  <entry>
    <title>English</title>
    <dc:language>eng</dc:language>
    <link rel="subsection" href="/catalog/v2/entries?lang=eng" thr:count="1420" />
  </entry>
  <entry>
    <title>Japanese</title>
    <dc:language>jpn</dc:language>
    <link rel="subsection" href="/catalog/v2/entries?lang=jpn" thr:count="94" />
  </entry>
</feed>
''';

    final langs = service.parseLanguagesXml(sampleLanguagesXml);
    expect(langs, hasLength(3));
    expect(langs[0].iso639_3, 'eng');
    expect(langs[0].entryCount, 1420);
    expect(langs[1].iso639_3, 'tur');
    expect(langs[1].entryCount, 185);
    expect(langs[2].iso639_3, 'jpn');
    expect(langs[2].name, 'Japanese');
  });

  test('builds Kiwix OPDS v2 query URI with ISO 639-3 lang list', () {
    final uri = service.buildEntriesUri(
      iso639_3Languages: const ['tur', 'deu'],
      query: 'wikipedia',
      count: 25,
    );

    expect(uri.host, 'library.kiwix.org');
    expect(uri.path, '/catalog/v2/entries');
    expect(uri.queryParameters['lang'], 'tur,deu');
    expect(uri.queryParameters['q'], 'wikipedia');
    expect(uri.queryParameters['count'], '25');
  });

  test('parses Kiwix OPDS Atom XML entries keeping ISO 639-3 language codes', () {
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
    <summary>Die freie Enzyklopädie</summary>
    <language>deu</language>
    <flavour>mini</flavour>
    <category>wikipedia</category>
    <link rel="http://opds-spec.org/acquisition/open-access"
          type="application/x-zim"
          href="https://download.kiwix.org/zim/wikipedia/wikipedia_de_all_mini_2026-11.zim.meta4"
          length="3200000000" />
  </entry>
</feed>
''';

    final packages = service.parseOpdsXml(sampleOpds);
    expect(packages, hasLength(2));

    final trMaxi = packages.first;
    expect(trMaxi.type, KasaPackageType.knowledgeZim);
    expect(trMaxi.languageCode, 'tur');
    expect(trMaxi.name, 'Vikipedi (Maxi • Resimli)');
    expect(trMaxi.version, '2026-11-15');
    expect(trMaxi.sizeBytes, 7516192768);
    expect(trMaxi.fileName, 'wikipedia_tr_all_maxi_2026-11.zim');

    final deMini = packages.last;
    expect(deMini.languageCode, 'deu');
    expect(deMini.name, 'Wikipedia (Mini)');
    expect(deMini.fileName, 'wikipedia_de_all_mini_2026-11.zim');
  });

  test('parses Kiwix .meta4 Metalink XML prioritizing wikimedia CDN and returning all mirrors',
      () {
    const sampleMeta4 = '''
<?xml version="1.0" encoding="UTF-8"?>
<metalink xmlns="urn:ietf:params:xml:ns:metalink">
  <file name="wikipedia_tr_all_maxi_2026-11.zim">
    <size>7516192768</size>
    <hash type="sha-256">abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789</hash>
    <url priority="1">https://ftp.nluug.nl/wikipedia_tr_all_maxi_2026-11.zim</url>
    <url priority="4">https://dumps.wikimedia.org/kiwix/wikipedia_tr_all_maxi_2026-11.zim</url>
    <url priority="2">https://mirror.download.kiwix.org/wikipedia_tr_all_maxi_2026-11.zim</url>
  </file>
</metalink>
''';

    final resolved = service.parseMetalinkXml(
      sampleMeta4,
      fallbackUri: Uri.parse('https://download.kiwix.org/fallback.zim'),
    );

    expect(
      resolved.directUrl.toString(),
      'https://dumps.wikimedia.org/kiwix/wikipedia_tr_all_maxi_2026-11.zim',
    );
    expect(resolved.mirrorUrls, hasLength(3));
    expect(
      resolved.mirrorUrls[1].toString(),
      'https://ftp.nluug.nl/wikipedia_tr_all_maxi_2026-11.zim',
    );
    expect(
      resolved.sha256,
      'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789',
    );
    expect(resolved.sizeBytes, 7516192768);
  });
}
