import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../../../core/downloads/download_package.dart';
import '../../../core/l10n/app_strings.dart';
import '../domain/market_package.dart';

/// `.meta4` Metalink dosyasından çözümlenen doğrudan indirme URL'si ve SHA-256 özeti.
class ResolvedMetalink {
  const ResolvedMetalink({
    required this.directUrl,
    this.sha256 = '',
    this.sizeBytes,
  });

  final Uri directUrl;
  final String sha256;
  final int? sizeBytes;
}

/// Resmi Kiwix OPDS v2 içerik kataloğu istemcisi (`library.kiwix.org/catalog/v2/entries`).
///
/// ISO 639-3 dil kodları (`tur`, `eng`, `spa`, `fra`, `ara`, `zho`) ile
/// doğrudan Kiwix arşivlerini (Wikipedia Mini/Maxi, WikiMed, Gutenberg, TED vb.)
/// çeker ve `.meta4` Metalink üzerinden resmi SHA-256 doğrulama verisini çözümler.
class KiwixOpdsService {
  KiwixOpdsService({http.Client? client}) : _externalClient = client;

  static const _baseEntriesUrl = 'https://library.kiwix.org/catalog/v2/entries';
  static const _acquisitionRel = 'http://opds-spec.org/acquisition/open-access';

  final http.Client? _externalClient;

  /// Kiwix OPDS v2 sorgu URI'sini oluşturur.
  Uri buildEntriesUri({
    List<String>? iso639_3Languages,
    String? query,
    String? category,
    int count = 40,
    int start = 0,
  }) {
    final params = <String, String>{
      'count': '$count',
      if (start > 0) 'start': '$start',
    };

    if (iso639_3Languages != null && iso639_3Languages.isNotEmpty) {
      params['lang'] = iso639_3Languages.join(',');
    }
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (category != null && category.trim().isNotEmpty) {
      params['category'] = category.trim();
    }

    return Uri.parse(_baseEntriesUrl).replace(queryParameters: params);
  }

  /// Kiwix OPDS v2 kataloğundan canlı paket listesi çeker.
  Future<List<MarketPackage>> fetchEntries({
    List<String>? iso639_3Languages,
    String? query,
    String? category,
    int count = 40,
    int start = 0,
  }) async {
    final uri = buildEntriesUri(
      iso639_3Languages: iso639_3Languages,
      query: query,
      category: category,
      count: count,
      start: start,
    );

    final client = _externalClient ?? http.Client();
    try {
      final response = await client.get(
        uri,
        headers: const {'Accept': 'application/atom+xml, application/xml'},
      );
      if (response.statusCode != 200) {
        throw Exception(
          'Kiwix kataloğu alınamadı (HTTP ${response.statusCode})',
        );
      }
      return parseOpdsXml(response.body);
    } finally {
      if (_externalClient == null) {
        client.close();
      }
    }
  }

  /// Kiwix OPDS Atom XML çıktısını [MarketPackage] listesine dönüştürür.
  List<MarketPackage> parseOpdsXml(String xmlBody) {
    final document = XmlDocument.parse(xmlBody);
    final entries = document.findAllElements('entry');
    final packages = <MarketPackage>[];

    for (final entry in entries) {
      final acquisitionLink = entry.findElements('link').where((link) {
        final rel = link.getAttribute('rel') ?? '';
        final type = link.getAttribute('type') ?? '';
        return rel == _acquisitionRel || type == 'application/x-zim';
      }).firstOrNull;

      final href = acquisitionLink?.getAttribute('href');
      if (href == null || href.isEmpty) continue;

      final rawId = _childText(entry, 'id') ?? href;
      final cleanId = rawId
          .replaceFirst('urn:uuid:', 'kiwix-')
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

      final rawTitle = _childText(entry, 'title') ?? 'Kiwix Archive';
      final summary = _childText(entry, 'summary') ?? '';
      final rawLang = (_childText(entry, 'language') ?? 'eng').split(',').first;
      final mappedLang = KasaLanguage.fromIso639_3(rawLang);
      final langCode = mappedLang?.code ?? rawLang.trim().toLowerCase();

      final flavour = (_childText(entry, 'flavour') ?? '').trim();
      final category = (_childText(entry, 'category') ?? '').trim();
      final updated = (_childText(entry, 'updated') ?? '').trim();
      final version = updated.length >= 10 ? updated.substring(0, 10) : 'latest';

      final lengthAttr = acquisitionLink?.getAttribute('length') ?? '0';
      final sizeBytes = int.tryParse(lengthAttr) ?? 0;

      final uriPath = Uri.tryParse(href)?.pathSegments.lastOrNull ?? '$cleanId.zim';
      final fileName = uriPath.endsWith('.meta4')
          ? uriPath.substring(0, uriPath.length - '.meta4'.length)
          : uriPath;

      final displayTitle = _formatTitleWithFlavour(rawTitle, flavour);

      final tags = <String>[
        'ZIM',
        'Kiwix',
        if (flavour.isNotEmpty) _formatFlavourTag(flavour),
        if (category.isNotEmpty) category,
      ];

      packages.add(
        MarketPackage(
          id: cleanId,
          name: displayTitle,
          description: summary.isNotEmpty
              ? summary
              : 'Kiwix offline ZIM archive ($fileName)',
          type: KasaPackageType.knowledgeZim,
          languageCode: langCode,
          version: version,
          sizeBytes: sizeBytes,
          sha256: '',
          downloadUrl: href,
          fileName: fileName,
          tags: tags,
        ),
      );
    }

    return packages;
  }

