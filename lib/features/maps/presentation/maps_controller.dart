import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/gps_service.dart';
import '../data/maps_repository.dart';
import '../domain/waypoint_item.dart';

final gpsServiceProvider = Provider<GpsService>((ref) => GpsService());

final mapsRepositoryProvider = FutureProvider<MapsRepository?>((ref) async {
  try {
    final db = await ref.watch(appDatabaseProvider.future);
    final paths = await ref.watch(storagePathsProvider.future);
    return MapsRepository(db: db, mapsDir: paths.mapsDir);
  } catch (_) {
    return null;
  }
});

enum MapThemeMode {
  dark,
  light,
}

class MapsState {
  const MapsState({
    this.waypoints = const [],
    this.offlinePacks = const [],
    this.activePack,
    this.gpsFix,
    this.isLocating = false,
    this.gpsError,
    this.mapTheme = MapThemeMode.dark,
  });

  final List<WaypointItem> waypoints;
  final List<OfflineMapPack> offlinePacks;
  final OfflineMapPack? activePack;
  final GpsFix? gpsFix;
  final bool isLocating;
  final String? gpsError;
  final MapThemeMode mapTheme;

  MapsState copyWith({
    List<WaypointItem>? waypoints,
    List<OfflineMapPack>? offlinePacks,
    OfflineMapPack? activePack,
    bool clearActivePack = false,
    GpsFix? gpsFix,
    bool? isLocating,
    String? gpsError,
    bool clearGpsError = false,
    MapThemeMode? mapTheme,
  }) {
    return MapsState(
      waypoints: waypoints ?? this.waypoints,
      offlinePacks: offlinePacks ?? this.offlinePacks,
      activePack: clearActivePack ? null : (activePack ?? this.activePack),
      gpsFix: gpsFix ?? this.gpsFix,
      isLocating: isLocating ?? this.isLocating,
      gpsError: clearGpsError ? null : (gpsError ?? this.gpsError),
      mapTheme: mapTheme ?? this.mapTheme,
    );
  }
}

class MapsController extends Notifier<MapsState> {
  @override
  MapsState build() {
    Future.microtask(loadAll);
    return const MapsState();
  }

  Future<void> loadAll() async {
    final repo = await ref.read(mapsRepositoryProvider.future);
    if (repo == null) return;

    final waypoints = await repo.getAllWaypoints();
    final packs = await repo.listOfflinePacks();

    state = state.copyWith(
      waypoints: waypoints,
      offlinePacks: packs,
      activePack: state.activePack ?? (packs.isNotEmpty ? packs.first : null),
    );
  }

  Future<GpsFix?> locateMe() async {
    state = state.copyWith(isLocating: true, clearGpsError: true);
    try {
      final fix = await ref.read(gpsServiceProvider).getCurrentFix();
      state = state.copyWith(gpsFix: fix, isLocating: false);
      return fix;
    } catch (e) {
      state = state.copyWith(
        isLocating: false,
        gpsError: e.toString(),
      );
      return null;
    }
  }

  Future<String?> addWaypoint({
    required String name,
    required String category,
    required double latitude,
    required double longitude,
    String notes = '',
  }) async {
    try {
      final repo = await ref.read(mapsRepositoryProvider.future);
      if (repo == null) {
        return 'Veritabanı henüz hazır değil. Tekrar deneyin.';
      }
      await repo.addWaypoint(
        name: name,
        category: category,
        latitude: latitude,
        longitude: longitude,
        notes: notes,
      );
      await loadAll();
      return null;
    } catch (e) {
      return 'Nokta kaydedilemedi: $e';
    }
  }

  Future<void> deleteWaypoint(int id) async {
    final repo = await ref.read(mapsRepositoryProvider.future);
    if (repo == null) return;
    await repo.deleteWaypoint(id);
    await loadAll();
  }

  void selectPack(OfflineMapPack? pack) {
    if (pack == null) {
      state = state.copyWith(clearActivePack: true);
    } else {
      state = state.copyWith(activePack: pack);
    }
  }

  void setMapTheme(MapThemeMode theme) {
    if (state.mapTheme == theme) return;
    state = state.copyWith(mapTheme: theme);
  }

  Future<void> importMapPack() async {
    final repo = await ref.read(mapsRepositoryProvider.future);
    if (repo == null) return;

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pmtiles', 'mbtiles'],
    );
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) return;

    final pack = await repo.importLocalPack(File(path));
    await loadAll();
    selectPack(pack);
  }
}

final mapsControllerProvider =
    NotifierProvider<MapsController, MapsState>(MapsController.new);
