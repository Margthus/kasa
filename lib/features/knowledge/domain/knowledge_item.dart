enum KnowledgeItemType {
  zim,
  pdf,
}

/// Knowledge Base içindeki bir çevrimdışı ZIM arşivi veya PDF dokümanı.
class KnowledgeItem {
  const KnowledgeItem({
    required this.id,
    required this.title,
    required this.filePath,
    required this.type,
    required this.sizeBytes,
    this.articleCount,
    this.zimVersion,
  });

  final String id;
  final String title;
  final String filePath;
  final KnowledgeItemType type;
  final int sizeBytes;
  final int? articleCount;
  final String? zimVersion;
}