  /// Kiwix `.meta4` Metalink dosyasını indirip doğrudan ayna URL'sini ve SHA-256 özetini çıkarır.
  Future<ResolvedMetalink> resolveMetalink(Uri meta4Uri) async {
    final client = _externalClient ?? http.Client();
    try {
      final response = await client.get(meta4Uri);
      if (response.statusCode != 200) {
        // Metalink alınamazsa `.meta4` uzantısını kaldırarak doğrudan .zim URL'sine düş.
        final fallback = meta4Uri.toString().endsWith('.meta4')
            ? Uri.parse(
                meta4Uri.toString().substring(
                      0,
                      meta4Uri.toString().length - '.meta4'.length,
                    ),
              )
            : meta4Uri;
        return ResolvedMetalink(directUrl: fallback);
      }
      return parseMetalinkXml(response.body, fallbackUri: meta4Uri);
    } finally {
      if (_externalClient == null) {
        client.close();
      }
    }
  }

  /// `.meta4` Metalink XML gövdesinden doğrudan `.zim` URL'sini ve `sha-256` özetini ayıklar.
  ResolvedMetalink parseMetalinkXml(
    String meta4Xml, {
    required Uri fallbackUri,
  }) {
    final doc = XmlDocument.parse(meta4Xml);

    final sha256Element = doc.findAllElements('hash').where((el) {
      final type = (el.getAttribute('type') ?? '').toLowerCase();
      return type == 'sha-256' || type == 'sha256';
    }).firstOrNull;
    final sha256Hash = sha256Element?.innerText.trim() ?? '';

    final sizeElement = doc.findAllElements('size').firstOrNull;
    final sizeBytes = int.tryParse(sizeElement?.innerText.trim() ?? '');

    final urlElements = doc.findAllElements('url').toList();
    urlElements.sort((a, b) {
      final pa = int.tryParse(a.getAttribute('priority') ?? '999') ?? 999;
      final pb = int.tryParse(b.getAttribute('priority') ?? '999') ?? 999;
      return pa.compareTo(pb);
    });

    final bestUrlText = urlElements.firstOrNull?.innerText.trim();
    final directUri = (bestUrlText != null && bestUrlText.isNotEmpty)
        ? Uri.parse(bestUrlText)
        : fallbackUri;

    return ResolvedMetalink(
      directUrl: directUri,
      sha256: sha256Hash,
      sizeBytes: sizeBytes,
    );
  }

  String? _childText(XmlElement parent, String tagName) {
    final el = parent.findElements(tagName).firstOrNull;
    return el?.innerText.trim();
  }

  String _formatFlavourTag(String flavour) {
    return switch (flavour.toLowerCase()) {
      'maxi' => 'Maxi • Resimli',
      'mini' => 'Mini',
      'nopic' => 'NoPic',
      _ => flavour,
    };
  }

  String _formatTitleWithFlavour(String title, String flavour) {
    if (flavour.isEmpty) return title;
    final lower = title.toLowerCase();
    if (lower.contains(flavour.toLowerCase())) return title;
    return '$title (${_formatFlavourTag(flavour)})';
  }
}
