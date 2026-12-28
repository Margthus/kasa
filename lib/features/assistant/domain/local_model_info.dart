class LocalModelInfo {
  const LocalModelInfo({
    required this.id,
    required this.name,
    required this.filePath,
    required this.sizeBytes,
  });

  final String id;
  final String name;
  final String filePath;
  final int sizeBytes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocalModelInfo &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          filePath == other.filePath;

  @override
  int get hashCode => Object.hash(id, filePath);
}

class AssistantMessage {
  const AssistantMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.modelName,
    required this.createdAt,
  });

  final int id;
  final String role; // user | assistant | system
  final String content;
  final String modelName;
  final DateTime createdAt;

  bool get isUser => role == 'user';
}

class DeviceGpuSummary {
  const DeviceGpuSummary({
    required this.vulkanSupported,
    required this.gpuName,
    required this.freeRamMb,
    required this.recommendedGpuLayers,
  });

  final bool vulkanSupported;
  final String gpuName;
  final int freeRamMb;
  final int recommendedGpuLayers;

  String get displayBadge {
    final isMali = gpuName.toLowerCase().contains('mali');
    final accel = vulkanSupported && recommendedGpuLayers > 0 && !isMali
        ? 'Vulkan ($gpuName)'
        : 'CPU ARM64 NEON (4T)';
    return '$accel • Boş RAM: $freeRamMb MB';
  }
}
