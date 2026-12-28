import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/downloads/download_package.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/kasa_theme.dart';
import '../../system_manager/domain/market_package.dart';
import '../../system_manager/presentation/system_manager_controller.dart';
import '../data/maps_repository.dart';
import '../domain/waypoint_item.dart';
import 'maps_controller.dart';

class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  MapController? _mapController;

  // Varsayılan başlangıç kamerası (Türkiye / Avrupa merkezi).
  static const _defaultCenter = Geographic(lon: 32.8597, lat: 39.9334);
  Geographic _cameraCenter = _defaultCenter;
  double _cameraZoom = 5.5;

  MapStyle _resolveStyle(MapsState state) {
    final isLight = state.mapTheme == MapThemeMode.light;
    final activePack = state.activePack;
    if (activePack != null) {
      final repo = ref.read(mapsRepositoryProvider).asData?.value;
      if (repo != null) {
        return MapStyle.json(
          repo.buildOfflineStyleJson(activePack, isLight: isLight),
        );
      }
    }
    return MapStyle.url(
      isLight
          ? MapsRepository.defaultOnlineLightStyleUrl
          : MapsRepository.defaultOnlineDarkStyleUrl,
    );
  }

  void _captureCameraBeforeReload() {
    final cam = _mapController?.camera;
    if (cam != null) {
      _cameraCenter = cam.center;
      _cameraZoom = cam.zoom;
    }
  }

  Future<void> _flyTo(double lat, double lon, {double zoom = 14}) async {
    await _mapController?.animateCamera(
      CameraUpdate.position(
        center: Geographic(lon: lon, lat: lat),
        zoom: zoom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mapsControllerProvider);
    final controller = ref.read(mapsControllerProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final style = _resolveStyle(state);
    final isLightMap = state.mapTheme == MapThemeMode.light;

    final waypointFeatures = state.waypoints
        .map(
          (w) => Feature(
            geometry: Point(Geographic(lon: w.longitude, lat: w.latitude)),
            properties: {'name': w.name, 'category': w.category},
          ),
        )
        .toList();

    final gpsFeatures = state.gpsFix == null
        ? const <Feature<Point>>[]
        : [
            Feature(
              geometry: Point(
                Geographic(
                  lon: state.gpsFix!.longitude,
                  lat: state.gpsFix!.latitude,
                ),
              ),
            ),
          ];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Offline Maps'),
        actions: [
          IconButton(
            tooltip: '${s.mapsWaypointsTooltip} (${state.waypoints.length})',
            icon: Badge(
              isLabelVisible: state.waypoints.isNotEmpty,
              label: Text('${state.waypoints.length}'),
              child: const Icon(Icons.bookmark_rounded),
            ),
            onPressed: () =>
                _openWaypointsSheet(context, state, controller, s),
          ),
          IconButton(
            tooltip: s.mapsLayersTitle,
            icon: const Icon(Icons.layers_rounded),
            onPressed: () => _openPacksSheet(context, state, controller, s),
          ),
          IconButton(
            tooltip: s.mapsSettingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () =>
                _openMapSettingsSheet(context, state, controller, s),
          ),
        ],
      ),
      body: Stack(
        children: [
          MapLibreMap(
            key: ValueKey(
              '${state.activePack?.id ?? 'online'}_${state.mapTheme.name}',
            ),
            options: MapOptions(
              style: style,
              initCamera: CameraUpdate.position(
                center: _cameraCenter,
                zoom: _cameraZoom,
              ),
              loadColor: isLightMap
                  ? const Color(0xFFF4F5F7)
                  : KasaTheme.darkBackground,
            ),
            onMapCreated: (c) => _mapController = c,
            onLongClick: (event) {
              final pt = event.point;
              _showAddWaypointDialog(
                context,
                controller,
                latitude: pt.lat,
                longitude: pt.lon,
              );
            },
            layers: [
              CircleLayer(
                points: waypointFeatures,
                color: const .literal(KasaTheme.rustOrange),
                radius: const .literal(9),
                strokeColor: const .literal(Colors.white),
                strokeWidth: const .literal(2),
              ),
              CircleLayer(
                points: gpsFeatures,
                color: const .literal(KasaTheme.tacticalTeal),
                radius: const .literal(10),
                strokeColor: const .literal(Colors.white),
                strokeWidth: const .literal(2.5),
              ),
            ],
          ),

          // Sağ Alt Aksiyon Butonları (GPS & Waypoint Ekle)
          Positioned(
            right: 16,
            bottom: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'add_waypoint_fab',
                  tooltip: 'Nokta Kaydet',
                  onPressed: () {
                    final fix = state.gpsFix;
                    final center = _mapController?.camera?.center;
                    _showAddWaypointDialog(
                      context,
                      controller,
                      latitude: fix?.latitude ?? center?.lat ?? _defaultCenter.lat,
                      longitude:
                          fix?.longitude ?? center?.lon ?? _defaultCenter.lon,
                    );
                  },
                  child: const Icon(Icons.add_location_alt_rounded),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: 'gps_locate_fab',
                  tooltip: 'Konumumu Bul (GPS)',
                  onPressed: state.isLocating
                      ? null
                      : () async {
                          final fix = await controller.locateMe();
                          if (fix != null) {
                            await _flyTo(fix.latitude, fix.longitude, zoom: 15);
                          }
                        },
                  child: state.isLocating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddWaypointDialog(
    BuildContext context,
    MapsController controller, {
    required double latitude,
    required double longitude,
  }) async {
    final result = await showDialog<_WaypointDraft>(
      context: context,
      builder: (ctx) => _AddWaypointDialog(
        latitude: latitude,
        longitude: longitude,
      ),
    );

    if (result == null) return;

    final currentCount = ref.read(mapsControllerProvider).waypoints.length;
    final finalName = result.name.isNotEmpty
        ? result.name
        : '${result.category.label} #${currentCount + 1}';

    final error = await controller.addWaypoint(
      name: finalName,
      category: result.category.label,
      latitude: latitude,
      longitude: longitude,
      notes: result.notes,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ?? 'Nokta kaydedildi: $finalName',
          ),
        ),
      );
    }
  }

  Future<void> _openWaypointsSheet(
    BuildContext context,
    MapsState state,
    MapsController controller,
    AppStrings s,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${s.mapsWaypointsTooltip} (${state.waypoints.length})',
              style: Theme.of(ctx)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (state.waypoints.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    s.mapsNoWaypoints,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: state.waypoints.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final w = state.waypoints[i];
                    return ListTile(
                      leading: Icon(
                        Icons.place_rounded,
                        color: Theme.of(ctx).colorScheme.primary,
                      ),
                      title: Text(w.name),
                      subtitle: Text('${w.category} • ${w.formattedCoords}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          await controller.deleteWaypoint(w.id);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _flyTo(w.latitude, w.longitude, zoom: 15);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPacksSheet(
    BuildContext context,
    MapsState state,
    MapsController controller,
    AppStrings s,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.mapsLayersTitle,
              style: Theme.of(ctx)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.public_rounded),
              title: Text(s.mapsDefaultLayer),
              subtitle: Text(s.mapsDefaultLayerSub),
              trailing: state.activePack == null
                  ? Icon(
                      Icons.check_rounded,
                      color: Theme.of(ctx).colorScheme.primary,
                    )
                  : null,
              onTap: () {
                _captureCameraBeforeReload();
                controller.selectPack(null);
                Navigator.of(ctx).pop();
              },
            ),
            ...state.offlinePacks.map(
              (pack) => ListTile(
                leading: const Icon(Icons.offline_pin_rounded),
                title: Text(pack.name),
                subtitle: Text(
                  '${pack.format.toUpperCase()} • ${formatBytes(pack.sizeBytes)}',
                ),
                trailing: state.activePack?.id == pack.id
                    ? Icon(
                        Icons.check_rounded,
                        color: Theme.of(ctx).colorScheme.primary,
                      )
                    : null,
                onTap: () {
                  _captureCameraBeforeReload();
                  controller.selectPack(pack);
                  Navigator.of(ctx).pop();
                },
              ),
            ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      await controller.importMapPack();
                    },
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: const Text('PMTiles / MBTiles Ekle'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      ref
                          .read(systemManagerControllerProvider.notifier)
                          .setCategory(KasaPackageType.offlineMap);
                      context.push('/system-manager');
                    },
                    icon: const Icon(Icons.storefront_rounded, size: 18),
                    label: const Text('Market'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openMapSettingsSheet(
    BuildContext context,
    MapsState state,
    MapsController controller,
    AppStrings s,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) {
        final colorScheme = Theme.of(ctx).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.mapsThemeTitle,
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(Icons.dark_mode_rounded),
                title: Text(s.mapsThemeDark),
                subtitle: Text(s.mapsThemeDarkSub),
                trailing: state.mapTheme == MapThemeMode.dark
                    ? Icon(Icons.check_circle_rounded, color: colorScheme.primary)
                    : null,
                onTap: () {
                  _captureCameraBeforeReload();
                  controller.setMapTheme(MapThemeMode.dark);
                  Navigator.of(ctx).pop();
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(Icons.light_mode_rounded),
                title: Text(s.mapsThemeLight),
                subtitle: Text(s.mapsThemeLightSub),
                trailing: state.mapTheme == MapThemeMode.light
                    ? Icon(Icons.check_circle_rounded, color: colorScheme.primary)
                    : null,
                onTap: () {
                  _captureCameraBeforeReload();
                  controller.setMapTheme(MapThemeMode.light);
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WaypointDraft {
  const _WaypointDraft({
    required this.name,
    required this.category,
    required this.notes,
  });

  final String name;
  final WaypointCategory category;
  final String notes;
}

class _AddWaypointDialog extends StatefulWidget {
  const _AddWaypointDialog({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;

  @override
  State<_AddWaypointDialog> createState() => _AddWaypointDialogState();
}

class _AddWaypointDialogState extends State<_AddWaypointDialog> {
  final _nameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  var _selectedCategory = WaypointCategory.meetingPoint;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nokta Kaydet (Waypoint)'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.latitude.toStringAsFixed(5)}, ${widget.longitude.toStringAsFixed(5)}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nokta Adı (örn: Su Kaynağı, Toplanma Alanı)',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: WaypointCategory.values.map((cat) {
                return ChoiceChip(
                  label: Text(cat.label),
                  selected: _selectedCategory == cat,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Not (opsiyonel)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              _WaypointDraft(
                name: _nameCtrl.text.trim(),
                category: _selectedCategory,
                notes: _notesCtrl.text.trim(),
              ),
            );
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
