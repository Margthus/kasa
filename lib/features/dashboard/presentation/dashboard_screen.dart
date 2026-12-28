import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/device_status_service.dart';
import '../../../core/services/emergency_tools_service.dart';
import '../../../core/storage/kasa_storage_breakdown.dart';
import '../../../core/theme/kasa_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../emergency_tools/presentation/compass_sheet.dart';

class _ModuleCardData {
  const _ModuleCardData({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.icon,
    required this.badge,
    required this.accent,
  });

  final String code;
  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final String badge;
  final Color accent;
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(kasaThemeModeProvider);
    final s = ref.watch(appStringsProvider);
    final isEmergency = themeMode == KasaThemeMode.emergencyOled;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final modules = [
      _ModuleCardData(
        code: '01',
        title: 'Local AI',
        subtitle: s.subAi,
        route: '/assistant',
        icon: Icons.memory_rounded,
        badge: 'RAG • GGUF',
        accent: const Color(0xFFE25832),
      ),
      _ModuleCardData(
        code: '02',
        title: 'Knowledge Base',
        subtitle: s.subKnowledge,
        route: '/knowledge',
        icon: Icons.menu_book_rounded,
        badge: 'libkiwix • PDF',
        accent: const Color(0xFFE09F3E),
      ),
      _ModuleCardData(
        code: '03',
        title: 'Offline Maps',
        subtitle: s.subMaps,
        route: '/maps',
        icon: Icons.map_rounded,
        badge: 'MapLibre • GPS',
        accent: const Color(0xFF2FA386),
      ),
      _ModuleCardData(
        code: '04',
        title: 'Survival Library',
        subtitle: s.subSurvival,
        route: '/survival',
        icon: Icons.health_and_safety_rounded,
        badge: 'FTS5',
        accent: const Color(0xFFE05A5A),
      ),
      _ModuleCardData(
        code: '05',
        title: 'Personal Vault',
        subtitle: s.subVault,
        route: '/vault',
        icon: Icons.lock_rounded,
        badge: 'AES-256',
        accent: const Color(0xFF5B8DEF),
      ),
      _ModuleCardData(
        code: '06',
        title: 'System Manager',
        subtitle: s.subMarket,
        route: '/system-manager',
        icon: Icons.storefront_rounded,
        badge: 'Assets • P2P',
        accent: const Color(0xFFC97B53),
      ),
    ];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 16,
        title: const Text(
          'KASA',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2,
          ),
        ),
        actions: [
          _HeaderActionButton(
            tooltip: isEmergency ? s.themeDarkLabel : s.themeOledLabel,
            icon: isEmergency ? Icons.bolt_rounded : Icons.bolt_outlined,
            active: isEmergency,
            onPressed: () {
              ref.read(kasaThemeModeProvider.notifier).toggleEmergencyOled();
            },
          ),
          const SizedBox(width: 8),
          _HeaderActionButton(
            tooltip: s.settingsTitle,
            icon: Icons.settings_outlined,
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: RepaintBoundary(
                child: _SystemTelemetryBar(isEmergency: isEmergency),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: RepaintBoundary(
                child: _StorageBreakdownCard(
                  isEmergency: isEmergency,
                  onTap: () => context.go('/system-manager'),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: _OfflineSearchTrigger(
                hint: s.dashboardSearchHint,
                isEmergency: isEmergency,
                onTap: () => _openGlobalSearchSheet(context, ref),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: RepaintBoundary(
                child: _EmergencyQuickToolsBar(isEmergency: isEmergency),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Row(
                children: [
                  Text(
                    s.dashboardModulesLabel,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 1,
                      color: colorScheme.outline.withValues(
                        alpha: isDark ? 0.55 : 0.22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.dashboardActiveSystems,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: colorScheme.primary.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.crossAxisExtent;
                final crossAxisCount = width >= 720 ? 3 : 2;
                final mainAxisExtent = width >= 720 ? 176.0 : 172.0;

                return SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = modules[index];
                      return RepaintBoundary(
                        child: _ModuleCard(
                          item: item,
                          isEmergency: isEmergency,
                          onTap: () => context.push(item.route),
                        ),
                      );
                    },
                    childCount: modules.length,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: mainAxisExtent,
                  ),
                );
              },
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

class _EmergencyQuickToolsBar extends ConsumerWidget {
  const _EmergencyQuickToolsBar({required this.isEmergency});

  final bool isEmergency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final lang = ref.watch(kasaLanguageProvider);
    final torchOn = ref.watch(torchControllerProvider);
    final whistleOn = ref.watch(whistleControllerProvider);
    final compassAsync = ref.watch(compassReadingProvider);
    final compass = compassAsync.value;

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final compassSubLabel = (compass != null && compass.hasSensor)
        ? '${compass.roundedDegrees}° ${compass.cardinalCode(lang)}'
        : s.toolCompass;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: isEmergency
            ? Colors.black
            : (isDark
                  ? const Color(0xFF111318)
                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isEmergency
              ? colorScheme.primary.withValues(alpha: 0.75)
              : colorScheme.outline.withValues(alpha: isDark ? 0.6 : 0.24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Row(
              children: [
                Icon(
                  Icons.emergency_rounded,
                  size: 13,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  s.quickToolsLabel,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // 1. Yuvarlak Fener Tuşu
              _CircularToolButton(
                label: s.toolFlashlight,
                active: torchOn,
                isEmergency: isEmergency,
                accentColor: const Color(0xFFF5C542),
                onTap: () async {
                  final err =
                      await ref.read(torchControllerProvider.notifier).toggle();
                  if (err != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err)),
                    );
                  }
                },
                child: Icon(
                  torchOn
                      ? Icons.flashlight_on_rounded
                      : Icons.flashlight_off_rounded,
                  size: 26,
                  color: torchOn ? Colors.black : const Color(0xFFF5C542),
                ),
              ),

              // 2. Gerçekten Çalışan Pusula
              _CircularToolButton(
                label: compassSubLabel,
                active: false,
                isEmergency: isEmergency,
                accentColor: colorScheme.primary,
                onTap: () => TacticalCompassSheet.show(context),
                child: MiniCompassNeedle(
                  heading: compass?.heading ?? 0,
                  accentColor: colorScheme.primary,
                  secondaryColor: colorScheme.onSurface,
                  size: 30,
                ),
              ),

              // 3. Konuşma Kılavuzu (16 Dil Acil Durum Sesli)
              _CircularToolButton(
                label: s.toolPhrasebook,
                active: false,
                isEmergency: isEmergency,
                accentColor: KasaTheme.tacticalTeal,
                onTap: () => context.push('/phrasebook'),
                child: const Icon(
                  Icons.record_voice_over_rounded,
                  size: 25,
                  color: KasaTheme.tacticalTeal,
                ),
              ),

              // 4. Yuvarlak Düdük Tuşu
              _CircularToolButton(
                label: s.toolWhistle,
                active: whistleOn,
                isEmergency: isEmergency,
                accentColor: const Color(0xFFEF5350),
                onTap: () async {
                  final err = await ref
                      .read(whistleControllerProvider.notifier)
                      .toggle();
                  if (err != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err)),
                    );
                  }
                },
                child: Icon(
                  whistleOn ? Icons.graphic_eq_rounded : Icons.sports_rounded,
                  size: 26,
                  color: whistleOn ? Colors.white : const Color(0xFFEF5350),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircularToolButton extends StatelessWidget {
  const _CircularToolButton({
    required this.label,
    required this.active,
    required this.isEmergency,
    required this.accentColor,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool active;
  final bool isEmergency;
  final Color accentColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveAccent = isEmergency ? colorScheme.primary : accentColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: effectiveAccent.withValues(alpha: 0.42),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: active
                ? effectiveAccent
                : (isEmergency
                      ? Colors.black
                      : (isDark
                            ? const Color(0xFF191D25)
                            : colorScheme.surface)),
            shape: CircleBorder(
              side: BorderSide(
                color: active
                    ? effectiveAccent
                    : effectiveAccent.withValues(alpha: isDark ? 0.45 : 0.35),
                width: active ? 2.0 : 1.3,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              splashColor: effectiveAccent.withValues(alpha: 0.2),
              child: Center(child: child),
            ),
          ),
        ),
        const SizedBox(height: 7),
        SizedBox(
          width: 74,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10.5,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? effectiveAccent : colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.active = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? colorScheme.primary.withValues(alpha: 0.16)
            : (isDark
                  ? colorScheme.surface
                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(
            color: active
                ? colorScheme.primary.withValues(alpha: 0.7)
                : colorScheme.outline.withValues(alpha: isDark ? 0.65 : 0.25),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              icon,
              size: 20,
              color: active ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineSearchTrigger extends StatelessWidget {
  const _OfflineSearchTrigger({
    required this.hint,
    required this.isEmergency,
    required this.onTap,
  });

  final String hint;
  final bool isEmergency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isEmergency
          ? Colors.black
          : (isDark
                ? const Color(0xFF121418)
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isEmergency
              ? colorScheme.primary.withValues(alpha: 0.6)
              : colorScheme.outline.withValues(alpha: isDark ? 0.65 : 0.22),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                Icons.search_rounded,
                size: 19,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hint,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.28),
                  ),
                ),
                child: Text(
                  'FTS5',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.item,
    required this.isEmergency,
    required this.onTap,
  });

  final _ModuleCardData item;
  final bool isEmergency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isEmergency ? colorScheme.primary : item.accent;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: isEmergency
            ? null
            : (isDark
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF181B21),
                        Color(0xFF111318),
                      ],
                    )
                  : null),
        color: isEmergency
            ? Colors.black
            : (isDark ? null : colorScheme.surface),
        border: Border.all(
          color: isEmergency
              ? colorScheme.primary
              : (isDark
                    ? const Color(0xFF262B35)
                    : Colors.black.withValues(alpha: 0.08)),
          width: isEmergency ? 1.2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          children: [
            if (!isEmergency)
              Positioned(
                top: -28,
                left: -28,
                child: IgnorePointer(
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withValues(alpha: isDark ? 0.16 : 0.11),
                          accent.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                splashColor: accent.withValues(alpha: 0.12),
                highlightColor: accent.withValues(alpha: 0.06),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                alpha: isDark ? 0.15 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.34),
                              ),
                            ),
                            child: Icon(
                              item.icon,
                              size: 21,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.topRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(
                                    alpha: isDark ? 0.12 : 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.24),
                                  ),
                                ),
                                child: Text(
                                  item.badge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          height: 1.3,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            item.code,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.55,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: accent.withValues(alpha: 0.85),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageSegment {
  const _StorageSegment({
    required this.label,
    required this.bytes,
    required this.color,
  });

  final String label;
  final int bytes;
  final Color color;
}

class _StorageBreakdownCard extends ConsumerWidget {
  const _StorageBreakdownCard({
    required this.isEmergency,
    required this.onTap,
  });

  final bool isEmergency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breakdown =
        ref.watch(kasaStorageBreakdownProvider).value ??
        KasaStorageBreakdown.empty;
    final telemetry =
        ref.watch(deviceTelemetryProvider).value ??
        const DeviceTelemetry.empty();
    final s = ref.watch(appStringsProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final freeBytes =
        (telemetry.storageTotalGb != null &&
            telemetry.storageUsedGb != null &&
            telemetry.storageTotalGb! > 0)
        ? ((telemetry.storageTotalGb! - telemetry.storageUsedGb!)
                  .clamp(0.0, telemetry.storageTotalGb!) *
              1024 *
              1024 *
              1024)
            .round()
        : 0;

    final freeColor = isEmergency
        ? const Color(0xFF262626)
        : (isDark
              ? const Color(0xFF2A303C)
              : Colors.black.withValues(alpha: 0.12));

    final kasaSegments = [
      _StorageSegment(
        label: 'LLM',
        bytes: breakdown.llmBytes,
        color: const Color(0xFFE25832),
      ),
      _StorageSegment(
        label: 'PDF',
        bytes: breakdown.pdfBytes,
        color: const Color(0xFFE05A5A),
      ),
      _StorageSegment(
        label: 'ZIM',
        bytes: breakdown.zimBytes,
        color: const Color(0xFFE09F3E),
      ),
      _StorageSegment(
        label: s.storageMapsLabel,
        bytes: breakdown.mapsBytes,
        color: const Color(0xFF2FA386),
      ),
      _StorageSegment(
        label: s.storageOtherLabel,
        bytes: breakdown.otherBytes,
        color: const Color(0xFF5B8DEF),
      ),
    ];

    final freeSegment = _StorageSegment(
      label: s.storageFreeLabel,
      bytes: freeBytes,
      color: freeColor,
    );

    final allLegendSegments = [...kasaSegments, freeSegment];
    final barSegments = [
      ...kasaSegments.where((seg) => seg.bytes > 0),
      if (freeBytes > 0) freeSegment,
    ];
    final totalKasa = breakdown.totalBytes;
    final barTotal = totalKasa + freeBytes;

    return Material(
      color: isEmergency
          ? Colors.black
          : (isDark
                ? const Color(0xFF111318)
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(
          color: isEmergency
              ? colorScheme.primary.withValues(alpha: 0.75)
              : colorScheme.outline.withValues(alpha: isDark ? 0.6 : 0.24),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.storage_rounded,
                    size: 14,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    s.storageBreakdownTitle,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    KasaStorageBreakdown.formatBytes(totalKasa),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 9,
                  width: double.infinity,
                  color: freeColor,
                  child: barSegments.isEmpty || barTotal <= 0
                      ? null
                      : Row(
                          children: [
                            for (var i = 0; i < barSegments.length; i++) ...[
                              if (i > 0)
                                Container(
                                  width: 1.5,
                                  color: isEmergency
                                      ? Colors.black
                                      : (isDark
                                            ? const Color(0xFF111318)
                                            : colorScheme.surface),
                                ),
                              Expanded(
                                flex: ((barSegments[i].bytes / barTotal) *
                                        100000)
                                    .round()
                                    .clamp(1, 100000),
                                child: Container(
                                  color: barSegments[i].color,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 12,
                runSpacing: 5,
                children: allLegendSegments.map((seg) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: seg.color,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${seg.label} ',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.8,
                          ),
                        ),
                      ),
                      Text(
                        KasaStorageBreakdown.formatBytes(seg.bytes),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: seg.bytes > 0
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.55,
                                ),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SystemTelemetryBar extends ConsumerWidget {
  const _SystemTelemetryBar({
    required this.isEmergency,
  });

  final bool isEmergency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final telemetry =
        ref.watch(deviceTelemetryProvider).value ??
        const DeviceTelemetry.empty();
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final labelStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 11.5,
      height: 1.45,
      letterSpacing: 0.3,
      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.74),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final valueStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 11.5,
      height: 1.45,
      letterSpacing: 0.2,
      fontWeight: FontWeight.w600,
      color: colorScheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final separatorStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 11.5,
      height: 1.45,
      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
    );

    Color? valueAccentColor({bool isWarning = false, bool isGood = false}) {
      if (isWarning) return const Color(0xFFEF5350);
      if (isGood) return KasaTheme.tacticalTeal;
      return null;
    }

    Widget metric(
      String label,
      String value, {
      Color? valueColor,
      Widget? trailing,
      bool showSeparator = true,
    }) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('$label: ', style: labelStyle),
          Text(
            value,
            style: valueColor != null
                ? valueStyle.copyWith(color: valueColor)
                : valueStyle,
          ),
          if (trailing != null) ...[
            const SizedBox(width: 3),
            trailing,
          ],
          if (showSeparator)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('|', style: separatorStyle),
            ),
        ],
      );
    }

    final cpuHigh = (telemetry.cpuPercent ?? 0) >= 85;
    final tempHigh = (telemetry.tempCelsius ?? 0) >= 45;
    final batteryLow =
        telemetry.batteryPercent != null && telemetry.batteryPercent! <= 20;
    final gpsLocked = telemetry.gpsStatus == 'LOCK';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isEmergency
            ? Colors.black
            : (isDark
                  ? const Color(0xFF111318)
                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isEmergency
              ? colorScheme.primary.withValues(alpha: 0.75)
              : colorScheme.outline.withValues(alpha: isDark ? 0.6 : 0.24),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: gpsLocked ? KasaTheme.tacticalTeal : colorScheme.primary,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(12),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                child: Wrap(
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    metric(
                      'CPU',
                      telemetry.cpuText,
                      valueColor: valueAccentColor(isWarning: cpuHigh),
                    ),
                    metric('RAM', telemetry.ramText),
                    metric('STORAGE', telemetry.storageText),
                    metric(
                      'TEMP',
                      telemetry.tempText,
                      valueColor: valueAccentColor(isWarning: tempHigh),
                    ),
                    metric(
                      'BATTERY',
                      telemetry.batteryText,
                      valueColor: valueAccentColor(isWarning: batteryLow),
                      trailing: telemetry.batteryCharging
                          ? const Icon(
                              Icons.bolt_rounded,
                              size: 14,
                              color: Color(0xFFF5C542),
                            )
                          : null,
                    ),
                    metric(
                      'GPS',
                      telemetry.gpsText,
                      valueColor: valueAccentColor(isGood: gpsLocked),
                    ),
                    metric(
                      'MESH',
                      telemetry.meshTextFor(telemetry.meshPeers),
                    ),
                    metric(
                      'NET',
                      telemetry.netText,
                      valueColor: telemetry.isOnline
                          ? KasaTheme.tacticalTeal
                          : colorScheme.primary,
                      trailing: Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(left: 2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: telemetry.isOnline
                              ? KasaTheme.tacticalTeal
                              : colorScheme.primary,
                        ),
                      ),
                      showSeparator: false,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
  final _focusNode = FocusNode();
  Timer? _focusTimer;
  Timer? _debounceTimer;
  List<FtsSearchResult> _results = const [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    // Bottom sheet açılış animasyonu ile klavye animasyonunun çakışıp kasmasını önler.
    _focusTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _debounceTimer?.cancel();
    _focusNode.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounceTimer?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      if (mounted) {
        setState(() {
          _results = const [];
          _searching = false;
        });
      }
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 90), () {
      _runSearch(trimmed);
    });
  }

  Future<void> _runSearch(String trimmed) async {
    setState(() => _searching = true);
    try {
      final db = await ref.read(appDatabaseProvider.future);
      final hits = await db.searchFullText(trimmed, limit: 30);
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

  String _labelForType(String sourceType, AppStrings s) {
    return switch (sourceType) {
      'survival_guide' => 'Survival',
      'map_waypoint' => s.sourceMapWaypoint,
      'knowledge_doc' => s.sourceKnowledgeDoc,
      _ => 'KASA',
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.72,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.globalSearchTitle,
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
              focusNode: _focusNode,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              decoration: InputDecoration(
                hintText: s.globalSearchHint,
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
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(s.globalSearchEmpty),
              )
            else
              Expanded(
                child: ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: _results.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _results[index];
                    return ListTile(
                      title: Text(item.title),
                      subtitle: Text(
                        '${_labelForType(item.sourceType, s)} • ${item.snippet}',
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
