import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../../../core/downloads/download_package.dart';
import '../domain/market_package.dart';

/// Kiwix OPDS `/catalog/v2/languages` çıktısındaki bir dil seçeneği.
class KiwixLanguageOption {
  const KiwixLanguageOption({
    required this.iso639_3,
    required this.name,
    this.entryCount = 0,
  });

  final String iso639_3;
  final String name;
  final int entryCount;
}

/// `.meta4` Metalink dosyasından çözümlenen tüm ayna URL'leri ve SHA-256 özeti.
class ResolvedMetalink {
  const ResolvedMetalink({
    required this.directUrl,
    this.mirrorUrls = const [],
    this.sha256 = '',
    this.sizeBytes,
  });

  final Uri directUrl;
  final List<Uri> mirrorUrls;
  final String sha256;
  final int? sizeBytes;
}

/// Resmi Kiwix OPDS v2 içerik kataloğu istemcisi:
/// - `https://library.kiwix.org/catalog/v2/languages` (tüm desteklenen diller)
/// - `https://library.kiwix.org/catalog/v2/entries` (ZIM arşivleri)
/// - `.meta4` Metalink üzerinden resmi SHA-256 ve en hızlı ayna URL çözümleme.
class KiwixOpdsService {
  KiwixOpdsService({http.Client? client}) : _externalClient = client;

  static const _baseEntriesUrl = 'https://library.kiwix.org/catalog/v2/entries';
  static const _languagesUrl = 'https://library.kiwix.org/catalog/v2/languages';
  static const _acquisitionRel = 'http://opds-spec.org/acquisition/open-access';

  final http.Client? _externalClient;

  /// Çevrimdışı başlangıç için yaygın Kiwix ISO 639-3 dilleri.
  static const List<KiwixLanguageOption> defaultLanguages = [
    KiwixLanguageOption(iso639_3: 'tur', name: 'Türkçe (Turkish)'),
    KiwixLanguageOption(iso639_3: 'eng', name: 'English'),
    KiwixLanguageOption(iso639_3: 'spa', name: 'Español (Spanish)'),
    KiwixLanguageOption(iso639_3: 'fra', name: 'Français (French)'),
    KiwixLanguageOption(iso639_3: 'deu', name: 'Deutsch (German)'),
    KiwixLanguageOption(iso639_3: 'ara', name: 'العربية (Arabic)'),
    KiwixLanguageOption(iso639_3: 'zho', name: '中文 (Chinese)'),
    KiwixLanguageOption(iso639_3: 'rus', name: 'Русский (Russian)'),
    KiwixLanguageOption(iso639_3: 'por', name: 'Português (Portuguese)'),
    KiwixLanguageOption(iso639_3: 'hin', name: 'हिन्दी (Hindi)'),
    KiwixLanguageOption(iso639_3: 'jpn', name: '日本語 (Japanese)'),
    KiwixLanguageOption(iso639_3: 'kor', name: '한국어 (Korean)'),
    KiwixLanguageOption(iso639_3: 'ita', name: 'Italiano (Italian)'),
    KiwixLanguageOption(iso639_3: 'nld', name: 'Nederlands (Dutch)'),
    KiwixLanguageOption(iso639_3: 'pol', name: 'Polski (Polish)'),
    KiwixLanguageOption(iso639_3: 'ukr', name: 'Українська (Ukrainian)'),
    KiwixLanguageOption(iso639_3: 'ind', name: 'Bahasa Indonesia'),
    KiwixLanguageOption(iso639_3: 'vie', name: 'Tiếng Việt (Vietnamese)'),
  ];

  /// Kiwix'in desteklediği TÜM dilleri `/catalog/v2/languages` üzerinden çeker.
  Future<List<KiwixLanguageOption>> fetchSupportedLanguages() async {
    final client = _externalClient ?? http.Client();
    try {
      final response = await client.get(
        Uri.parse(_languagesUrl),
        headers: const {'Accept': 'application/atom+xml, application/xml'},
      );
      if (response.statusCode != 200) {
        throw Exception(
          'Kiwix dil listesi alınamadı (HTTP ${response.statusCode})',
        );
      }
      return parseLanguagesXml(response.body);
    } finally {
      if (_externalClient == null) {
        client.close();
      }
    }
  }

