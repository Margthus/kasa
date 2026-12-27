enum WaypointCategory {
  general('Genel'),
  meetingPoint('Toplanma'),
  water('Su Kaynağı'),
  shelter('Barınak'),
  medical('Sağlık'),
  danger('Tehlike');

  const WaypointCategory(this.label);
  final String label;
}

class WaypointItem {
  const WaypointItem({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.notes = '',
  });

  final int id;
  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final String notes;

  String get formattedCoords =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}

class OfflineMapPack {
  const OfflineMapPack({
    required this.id,
    required this.name,
    required this.filePath,
    required this.format,
    required this.sizeBytes,
  });

  final String id;
  final String name;
  final String filePath;
  final String format; // pmtiles | mbtiles
  final int sizeBytes;
}

class GpsFix {
  const GpsFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.altitudeMeters,
    required this.headingDegrees,
    required this.speedMps,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final double altitudeMeters;
  final double headingDegrees;
  final double speedMps;
  final DateTime timestamp;

  String get formattedCoords =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}
