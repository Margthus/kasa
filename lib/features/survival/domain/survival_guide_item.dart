/// Survival Library domain modeli.
class SurvivalGuideItem {
  const SurvivalGuideItem({
    required this.id,
    required this.slug,
    required this.category,
    required this.title,
    required this.bodyMarkdown,
    this.checklistItems = const [],
  });

  final int id;
  final String slug;
  final String category;
  final String title;
  final String bodyMarkdown;
  final List<String> checklistItems;

  /// Markdown içindeki `- [ ] ...` satırlarını etkileşimli kontrol listesi olarak ayıklar.
  static List<String> extractChecklist(String markdown) {
    final items = <String>[];
    for (final rawLine in markdown.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('- [ ] ') || line.startsWith('- [x] ')) {
        items.add(line.substring(6).trim());
      }
    }
    return items;
  }
}
