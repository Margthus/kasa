import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';

import '../../../core/database/app_database.dart';
import '../../../core/storage/storage_paths.dart';

class RagSource {
  const RagSource({
    required this.sourceType,
    required this.sourceId,
    required this.title,
    required this.excerpt,
  });

  /// survival_guide | map_waypoint | knowledge_doc | zim_article | pdf_doc
  final String sourceType;
  final String sourceId;
  final String title;
  final String excerpt;

  String get typeBadge => switch (sourceType) {
        'survival_guide' => 'Survival',
        'map_waypoint' => 'Harita Noktası',
        'zim_article' => 'ZIM',
        'pdf_doc' => 'PDF',
        'knowledge_doc' => 'Bilgi Arşivi',
        _ => 'KASA',
      };
}

class RagContext {
  const RagContext({
    required this.sources,
    required this.systemPrompt,
  });

  final List<RagSource> sources;
  final String systemPrompt;

  bool get hasSources => sources.isNotEmpty;
}

/// Local AI için tamamen çevrimdışı hibrit RAG servisi:
/// 1) Kurulu `.zim` (Kiwix) arşivlerinin içi (HTML + gömülü PDF'ler — native `libzim`)
/// 2) Kurulu `.pdf` dosyaları (`pdfrx` metin çıkarma)
/// 3) SQLite FTS5 (`survival_guide`, `map_waypoint`, `knowledge_doc`)
///
/// **Personal Vault (`vault_note`) gizlilik gereği her zaman hariç tutulur.**
class OfflineRagService {
  const OfflineRagService({
    required this.db,
    this.paths,
  });

  final AppDatabase db;
  final StoragePaths? paths;

  static const _kiwixChannel = MethodChannel('com.example.kasa/kiwix');

  static const _allowedSourceTypes = {
    'survival_guide',
    'map_waypoint',
    'knowledge_doc',
  };

  static const _stopWords = <String>{
    // Türkçe
    've', 'veya', 'ile', 'bir', 'bu', 'şu', 'o', 'de', 'da', 'mi', 'mı',
    'mu', 'mü', 'ne', 'nasıl', 'neden', 'niçin', 'nedir', 'hangi', 'kim',
    'için', 'gibi', 'daha', 'çok', 'az', 'en', 'ben', 'sen', 'biz', 'siz',
    'bana', 'sana', 'var', 'yok', 'olan', 'olarak', 'kadar', 'sonra', 'önce',
    'acil', 'durumda', 'planla', 'yap', 'hazırla', 'söyle', 'anlat', 'lütfen',
    // English
    'the', 'and', 'for', 'with', 'how', 'what', 'when', 'where', 'why', 'who',
    'can', 'could', 'should', 'would', 'is', 'are', 'was', 'were', 'in', 'on',
    'at', 'to', 'of', 'from', 'a', 'an', 'my', 'your', 'do', 'does', 'i',
    'please', 'plan', 'give', 'tell', 'make',
  };

  /// Türkçe karakterleri ASCII'ye indirgeyerek yazım hatası / klavye farklarını tolere eder.
  static String _foldTurkish(String input) {
    return input
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }

  /// Türkçe sorularda İngilizce ZIM/PDF arşivlerini de bulabilmek için ASCII-normalize kök eşleştirme.
  static const Map<String, List<String>> _trStemToEn = {
    'yemek': ['food', 'ration', 'storage'],
    'gida': ['food', 'storage', 'nutrition'],
    'besin': ['food', 'nutrition'],
    'stok': ['storage', 'supply', 'food'],
    'erzak': ['food', 'ration', 'storage'],
    'konserve': ['canned', 'canning', 'food'],
    'su': ['water', 'purification', 'filter'],
    'arit': ['water', 'purification', 'filter'],
    'filtre': ['filter', 'water', 'purification'],
    'kaynat': ['boiling', 'water', 'purification'],
    'yardim': ['first aid', 'rescue', 'medical'],
    'yaral': ['injury', 'wound', 'first aid'],
    'yara': ['wound', 'bandage', 'first aid'],
    'kanam': ['bleeding', 'tourniquet', 'wound'],
    'kirik': ['fracture', 'splint', 'first aid'],
    'yanik': ['burn', 'first aid'],
    'deprem': ['earthquake', 'disaster'],
    'enkaz': ['rubble', 'collapse', 'rescue'],
    'sel': ['flood', 'disaster'],
    'yangin': ['fire', 'extinguish'],
    'ates': ['fire', 'spark'],
    'barinak': ['shelter', 'camp'],
    'siginak': ['shelter', 'bunker'],
    'cadir': ['tent', 'shelter'],
    'soguk': ['cold', 'hypothermia'],
    'hipotermi': ['hypothermia', 'cold'],
    'sicak': ['heatstroke', 'dehydration'],
    'ilac': ['medicine', 'medical', 'antibiotic'],
    'enfeksiyon': ['infection', 'antiseptic'],
    'zehir': ['poison', 'toxin'],
    'elektrik': ['power', 'generator', 'battery'],
    'gunes': ['solar', 'panel', 'power'],
    'pil': ['battery', 'power'],
    'radyo': ['radio', 'communication'],
    'iletisim': ['communication', 'radio', 'signal'],
    'pusula': ['compass', 'navigation'],
    'harita': ['map', 'navigation'],
    'tarim': ['garden', 'agriculture', 'crop'],
    'tohum': ['seed', 'garden'],
    'hijyen': ['sanitation', 'hygiene'],
    'tuvalet': ['sanitation', 'latrine'],
    'radyasyon': ['radiation', 'fallout', 'nuclear'],
    'nukleer': ['nuclear', 'fallout', 'radiation'],
  };

