import 'package:material_ui/material_ui.dart';

import '../../../core/theme/feature_placeholder_scaffold.dart';

class AssistantScreen extends StatelessWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholderScaffold(
      title: 'Local AI',
      subtitle: 'İnternet bağlantısı olmadan cihaz üzerinde çalışan GGUF tabanlı yapay zekâ asistanı.',
      icon: Icons.memory_rounded,
      phaseLabel: 'Faz 5 • llama.cpp (Dart FFI + Isolate)',
      plannedCapabilities: [
        '1B–3B Q4_K_M GGUF modellerinin yerel çalıştırılması',
        'Vulkan hızlandırma ve RAM/LMK güvenlik koruması',
        'Streaming yanıtlar ve şifreli sohbet geçmişi',
        'Faz 6: Bilgi bankası ve Survival rehberlerinden kaynaklı RAG yanıtları',
      ],
    );
  }
}
