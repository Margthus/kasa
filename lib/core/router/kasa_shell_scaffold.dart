import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/locale_provider.dart';
import '../theme/kasa_theme.dart';
import '../theme/theme_provider.dart';

class _NavItem {
  const _NavItem({
    required this.route,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String route;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class KasaShellScaffold extends ConsumerWidget {
  const KasaShellScaffold({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final themeMode = ref.watch(kasaThemeModeProvider);
    final isEmergency = themeMode == KasaThemeMode.emergencyOled;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final items = [
      _NavItem(
        route: '/',
        label: s.navHome,
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
      ),
      _NavItem(
        route: '/assistant',
        label: s.navAi,
        icon: Icons.memory_outlined,
        activeIcon: Icons.memory_rounded,
      ),
      _NavItem(
        route: '/maps',
        label: s.navMaps,
        icon: Icons.map_outlined,
        activeIcon: Icons.map_rounded,
      ),
      _NavItem(
        route: '/system-manager',
        label: s.navMarket,
        icon: Icons.storefront_outlined,
        activeIcon: Icons.storefront_rounded,
      ),
      _NavItem(
        route: '/settings',
        label: s.settingsTitle,
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
      ),
    ];

    final resizeForChat = currentLocation == '/assistant';

    return Scaffold(
      resizeToAvoidBottomInset: resizeForChat,
      body: child,
      bottomNavigationBar: RepaintBoundary(
        child: Container(
          decoration: BoxDecoration(
            color: isEmergency
                ? Colors.black
                : (isDark ? const Color(0xFF111318) : colorScheme.surface),
            border: Border(
              top: BorderSide(
                color: isEmergency
                    ? colorScheme.primary.withValues(alpha: 0.7)
                    : colorScheme.outline.withValues(
                        alpha: isDark ? 0.65 : 0.2,
                      ),
                width: isEmergency ? 1.1 : 1,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 62,
              child: Row(
                children: items.map((item) {
                  final selected = currentLocation == item.route;
                  return Expanded(
                    child: InkWell(
                      onTap: () {
                        if (!selected) {
                          context.go(item.route);
                        }
                      },
                      splashColor: colorScheme.primary.withValues(alpha: 0.12),
                      highlightColor: Colors.transparent,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? colorScheme.primary.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              border: selected
                                  ? Border.all(
                                      color: colorScheme.primary.withValues(
                                        alpha: 0.35,
                                      ),
                                    )
                                  : null,
                            ),
                            child: Icon(
                              selected ? item.activeIcon : item.icon,
                              size: 20,
                              color: selected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              letterSpacing: 0.1,
                              color: selected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
