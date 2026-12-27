import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cihazın temel çalışma modu (offline-first varsayılan).
class DeviceStatus {
  const DeviceStatus({
    required this.offlineReady,
    required this.encryptedDbActive,
  });

  final bool offlineReady;
  final bool encryptedDbActive;
}

final deviceStatusProvider = Provider<DeviceStatus>((ref) {
  return const DeviceStatus(
    offlineReady: true,
    encryptedDbActive: true,
  );
});
