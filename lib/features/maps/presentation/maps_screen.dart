import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/downloads/download_package.dart';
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

  MapStyle _resolveStyle(MapsState state) {
    final activePack = state.activePack;
    if (activePack != null) {
      final repo = ref.read(mapsRepositoryProvider).asData?.value;
      if (repo != null) {
        return MapStyle.json(repo.buildOfflineStyleJson(activePack));
      }
    }
    return const MapStyle.url(MapsRepository.defaultOnlineDarkStyleUrl);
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
    final colorScheme = Theme.of(context).colorScheme;
    final style = _resolveStyle(state);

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
            tooltip: 'Kayıtlı Noktalar (${state.waypoints.length})',
            icon: Badge(
              isLabelVisible: state.waypoints.isNotEmpty,
              label: Text('${state.waypoints.length}'),
              child: const Icon(Icons.bookmark_rounded),
            ),
            onPressed: () => _openWaypointsSheet(context, state, controller),
          ),
          IconButton(
            tooltip: 'Harita Paketleri',
            icon: const Icon(Icons.layers_rounded),
            onPressed: () => _openPacksSheet(context, state, controller),
          ),
        ],
      ),
      body: Stack(
        children: [
          MapLibreMap(
            options: MapOptions(
              style: style,
              initCamera: const CameraUpdate.position(
                center: _defaultCenter,
                zoom: 5.5,
              ),
              loadColor: KasaTheme.darkBackground,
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

          // Üst GPS & Aktif Harita HUD Kartı
          Positioned(
            top: 12,
            left: 12,
            right: 64,
            child: Card(
              color: colorScheme.surface.withValues(alpha: 0.92),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          state.activePack != null
                              ? Icons.offline_pin_rounded
                              : Icons.public_rounded,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            state.activePack != null
                                ? 'Çevrimdışı: ${state.activePack!.name} (${state.activePack!.format.toUpperCase()})'
                                : 'OpenFreeMap Dark (Harita paketi seçilebilir)',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (state.gpsFix != null)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'GPS: ${state.gpsFix!.formattedCoords}  •  ±${state.gpsFix!.accuracyMeters.round()}m  •  ${state.gpsFix!.altitudeMeters.round()}m',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: state.gpsFix!.formattedCoords,
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('GPS koordinatı kopyalandı.'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            child: Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      )
                    else if (state.gpsError != null)
                      Text(
                        state.gpsError!,
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: colorScheme.error),
                      )
                    else
                      Text(
                        'Konum almak için sağ alttaki GPS butonuna bas • Uzun bas: Nokta ekle',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                  ],
                ),
              ),
            ),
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
              'Kayıtlı Noktalar (${state.waypoints.length})',
              style: Theme.of(ctx)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (state.waypoints.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Henüz kayıtlı nokta yok. Haritada uzun basarak veya sağ alttaki + butonundan nokta ekleyebilirsin.',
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
              'Harita Katmanları & Çevrimdışı Paketler',
              style: Theme.of(ctx)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.public_rounded),
              title: const Text('OpenFreeMap Dark (Varsayılan)'),
              subtitle: const Text('Ücretsiz global vektör harita'),
              trailing: state.activePack == null
                  ? Icon(
                      Icons.check_rounded,
                      color: Theme.of(ctx).colorScheme.primary,
                    )
                  : null,
              onTap: () {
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
