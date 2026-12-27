import '../../../core/database/app_database.dart';

class RagSource {
  const RagSource({
    required this.sourceType,
    required this.sourceId,
    required this.title,
    required this.excerpt,
  });

  final String sourceType; // survival_guide | map_waypoint | knowledge_doc
  final String sourceId;
  final String title;
  final String excerpt;

  String get typeBadge => switch (sourceType) {
        'survival_guide' => 'Survival',
        'map_waypoint' => 'Harita Noktası',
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

/// Local AI için tamamen çevrimdışı SQLite FTS5 tabanlı RAG (Retrieval-Augmented Generation) servisi.
///
/// Survival Library rehberlerini, kayıtlı harita noktalarını (`map_waypoint`) ve
/// Knowledge Base belgelerini arar; **Personal Vault (`vault_note`) gizlilik gereği hariç tutulur**.
class OfflineRagService {
  const OfflineRagService({required this.db});

  final AppDatabase db;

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
    'var', 'yok', 'olan', 'olarak', 'kadar', 'sonra', 'önce', 'acil', 'durumda',
    // English
    'the', 'and', 'for', 'with', 'how', 'what', 'when', 'where', 'why', 'who',
    'can', 'could', 'should', 'would', 'is', 'are', 'was', 'were', 'in', 'on',
    'at', 'to', 'of', 'from', 'a', 'an', 'my', 'your', 'do', 'does', 'i',
  };

  static const baseSystemPrompt =
      'You are KASA, a helpful, friendly, and knowledgeable general-purpose assistant. Always answer the user directly and helpfully in the exact same language they use (reply in Turkish when asked in Turkish). Answer everyday questions such as recipes, science, coding, and survival advice freely without refusing.';

  /// Doğal dil sorusundan güvenli FTS5 `OR` sorgusu üretir.
  static String buildSafeFtsQuery(String userQuestion) {
    final cleaned = userQuestion
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ');
    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 3 && !_stopWords.contains(t))
        .toSet()
        .take(6)
        .toList();

    if (tokens.isEmpty) return '';
    return tokens.map((t) => '"$t"*').join(' OR ');
  }

  /// Kullanıcı sorusu için en alakalı çevrimdışı KASA kaynaklarını bulur ve
  /// hızlı prompt işleme için kompakt sistem istemini oluşturur.
  Future<RagContext> retrieve(
    String userQuestion, {
    int maxSources = 2,
    int maxTotalChars = 800,
  }) async {
    final ftsQuery = buildSafeFtsQuery(userQuestion);
    if (ftsQuery.isEmpty) {
      return const RagContext(sources: [], systemPrompt: baseSystemPrompt);
    }

    List<FtsSearchResult> hits;
    try {
      hits = await db.searchFullText(ftsQuery, limit: 12, rawFtsQuery: true);
    } catch (_) {
      return const RagContext(sources: [], systemPrompt: baseSystemPrompt);
    }

    final filtered = hits
        .where((h) => _allowedSourceTypes.contains(h.sourceType))
        .take(maxSources)
        .toList();

    if (filtered.isEmpty) {
      return const RagContext(sources: [], systemPrompt: baseSystemPrompt);
    }

    final sources = <RagSource>[];
    final contextBuffer = StringBuffer();
    var remainingChars = maxTotalChars;

    for (final hit in filtered) {
      if (remainingChars <= 100) break;

      final fullText = await _loadFullBody(hit);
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

    final augmentedPrompt = '''$baseSystemPrompt

Use the following verified local reference notes if they are relevant to the user's question, and mention the source title briefly:

${contextBuffer.toString().trim()}''';

    return RagContext(sources: sources, systemPrompt: augmentedPrompt);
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