  /// `/catalog/v2/languages` OPDS Atom XML gövdesini [KiwixLanguageOption] listesine çevirir.
  List<KiwixLanguageOption> parseLanguagesXml(String xmlBody) {
    final document = XmlDocument.parse(xmlBody);
    final entries = document.findAllElements('entry');
    final languages = <KiwixLanguageOption>[];

    for (final entry in entries) {
      final title = _childText(entry, 'title') ?? '';
      final dcLang = _childTextByLocalName(entry, 'language') ?? '';
      if (dcLang.isEmpty) continue;

      final link = entry.findElements('link').firstOrNull;
      var count = 0;
      if (link != null) {
        for (final attr in link.attributes) {
          if (attr.localName == 'count') {
            count = int.tryParse(attr.value) ?? 0;
            break;
          }
        }
      }

      languages.add(
        KiwixLanguageOption(
          iso639_3: dcLang.trim().toLowerCase(),
          name: title.isNotEmpty ? title : dcLang.toUpperCase(),
          entryCount: count,
        ),
      );
    }

    // En fazla içeriğe sahip diller üstte olacak şekilde sırala.
    languages.sort((a, b) {
      final cmp = b.entryCount.compareTo(a.entryCount);
      if (cmp != 0) return cmp;
      return a.name.compareTo(b.name);
    });
    return languages;
  }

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
    KasaPackageType targetType = KasaPackageType.knowledgeZim,
    String? preferredLanguageCode,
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
      return parseOpdsXml(
        response.body,
        targetType: targetType,
        preferredLanguageCode: preferredLanguageCode,
      );
    } finally {
      if (_externalClient == null) {
        client.close();
      }
    }
  }

  /// Resmi Kiwix acil durum, afet, tıp ve hayatta kalma ZIM arşivlerini
  /// (`Ready.gov`, `Post Disaster Resource Library`, `WikiMed`, `Medicine`, `Survival`)
  /// seçili dilde canlı olarak çeker ve tekilleştirir.
  Future<List<MarketPackage>> fetchSurvivalEntries({
    List<String>? iso639_3Languages,
  }) async {
    final byId = <String, MarketPackage>{};
    final requestedLang =
        (iso639_3Languages != null && iso639_3Languages.length == 1)
            ? iso639_3Languages.first.toLowerCase()
            : null;

    final futures = <Future<List<MarketPackage>>>[
      fetchEntries(
        iso639_3Languages: iso639_3Languages,
        category: 'medicine',
        count: 15,
        targetType: KasaPackageType.survivalPack,
        preferredLanguageCode: requestedLang,
      ).catchError((_) => const <MarketPackage>[]),
      for (final q in const ['wikimed', 'disaster', 'medicine', 'survival', 'first aid'])
        fetchEntries(
          iso639_3Languages: iso639_3Languages,
          query: q,
          count: 12,
          targetType: KasaPackageType.survivalPack,
          preferredLanguageCode: requestedLang,
        ).catchError((_) => const <MarketPackage>[]),
    ];

    final results = await Future.wait(futures);
    for (final list in results) {
      for (final pkg in list) {
        byId.putIfAbsent(pkg.id, () => pkg);
      }
    }
    return byId.values.toList();
  }

  /// Kiwix OPDS v2'den çevrimdışı video ZIM arşivlerini (TED, YouTube, Khan Academy vb.) çeker.
  Future<List<MarketPackage>> fetchVideoEntries({
    List<String>? iso639_3Languages,
  }) async {
    final requestedLang =
        (iso639_3Languages != null && iso639_3Languages.length == 1)
            ? iso639_3Languages.first.toLowerCase()
            : null;
    final byId = <String, MarketPackage>{};

    final futures = <Future<List<MarketPackage>>>[
      fetchEntries(
        iso639_3Languages: iso639_3Languages,
        category: 'ted',
        count: 20,
        targetType: KasaPackageType.videoArchive,
        preferredLanguageCode: requestedLang,
      ).catchError((_) => const <MarketPackage>[]),
      fetchEntries(
        iso639_3Languages: iso639_3Languages,
        query: 'youtube',
        count: 15,
        targetType: KasaPackageType.videoArchive,
        preferredLanguageCode: requestedLang,
      ).catchError((_) => const <MarketPackage>[]),
    ];

    final results = await Future.wait(futures);
    for (final list in results) {
      for (final pkg in list) {
        byId.putIfAbsent(pkg.id, () => pkg);
      }
    }
    return byId.values.toList();
  }

  static bool _isVideoArchive({
    required String title,
    required String summary,
    required String category,
    required String fileName,
  }) {
    final catLower = category.toLowerCase();
    final fileLower = fileName.toLowerCase();
    final titleLower = title.toLowerCase();
    final summaryLower = summary.toLowerCase();

    if (catLower == 'ted' ||
        catLower == 'youtube' ||
        catLower == 'videos' ||
        catLower == 'video') {
      return true;
    }
    if (fileLower.startsWith('ted_') ||
        fileLower.contains('youtube') ||
        fileLower.contains('khanacademy') ||
        fileLower.contains('_video') ||
        fileLower.contains('crashcourse') ||
        fileLower.contains('3blue1brown') ||
        fileLower.contains('kurzgesagt') ||
        fileLower.contains('veritasium')) {
      return true;
    }
    if (titleLower.contains('ted video') ||
        titleLower.contains('ted talk') ||
        titleLower.contains('youtube') ||
        summaryLower.contains('ted videos') ||
        summaryLower.contains('youtube channel')) {
      return true;
    }
    return false;
  }

  /// Kiwix OPDS Atom XML çıktısını [MarketPackage] listesine dönüştürür.
  /// `languageCode` doğrudan ISO 639-3 (`tur`, `eng`, `deu`, `jpn`, ...) olarak saklanır.
  List<MarketPackage> parseOpdsXml(
    String xmlBody, {
    KasaPackageType targetType = KasaPackageType.knowledgeZim,
    String? preferredLanguageCode,
  }) {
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
      final langList = (_childText(entry, 'language') ?? 'eng')
          .split(',')
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toList();
      final rawLang = (preferredLanguageCode != null &&
              langList.contains(preferredLanguageCode))
          ? preferredLanguageCode
          : (langList.isNotEmpty ? langList.first : 'global');

      final flavour = (_childText(entry, 'flavour') ?? '').trim();
      final category = (_childText(entry, 'category') ?? '').trim();
      final updated = (_childText(entry, 'updated') ?? '').trim();
      final version = updated.length >= 10 ? updated.substring(0, 10) : 'latest';

      final lengthAttr = acquisitionLink?.getAttribute('length') ?? '0';
      final sizeBytes = int.tryParse(lengthAttr) ?? 0;

      final uriPath =
          Uri.tryParse(href)?.pathSegments.lastOrNull ?? '$cleanId.zim';
      final fileName = uriPath.endsWith('.meta4')
          ? uriPath.substring(0, uriPath.length - '.meta4'.length)
          : uriPath;

      final displayTitle = _formatTitleWithFlavour(rawTitle, flavour);

      final isVideo = targetType == KasaPackageType.videoArchive ||
          (targetType == KasaPackageType.knowledgeZim &&
              _isVideoArchive(
                title: rawTitle,
                summary: summary,
                category: category,
                fileName: fileName,
              ));

      final resolvedType =
          isVideo ? KasaPackageType.videoArchive : targetType;

      final tags = <String>[
        if (isVideo) 'Video' else 'ZIM',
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
          type: resolvedType,
          languageCode: rawLang.isEmpty ? 'global' : rawLang,
          supportedLanguages: langList,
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

  /// `.meta4` Metalink XML gövdesinden tüm HTTP/HTTPS ayna URL'lerini ve `sha-256` özetini ayıklar.
  /// Hızlı Wikimedia CDN (`dumps.wikimedia.org`) varsa en başa alınır.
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
      final aText = a.innerText.trim();
      final bText = b.innerText.trim();
      final aWiki = aText.contains('dumps.wikimedia.org') ? 0 : 1;
      final bWiki = bText.contains('dumps.wikimedia.org') ? 0 : 1;
      if (aWiki != bWiki) return aWiki.compareTo(bWiki);

      final pa = int.tryParse(a.getAttribute('priority') ?? '999') ?? 999;
      final pb = int.tryParse(b.getAttribute('priority') ?? '999') ?? 999;
      return pa.compareTo(pb);
    });

    final mirrors = <Uri>[];
    for (final el in urlElements) {
      final raw = el.innerText.trim();
      final uri = Uri.tryParse(raw);
      if (uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          !mirrors.contains(uri)) {
        mirrors.add(uri);
      }
    }

    final directUri = mirrors.isNotEmpty ? mirrors.first : fallbackUri;

    return ResolvedMetalink(
      directUrl: directUri,
      mirrorUrls: mirrors.isNotEmpty ? mirrors : [directUri],
      sha256: sha256Hash,
      sizeBytes: sizeBytes,
    );
  }

  String? _childText(XmlElement parent, String tagName) {
    final el = parent.findElements(tagName).firstOrNull;
    return el?.innerText.trim();
  }

  String? _childTextByLocalName(XmlElement parent, String localName) {
    for (final child in parent.childElements) {
      if (child.localName == localName) {
        return child.innerText.trim();
      }
    }
    return null;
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