  static const baseSystemPrompt =
      'You are KASA, a fast, practical offline assistant. Reply in the exact same language as the user (Turkish for Turkish). Be concise, direct, and immediately actionable—give concrete steps, lists, or answers right away without filler preambles.';

  /// Doğal dil sorusundan anahtar kelimeleri çıkarır.
  static List<String> extractKeywords(String userQuestion) {
    final cleaned = userQuestion
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ');
    return cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 2 && !_stopWords.contains(t))
        .toSet()
        .take(6)
        .toList();
  }

  /// Doğal dil sorusundan güvenli FTS5 `OR` sorgusu üretir.
  static String buildSafeFtsQuery(String userQuestion) {
    final tokens = extractKeywords(userQuestion)
        .where((t) => t.length >= 3)
        .toList();
    if (tokens.isEmpty) return '';
    return tokens.map((t) => '"$t"*').join(' OR ');
  }

  /// ZIM ve PDF araması için hem orijinal hem İngilizce genişletilmiş sorgu listesi üretir.
  static List<String> buildSearchQueries(String userQuestion) {
    final keywords = extractKeywords(userQuestion);
    if (keywords.isEmpty) return const [];

    final queries = <String>[];
    final joinedOrig = keywords.join(' ');
    if (joinedOrig.isNotEmpty) {
      queries.add(joinedOrig);
    }

    // Türkçe -> İngilizce kök eşleştirme (yazım hatası / ı-i / ş-s toleranslı)
    final enTerms = <String>{};
    for (final kw in keywords) {
      final folded = _foldTurkish(kw);
      final direct = _trStemToEn[folded];
      if (direct != null) {
        enTerms.addAll(direct);
      } else {
        for (final entry in _trStemToEn.entries) {
          if (entry.key.length >= 3 && folded.startsWith(entry.key)) {
            enTerms.addAll(entry.value);
          }
        }
      }
    }

    if (enTerms.isNotEmpty) {
      queries.add(enTerms.take(3).join(' '));
      for (final term in enTerms.take(4)) {
        queries.add(term);
      }
    }

    for (final kw in keywords.where((k) => k.length >= 3).take(3)) {
      queries.add(kw);
    }

    return queries.toSet().take(6).toList();
  }

  /// Kullanıcı sorusu için en alakalı çevrimdışı KASA kaynaklarını (ZIM + PDF + FTS5)
  /// bulur ve hızlı prompt işleme için kompakt sistem istemini oluşturur.
  Future<RagContext> retrieve(
    String userQuestion, {
    int maxSources = 2,
    int maxTotalChars = 680,
  }) async {
    final sources = <RagSource>[];
    final contextBuffer = StringBuffer();
    var remainingChars = maxTotalChars;

    final searchQueries = buildSearchQueries(userQuestion);

    // 1) Kurulu ZIM arşivlerinin içi (Knowledge + Survival klasörleri — HTML ve gömülü PDF'ler)
    if (paths != null && searchQueries.isNotEmpty) {
      final zimHits = await _searchInstalledZims(
        searchQueries,
        maxResults: maxSources,
      );
      for (final hit in zimHits) {
        if (sources.length >= maxSources || remainingChars <= 100) break;
        final trimmed = hit.excerpt.length > remainingChars
            ? '${hit.excerpt.substring(0, remainingChars)}...'
            : hit.excerpt;
        remainingChars -= trimmed.length;
        sources.add(hit);
        contextBuffer.writeln('[${hit.typeBadge}: ${hit.title}]\n$trimmed\n');
      }
    }

    // 2) Bağımsız PDF dosyaları (Knowledge + Survival klasörleri)
    if (paths != null &&
        searchQueries.isNotEmpty &&
        sources.length < maxSources &&
        remainingChars > 120) {
      final pdfHits = await _searchStandalonePdfs(
        searchQueries,
        maxResults: maxSources - sources.length,
      );
      for (final hit in pdfHits) {
        if (sources.length >= maxSources || remainingChars <= 100) break;
        final trimmed = hit.excerpt.length > remainingChars
            ? '${hit.excerpt.substring(0, remainingChars)}...'
            : hit.excerpt;
        remainingChars -= trimmed.length;
        sources.add(hit);
        contextBuffer.writeln('[${hit.typeBadge}: ${hit.title}]\n$trimmed\n');
      }
    }

    // 3) SQLite FTS5 (Survival Library rehberleri, Harita Noktaları, Bilgi Arşivi)
    if (sources.length < maxSources && remainingChars > 100) {
      final ftsQuery = buildSafeFtsQuery(userQuestion);
      if (ftsQuery.isNotEmpty) {
        try {
          final hits = await db.searchFullText(
            ftsQuery,
            limit: 10,
            rawFtsQuery: true,
          );
          final filtered = hits
              .where((h) => _allowedSourceTypes.contains(h.sourceType))
              .take(maxSources - sources.length)
              .toList();

          for (final hit in filtered) {
            if (remainingChars <= 100) break;
            final fullText = await _loadFullBody(hit);
            if (fullText.trim().isEmpty) continue;
            final trimmedBody = fullText.length > remainingChars
                ? '${fullText.substring(0, remainingChars)}...'
                : fullText;
            remainingChars -= trimmedBody.length;

            final source = RagSource(
              sourceType: hit.sourceType,
              sourceId: hit.sourceId,
              title: hit.title,
              excerpt: hit.snippet.isNotEmpty ? hit.snippet : trimmedBody,
            );
            sources.add(source);
            contextBuffer.writeln(
              '[${source.typeBadge}: ${source.title}]\n$trimmedBody\n',
            );
          }
        } catch (_) {}
      }
    }

    if (sources.isEmpty) {
      return const RagContext(sources: [], systemPrompt: baseSystemPrompt);
    }

    final augmentedPrompt = '''$baseSystemPrompt

Use these local offline reference notes if helpful and cite the source title briefly:

${contextBuffer.toString().trim()}''';

    return RagContext(sources: sources, systemPrompt: augmentedPrompt);
  }

  Future<List<RagSource>> _searchInstalledZims(
    List<String> queries, {
    required int maxResults,
  }) async {
    final zimPaths = await _collectFilesByExtension('.zim');
    if (zimPaths.isEmpty) return const [];

    try {
      final raw = await _kiwixChannel.invokeMethod<List<Object?>>(
        'searchZims',
        {
          'zimPaths': zimPaths,
          'queries': queries,
          'maxResults': maxResults,
        },
      );
      if (raw == null || raw.isEmpty) return const [];

      final results = <RagSource>[];
      final queryTokens = queries
          .expand((q) => q.toLowerCase().split(RegExp(r'\s+')))
          .where((t) => t.length >= 3)
          .toSet();

      for (final item in raw) {
        if (item is! Map) continue;
        final title = (item['title'] as String?)?.trim() ?? '';
        final zimTitle = (item['zimTitle'] as String?)?.trim() ?? 'ZIM';
        final path = (item['path'] as String?)?.trim() ?? '';
        final mime = (item['mimetype'] as String?)?.toLowerCase() ?? '';
        var excerpt = (item['excerpt'] as String?)?.trim() ?? '';
        final pdfTempPath = (item['pdfTempPath'] as String?)?.trim() ?? '';

        // Eğer ZIM içindeki eşleşen kaynak bir PDF ise pdfrx ile gerçek metnini çıkar!
        if (mime.contains('application/pdf') && pdfTempPath.isNotEmpty) {
          final pdfText = await _extractRelevantPdfText(
            pdfTempPath,
            queryTokens,
            maxChars: 520,
          );
          if (pdfText.isNotEmpty) {
            excerpt = pdfText;
          }
          // Geçici PDF dosyasını temizle
          try {
            final tmp = File(pdfTempPath);
            if (await tmp.exists()) await tmp.delete();
          } catch (_) {}
        }

        if (excerpt.isEmpty) {
          excerpt = '$title ($zimTitle)';
        }

        final displayTitle = title.isNotEmpty ? title : zimTitle;
        results.add(
          RagSource(
            sourceType:
                mime.contains('application/pdf') ? 'pdf_doc' : 'zim_article',
            sourceId: path.isNotEmpty ? path : displayTitle,
            title: displayTitle,
            excerpt: excerpt,
          ),
        );
      }
      return results;
    } catch (_) {
      return const [];
    }
  }

  Future<List<RagSource>> _searchStandalonePdfs(
    List<String> queries, {
    required int maxResults,
  }) async {
    final pdfPaths = await _collectFilesByExtension('.pdf');
    if (pdfPaths.isEmpty) return const [];

    final tokens = queries
        .expand((q) => q.toLowerCase().split(RegExp(r'\s+')))
        .where((t) => t.length >= 3)
        .toSet();
    if (tokens.isEmpty) return const [];

    // Önce dosya adı eşleşen PDF'leri öne al
    pdfPaths.sort((a, b) {
      final aMatch = tokens.any((t) => p.basename(a).toLowerCase().contains(t))
          ? 0
          : 1;
      final bMatch = tokens.any((t) => p.basename(b).toLowerCase().contains(t))
          ? 0
          : 1;
      return aMatch.compareTo(bMatch);
    });

    final results = <RagSource>[];
    for (final pdfPath in pdfPaths.take(4)) {
      if (results.length >= maxResults) break;
      final title = p.basenameWithoutExtension(pdfPath).replaceAll('_', ' ');
      final titleMatches = tokens.any((t) => title.toLowerCase().contains(t));
      final excerpt = await _extractRelevantPdfText(
        pdfPath,
        tokens,
        requireTokenMatch: !titleMatches,
        maxChars: 500,
      );
      if (excerpt.isEmpty) continue;
      results.add(
        RagSource(
          sourceType: 'pdf_doc',
          sourceId: p.basename(pdfPath),
          title: title,
          excerpt: excerpt,
        ),
      );
    }
    return results;
  }

  Future<String> _extractRelevantPdfText(
    String filePath,
    Set<String> queryTokens, {
    bool requireTokenMatch = false,
    int maxChars = 520,
  }) async {
    PdfDocument? doc;
    try {
      doc = await PdfDocument.openFile(filePath);
      final maxPages = doc.pages.length < 6 ? doc.pages.length : 6;
      String? fallbackText;

      for (var i = 0; i < maxPages; i++) {
        final rawText = await doc.pages[i].loadText();
        final text = (rawText?.fullText ?? '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (text.length < 30) continue;

        fallbackText ??= text;
        final lower = text.toLowerCase();
        for (final token in queryTokens) {
          final idx = lower.indexOf(token);
          if (idx >= 0) {
            final start = (idx - 120).clamp(0, text.length);
            final end = (start + maxChars).clamp(0, text.length);
            return text.substring(start, end).trim();
          }
        }
      }

      if (!requireTokenMatch && fallbackText != null) {
        return fallbackText.length > maxChars
            ? fallbackText.substring(0, maxChars).trim()
            : fallbackText;
      }
      return '';
    } catch (_) {
      return '';
    } finally {
      try {
        await doc?.dispose();
      } catch (_) {}
    }
  }

  Future<List<String>> _collectFilesByExtension(String ext) async {
    final pths = paths;
    if (pths == null) return const [];
    final dirs = [pths.zimDir, pths.survivalDir];
    final files = <String>[];
    for (final dir in dirs) {
      if (!await dir.exists()) continue;
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.toLowerCase().endsWith(ext)) {
          files.add(entity.path);
        }
      }
    }
    return files;
  }

  Future<String> _loadFullBody(FtsSearchResult hit) async {
    if (hit.sourceType == 'survival_guide') {
      final guide = await (db.select(db.survivalGuides)
            ..where((t) => t.slug.equals(hit.sourceId)))
          .getSingleOrNull();
      if (guide != null) return guide.bodyMarkdown;
    } else if (hit.sourceType == 'map_waypoint') {
      final id = int.tryParse(hit.sourceId);
      if (id != null) {
        final wp = await (db.select(db.mapWaypoints)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (wp != null) {
          return '${wp.name} (${wp.category}) • Koordinat: ${wp.latitude.toStringAsFixed(5)}, ${wp.longitude.toStringAsFixed(5)}${wp.notes.isNotEmpty ? ' • Not: ${wp.notes}' : ''}';
        }
      }
    }
    return hit.snippet;
  }
}
