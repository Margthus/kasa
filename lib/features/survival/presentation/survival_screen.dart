import 'package:material_ui/material_ui.dart';

import '../../../core/theme/feature_placeholder_scaffold.dart';

class SurvivalScreen extends StatelessWidget {
  const SurvivalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScaffold(
      title: 'Survival Library',
      subtitle: 'Acil durumlarda internet olmadan erişilebilen güvenilir ilk yardım ve hayatta kalma rehberleri.',
      icon: Icons.health_and_safety_rounded,
      phaseLabel: 'Faz 2 • Paket Marketi + FTS5',
      plannedCapabilities: [
        'Paket Marketi üzerinden isteğe bağlı indirilen acil durum rehber paketleri',
        'Kategori bazlı hızlı erişim (ilk yardım, su, barınma, haberleşme)',
        'Etkileşimli acil durum kontrol listeleri ve anında tam metin arama',
      ],
    );
  }
}
