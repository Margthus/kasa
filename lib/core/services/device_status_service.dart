import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cihazın canlı donanım ve bağlantı telemetrisi (CPU, RAM, depolama, ısı, pil, GPS, mesh).
class DeviceTelemetry {
  const DeviceTelemetry({
    this.cpuPercent,
    this.ramUsedGb,
    this.ramTotalGb,
    this.ramPercent,
    this.storageUsedGb,
    this.storageTotalGb,
    this.storagePercent,
    this.tempCelsius,
    this.batteryPercent,
    this.batteryCharging = false,
    this.gpsStatus = 'STANDBY',
    this.gpsSatellites = 0,
    this.meshPeers = 0,
    this.isOnline = false,
  });

  const DeviceTelemetry.empty({this.meshPeers = 0})
      : cpuPercent = null,
        ramUsedGb = null,
        ramTotalGb = null,
        ramPercent = null,
        storageUsedGb = null,
        storageTotalGb = null,
        storagePercent = null,
        tempCelsius = null,
        batteryPercent = null,
        batteryCharging = false,
        gpsStatus = 'STANDBY',
        gpsSatellites = 0,
        isOnline = false;

  factory DeviceTelemetry.fromMap(
    Map<Object?, Object?> map, {
    int meshPeers = 0,
  }) {
    double? asDouble(Object? v) => v is num ? v.toDouble() : null;
    int? asInt(Object? v) => v is num ? v.round() : null;

    final ramTotal = asDouble(map['ramTotalGb']);
    final storageTotal = asDouble(map['storageTotalGb']);

    return DeviceTelemetry(
      cpuPercent: asInt(map['cpuPercent']),
      ramUsedGb: (ramTotal != null && ramTotal > 0)
          ? asDouble(map['ramUsedGb'])
          : null,
      ramTotalGb: (ramTotal != null && ramTotal > 0) ? ramTotal : null,
      ramPercent: (ramTotal != null && ramTotal > 0)
          ? asInt(map['ramPercent'])
          : null,
      storageUsedGb: (storageTotal != null && storageTotal > 0)
          ? asDouble(map['storageUsedGb'])
          : null,
      storageTotalGb:
          (storageTotal != null && storageTotal > 0) ? storageTotal : null,
      storagePercent: (storageTotal != null && storageTotal > 0)
          ? asDouble(map['storagePercent'])
          : null,
      tempCelsius: asDouble(map['tempCelsius']),
      batteryPercent: asInt(map['batteryPercent']),
      batteryCharging: map['batteryCharging'] == true,
      gpsStatus: (map['gpsStatus'] as String?) ?? 'STANDBY',
      gpsSatellites: asInt(map['gpsSatellites']) ?? 0,
      meshPeers: meshPeers,
      isOnline: map['isOnline'] == true,
    );
  }

  final int? cpuPercent;
  final double? ramUsedGb;
  final double? ramTotalGb;
  final int? ramPercent;
  final double? storageUsedGb;
  final double? storageTotalGb;
  final double? storagePercent;
  final double? tempCelsius;
  final int? batteryPercent;
  final bool batteryCharging;
  final String gpsStatus;
  final int gpsSatellites;
  final int meshPeers;
  final bool isOnline;

  String get cpuText => cpuPercent != null ? '$cpuPercent%' : '--%';

  String get ramText {
    if (ramUsedGb == null || ramTotalGb == null || ramTotalGb! <= 0) {
      return '-- / -- GB';
    }
    return '${ramUsedGb!.toStringAsFixed(1)} / ${ramTotalGb!.toStringAsFixed(1)} GB (${ramPercent ?? 0}%)';
  }

  String get storageText {
    if (storageUsedGb == null ||
        storageTotalGb == null ||
        storageTotalGb! <= 0) {
      return '-- / -- GB';
    }
    return '${storageUsedGb!.toStringAsFixed(1)} / ${storageTotalGb!.toStringAsFixed(1)} GB (${(storagePercent ?? 0).toStringAsFixed(1)}%)';
  }

  String get tempText =>
      tempCelsius != null ? '${tempCelsius!.round()}°C' : '--°C';

  String get batteryText =>
      batteryPercent != null ? '$batteryPercent%' : '--%';

  String get gpsText {
    if (gpsStatus == 'LOCK' && gpsSatellites > 0) {
      return 'LOCK ($gpsSatellites Sats)';
    }
    if (gpsStatus == 'SEARCH' && gpsSatellites > 0) {
      return 'SEARCH ($gpsSatellites Sats)';
    }
    return gpsStatus;
  }

  String meshTextFor(int peers) => '$peers PEERS';

  String get netText => isOnline ? 'ONLINE' : 'OFFLINE';

  DeviceTelemetry copyWith({bool? isOnline}) {
    return DeviceTelemetry(
      cpuPercent: cpuPercent,
      ramUsedGb: ramUsedGb,
      ramTotalGb: ramTotalGb,
      ramPercent: ramPercent,
      storageUsedGb: storageUsedGb,
      storageTotalGb: storageTotalGb,
      storagePercent: storagePercent,
      tempCelsius: tempCelsius,
      batteryPercent: batteryPercent,
      batteryCharging: batteryCharging,
      gpsStatus: gpsStatus,
      gpsSatellites: gpsSatellites,
      meshPeers: meshPeers,
      isOnline: isOnline ?? this.isOnline,
    );
  }
}

class DeviceTelemetryService {
  const DeviceTelemetryService();

  static const _channel = MethodChannel('com.example.kasa/telemetry');
  static const _connectivityChannel =
      EventChannel('com.example.kasa/connectivity');

  Stream<bool> get connectivityChanges {
    return _connectivityChannel
        .receiveBroadcastStream()
        .map((event) => event == true)
        .handleError((_) {});
  }

  Future<DeviceTelemetry> fetch() async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getTelemetry',
      );
      if (raw == null) return const DeviceTelemetry.empty();
      return DeviceTelemetry.fromMap(raw);
    } on MissingPluginException {
      return const DeviceTelemetry.empty();
    } on PlatformException {
      return const DeviceTelemetry.empty();
    } catch (_) {
      return const DeviceTelemetry.empty();
    }
  }
}

final deviceTelemetryServiceProvider = Provider<DeviceTelemetryService>((ref) {
  return const DeviceTelemetryService();
});

final deviceTelemetryProvider = StreamProvider.autoDispose<DeviceTelemetry>((
  ref,
) {
  final service = ref.watch(deviceTelemetryServiceProvider);
  final controller = StreamController<DeviceTelemetry>();
  var latest = const DeviceTelemetry.empty();

  Future<void> poll() async {
    final data = await service.fetch();
    latest = data;
    if (!controller.isClosed) {
      controller.add(data);
    }
  }

  StreamSubscription<bool>? connSub;
  try {
    connSub = service.connectivityChanges.listen(
      (online) {
        if (latest.isOnline != online) {
          latest = latest.copyWith(isOnline: online);
          if (!controller.isClosed) {
            controller.add(latest);
          }
        }
      },
      onError: (_) {},
    );
  } catch (_) {
    // Platform kanalı desteklenmiyorsa yoksay.
  }

  // İlk okuma hemen, ardından her 5 saniyede bir canlı yenileme.
  unawaited(poll());
  final timer = Timer.periodic(const Duration(seconds: 5), (_) {
    unawaited(poll());
  });

  ref.onDispose(() {
    connSub?.cancel();
    timer.cancel();
    controller.close();
  });

  return controller.stream;
});
