import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/device_status_service.dart';
import '../../../core/theme/kasa_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../assistant/data/offline_rag_service.dart';

class _ModuleCardData {
  const _ModuleCardData({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.icon,
    required this.badge,
  });

  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final String badge;
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceStatus = ref.watch(deviceStatusProvider);
    final themeMode = ref.watch(kasaThemeModeProvider);
    final s = ref.watch(appStringsProvider);
    final isEmergency = themeMode == KasaThemeMode.emergencyOled;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final modules = [
      _ModuleCardData(
        title: 'Local AI',
        subtitle: s.subAi,
        route: '/assistant',
        icon: Icons.memory_rounded,
        badge: 'RAG • GGUF',
      ),
      _ModuleCardData(
        title: 'Knowledge Base',
        subtitle: s.subKnowledge,
        route: '/knowledge',
        icon: Icons.menu_book_rounded,
        badge: 'libkiwix • PDF',
      ),
      _ModuleCardData(
        title: 'Offline Maps',
        subtitle: s.subMaps,
        route: '/maps',
        icon: Icons.map_rounded,
        badge: 'MapLibre • GPS',
      ),
      _ModuleCardData(
        title: 'Survival Library',
        subtitle: s.subSurvival,
        route: '/survival',
        icon: Icons.health_and_safety_rounded,
        badge: 'FTS5',
      ),
      _ModuleCardData(
        title: 'Personal Vault',
        subtitle: s.subVault,
        route: '/vault',
        icon: Icons.lock_rounded,
        badge: 'AES-256',
      ),
      _ModuleCardData(
        title: 'System Manager',
        subtitle: s.subMarket,
        route: '/system-manager',
        icon: Icons.storefront_rounded,
        badge: 'Market • P2P',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'KASA',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5),
        ),
        actions: [
          IconButton(
            tooltip: 'Global Çevrimdışı Arama (FTS5)',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => _openGlobalSearchSheet(context, ref),
          ),
          IconButton(
            tooltip: isEmergency ? s.themeDarkLabel : s.themeOledLabel,
            icon: Icon(
              isEmergency ? Icons.bolt_rounded : Icons.bolt_outlined,
              color: isEmergency ? colorScheme.primary : null,
            ),
            onPressed: () {
              ref.read(kasaThemeModeProvider.notifier).toggleEmergencyOled();
            },
          ),
          IconButton(
            tooltip: s.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shield_rounded,
                        size: 32,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              deviceStatus.offlineReady
                                  ? s.offlineReadyTitle
                                  : '...',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.offlineReadySubtitle,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = modules[index];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push(item.route),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icon(
                                  item.icon,
                                  size: 28,
                                  color: colorScheme.primary,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    item.badge,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              item.title,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.subtitle,
                              style: textTheme.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: modules.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.08,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openGlobalSearchSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _GlobalOfflineSearchSheet(
        onNavigate: (route) {
          Navigator.of(ctx).pop();
          context.push(route);
        },
      ),
    );
  }
}

class _GlobalOfflineSearchSheet extends ConsumerStatefulWidget {
  const _GlobalOfflineSearchSheet({required this.onNavigate});

  final void Function(String route) onNavigate;

  @override
  ConsumerState<_GlobalOfflineSearchSheet> createState() =>
      _GlobalOfflineSearchSheetState();
}

class _GlobalOfflineSearchSheetState
    extends ConsumerState<_GlobalOfflineSearchSheet> {
  final _searchCtrl = TextEditingController();
  List<FtsSearchResult> _results = const [];
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    final ftsQuery = OfflineRagService.buildSafeFtsQuery(query);
    if (ftsQuery.isEmpty) {
      if (mounted) setState(() => _results = const []);
      return;
    }

    setState(() => _searching = true);
    try {
      final db = await ref.read(appDatabaseProvider.future);
      final hits = await db.searchFullText(ftsQuery, limit: 30);
      // Personal Vault notları kilitli gizlilik gereği global aramada gösterilmez.
      final safeHits =
          hits.where((h) => h.sourceType != 'vault_note').toList();
      if (mounted) {
        setState(() {
          _results = safeHits;
          _searching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  String _routeForType(String sourceType) {
    return switch (sourceType) {
      'survival_guide' => '/survival',
      'map_waypoint' => '/maps',
      'knowledge_doc' => '/knowledge',
      _ => '/',
    };
  }

  String _labelForType(String sourceType) {
    return switch (sourceType) {
      'survival_guide' => 'Survival',
      'map_waypoint' => 'Harita Noktası',
      'knowledge_doc' => 'Bilgi Arşivi',
      _ => 'KASA',
    };
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.72,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Global Çevrimdışı Arama (FTS5)',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: _runSearch,
              decoration: InputDecoration(
                hintText: 'Rehber, harita noktası veya belge ara...',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_searching)
              const LinearProgressIndicator()
            else if (_results.isEmpty && _searchCtrl.text.trim().isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Eşleşen çevrimdışı kayıt bulunamadı.'),
              )
            else
              Expanded(
                child: ListView.separated(
                  itemCount: _results.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _results[index];
                    return ListTile(
                      title: Text(item.title),
                      subtitle: Text(
                        '${_labelForType(item.sourceType)} • ${item.snippet}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          widget.onNavigate(_routeForType(item.sourceType)),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
