import 'package:material_ui/material_ui.dart';

import '../../../core/theme/feature_placeholder_scaffold.dart';

class MapsScreen extends StatelessWidget {
  const MapsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScaffold(
      title: 'Offline Maps',
      subtitle: 'MapLibre ve OpenStreetMap vektör paketleriyle tam çevrimdışı harita ve GPS.',
      icon: Icons.map_rounded,
      phaseLabel: 'Faz 4 • MapLibre + PMTiles / MBTiles',
      plannedCapabilities: [
        'PMTiles / MBTiles vektör harita paketlerini çevrimdışı görüntüleme',
        'Canlı GPS konumu, koordinat kopyalama ve pusula',
        'Kişisel waypoint / acil durum toplanma noktası kaydetme',
      ],
    );
  }
}
