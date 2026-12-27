/// Uygulama genelindeki tüm aramalar için Türkçe uyumlu normalizasyon,
/// önek (prefix) FTS5 sorgusu üretimi ve kısmi eşleştirme yardımcıları.
class SearchQueryHelper {
  const SearchQueryHelper._();

  /// Türkçe büyük/küçük harf (İ/I/ı/i) ve aksan (ç/ğ/ö/ş/ü) farklarını gidererek
  /// aramaya uygun sadeleştirilmiş metin üretir.
  static String normalize(String input) {
    if (input.isEmpty) return '';
    final buffer = StringBuffer();
    final lower = input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase();

    for (final rune in lower.runes) {
      switch (rune) {
        case 0x0307: // combining dot above (İ -> i + \u0307)
          continue;
        case 0x0131: // ı
          buffer.write('i');
        case 0x00E7: // ç
          buffer.write('c');
        case 0x011F: // ğ
          buffer.write('g');
        case 0x00F6: // ö
          buffer.write('o');
        case 0x015F: // ş
          buffer.write('s');
        case 0x00FC: // ü
          buffer.write('u');
        default:
          buffer.writeCharCode(rune);
      }
    }
    return buffer.toString().trim();
  }

  /// Kullanıcı girdisini harf/rakam parçalarına böler (1+ karakter dahil).
  static List<String> tokenize(String input) {
    final cleaned = input.replaceAll(
      RegExp(r'[^\p{L}\p{N}\s]', unicode: true),
      ' ',
    );
    return cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  /// Normalize edilmiş arama parçacıkları üretir.
  static List<String> normalizedTokens(String input) {
    return tokenize(normalize(input));
  }

  /// Kullanıcı sorgusundan güvenli FTS5 önek (`"token"*`) sorgusu üretir.
  ///
  /// Örnek: `su ar` -> `"su"* "ar"*`
  static String buildFtsPrefixQuery(String input) {
    final tokens = tokenize(input.toLowerCase()).take(8).toList();
    if (tokens.isEmpty) return '';
    return tokens.map((t) => '"${t.replaceAll('"', '')}"*').join(' ');
  }

  /// Sorgudaki tüm parçacıkların verilen alanların herhangi bir yerinde
  /// (kelime başı, ortası veya sonu fark etmeksizin) geçip geçmediğini kontrol eder.
  static bool matchesAllTokens(String query, Iterable<String> fields) {
    final tokens = normalizedTokens(query);
    if (tokens.isEmpty) return true;

    final haystack = fields.map(normalize).join(' ');
    for (final token in tokens) {
      if (!haystack.contains(token)) return false;
    }
    return true;
  }

  /// FTS5 dışı kısmi eşleşmelerde kullanıcıya gösterilecek kısa özet çıkarır.
  static String buildExcerpt(String body, String query, {int maxLength = 120}) {
    final compact = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.isEmpty) return '';
    if (compact.length <= maxLength) return compact;

    final tokens = normalizedTokens(query);
    final normBody = normalize(compact);
    var matchIdx = -1;
    for (final token in tokens) {
      final idx = normBody.indexOf(token);
      if (idx >= 0) {
        matchIdx = idx;
        break;
      }
    }

    if (matchIdx <= 20 || matchIdx >= compact.length) {
      return '${compact.substring(0, maxLength)}...';
    }

    final start = (matchIdx - 24).clamp(0, compact.length - 1);
    final end = (start + maxLength).clamp(start, compact.length);
    final prefix = start > 0 ? '...' : '';
    final suffix = end < compact.length ? '...' : '';
    return '$prefix${compact.substring(start, end)}$suffix';
  }
}
