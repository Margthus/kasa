import 'package:material_ui/material_ui.dart';

import '../../../core/theme/feature_placeholder_scaffold.dart';

class VaultScreen extends StatelessWidget {
  const VaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScaffold(
      title: 'Personal Vault',
      subtitle: 'Kullanıcının şifreli kişisel notları, acil durum belgeleri ve gizli kayıtları.',
      icon: Icons.lock_rounded,
      phaseLabel: 'Faz 2 • SQLCipher + AES-256 + Android Keystore',
      plannedCapabilities: [
        'Biyometrik / PIN kilidi ile korunan kişisel kasa',
        'SQLCipher üzerinde şifreli not oluşturma ve etiketleme',
        'AES-256 ile şifrelenmiş kişisel PDF ve fotoğraf saklama',
      ],
    );
  }
}
