import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/device_status_service.dart';
import '../../../core/theme/kasa_theme.dart';
import '../../../core/theme/theme_provider.dart';

class _ModuleCardData {
  const _ModuleCardData({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.icon,
    required this.phase,
  });

  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final String phase;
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
        phase: 'Faz 5',
      ),
      _ModuleCardData(
        title: 'Knowledge Base',
        subtitle: s.subKnowledge,
        route: '/knowledge',
        icon: Icons.menu_book_rounded,
        phase: 'Faz 3',
      ),
      _ModuleCardData(
        title: 'Offline Maps',
        subtitle: s.subMaps,
        route: '/maps',
        icon: Icons.map_rounded,
        phase: 'Faz 4',
      ),
      _ModuleCardData(
        title: 'Survival Library',
        subtitle: s.subSurvival,
        route: '/survival',
        icon: Icons.health_and_safety_rounded,
        phase: 'Faz 2',
      ),
      _ModuleCardData(
        title: 'Personal Vault',
        subtitle: s.subVault,
        route: '/vault',
        icon: Icons.lock_rounded,
        phase: 'Faz 2',
      ),
      _ModuleCardData(
        title: 'System Manager',
        subtitle: s.subMarket,
        route: '/system-manager',
        icon: Icons.storefront_rounded,
        phase: 'Faz 1',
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
                                    item.phase,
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
}
