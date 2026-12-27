import 'package:geolocator/geolocator.dart';

import '../domain/waypoint_item.dart';

/// Android konum servisleri (`geolocator`) üzerinden çevrimdışı GPS sabitleme servisi.
class GpsService {
  Future<GpsFix> getCurrentFix() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const GpsException(
        'Konum servisi (GPS) kapalı. Lütfen cihaz ayarlarından GPS\'i açın.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const GpsException('Konum izni reddedildi.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const GpsException(
        'Konum izni kalıcı olarak engellendi. Uygulama ayarlarından izin verin.',
      );
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    return GpsFix(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracyMeters: pos.accuracy,
      altitudeMeters: pos.altitude,
      headingDegrees: pos.heading,
      speedMps: pos.speed,
      timestamp: pos.timestamp,
    );
  }
}

class GpsException implements Exception {
  const GpsException(this.message);
  final String message;

  @override
  String toString() => message;
}
