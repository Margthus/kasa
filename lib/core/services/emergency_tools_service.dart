import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';

class CompassReading {
  const CompassReading({
    required this.heading,
    this.pitch = 0,
    this.roll = 0,
    this.accuracy = 2,
    this.hasSensor = true,
  });

  const CompassReading.initial()
      : heading = 0,
        pitch = 0,
        roll = 0,
        accuracy = 0,
        hasSensor = true;

  factory CompassReading.fromMap(Map<Object?, Object?> map) {
    double asDouble(Object? v) => v is num ? v.toDouble() : 0.0;
    int asInt(Object? v) => v is num ? v.round() : 0;
    return CompassReading(
      heading: asDouble(map['heading']) % 360,
      pitch: asDouble(map['pitch']),
      roll: asDouble(map['roll']),
      accuracy: asInt(map['accuracy']),
      hasSensor: map['hasSensor'] != false,
    );
  }

  final double heading;
  final double pitch;
  final double roll;
  final int accuracy;
  final bool hasSensor;

  int get roundedDegrees => heading.round() % 360;

  String cardinalCode(KasaLanguage lang) {
    const trDirs = ['K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB'];
    const enDirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final index = ((heading + 22.5) % 360) ~/ 45;
    return lang == KasaLanguage.tr ? trDirs[index] : enDirs[index];
  }

  String cardinalFullName(KasaLanguage lang) {
    const trNames = [
      'Kuzey',
      'Kuzeydoğu',
      'Doğu',
      'Güneydoğu',
      'Güney',
      'Güneybatı',
      'Batı',
      'Kuzeybatı',
    ];
    const enNames = [
      'North',
      'Northeast',
      'East',
      'Southeast',
      'South',
      'Southwest',
      'West',
      'Northwest',
    ];
    final index = ((heading + 22.5) % 360) ~/ 45;
    return lang == KasaLanguage.tr ? trNames[index] : enNames[index];
  }
}

class EmergencyToolsService {
  const EmergencyToolsService();

  static const _methodChannel =
      MethodChannel('com.example.kasa/emergency_tools');
  static const _compassChannel = EventChannel('com.example.kasa/compass');

  Future<bool> setTorch(bool enabled) async {
    final result = await _methodChannel.invokeMethod<bool>(
      'setTorch',
      {'enabled': enabled},
    );
    return result ?? false;
  }

  Future<bool> setWhistle(bool enabled) async {
    final result = await _methodChannel.invokeMethod<bool>(
      'setWhistle',
      {'enabled': enabled},
    );
    return result ?? false;
  }

  Future<void> warmUpTts() async {
    try {
      await _methodChannel.invokeMethod<bool>('warmUpTts');
    } catch (_) {}
  }

  Future<String> speak({
    required String text,
    required String locale,
  }) async {
    try {
      final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'speak',
        {'text': text, 'locale': locale},
      );
      return (result?['status'] as String?) ?? 'ok';
    } on MissingPluginException {
      return 'error';
    } on PlatformException {
      return 'error';
    } catch (_) {
      return 'error';
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _methodChannel.invokeMethod<bool>('stopSpeaking');
    } catch (_) {}
  }

  Stream<CompassReading> get compassStream {
    return _compassChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return CompassReading.fromMap(event);
      }
      return const CompassReading.initial();
    });
  }
}

final emergencyToolsServiceProvider = Provider<EmergencyToolsService>((ref) {
  return const EmergencyToolsService();
});

class TorchController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<String?> toggle() async {
    final next = !state;
    try {
      final actual =
          await ref.read(emergencyToolsServiceProvider).setTorch(next);
      state = actual;
      return null;
    } on PlatformException catch (e) {
      return e.message ?? 'Flashlight unavailable';
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> turnOff() async {
    if (!state) return;
    try {
      await ref.read(emergencyToolsServiceProvider).setTorch(false);
    } catch (_) {}
    state = false;
  }
}

final torchControllerProvider =
    NotifierProvider<TorchController, bool>(TorchController.new);

class WhistleController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<String?> toggle() async {
    final next = !state;
    try {
      final actual =
          await ref.read(emergencyToolsServiceProvider).setWhistle(next);
      state = actual;
      return null;
    } on PlatformException catch (e) {
      return e.message ?? 'Whistle unavailable';
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> stop() async {
    if (!state) return;
    try {
      await ref.read(emergencyToolsServiceProvider).setWhistle(false);
    } catch (_) {}
    state = false;
  }
}

final whistleControllerProvider =
    NotifierProvider<WhistleController, bool>(WhistleController.new);

final compassReadingProvider = StreamProvider.autoDispose<CompassReading>((
  ref,
) {
  final service = ref.watch(emergencyToolsServiceProvider);
  return service.compassStream.handleError((_) {});
});
