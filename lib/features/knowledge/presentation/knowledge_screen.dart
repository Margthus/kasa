import 'package:material_ui/material_ui.dart';

import '../../../core/theme/feature_placeholder_scaffold.dart';

class KnowledgeScreen extends StatelessWidget {
  const KnowledgeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScaffold(
      title: 'Knowledge Base',
      subtitle: 'Çevrimdışı Wikipedia / Kiwix (.zim) arşivleri ve indekslenmiş referans PDF dokümanları.',
      icon: Icons.menu_book_rounded,
      phaseLabel: 'Faz 3 • libzim + pdfrx + SQLite FTS5',
      plannedCapabilities: [
        'C++ libzim native köprüsü ve yerel HTTP sunucu ile ZIM tarama',
        'pdfrx ile hızlı PDF görüntüleme',
        'Arka plan Isolate üzerinde PDF metin çıkarımı ve FTS5 tam metin araması',
      ],
    );
  }
}
