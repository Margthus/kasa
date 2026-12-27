import 'package:material_ui/material_ui.dart';

import '../../../core/theme/feature_placeholder_scaffold.dart';

class SystemManagerScreen extends StatelessWidget {
  const SystemManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScaffold(
      title: 'Paket Marketi',
      subtitle: 'İhtiyacına göre AI modelleri, Wikipedia/ZIM arşivleri, offline haritalar ve Survival rehberlerini indir ve yönet.',
      icon: Icons.storefront_rounded,
      phaseLabel: 'Faz 1 • System Manager + Resumable Download + SHA-256',
      plannedCapabilities: [
        'Kategorize edilmiş paket marketi (AI Modelleri, Bilgi Arşivi, Haritalar, Survival)',
        'Arka planda kesintiye dayanıklı (resumable) indirme ve SHA-256 bütünlük doğrulama',
        'Dahili depolama / SD kart alan analizi, paket silme ve cihaz RAM uyumluluk kontrolü',
      ],
    );
  }
}
