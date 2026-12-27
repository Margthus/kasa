import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/downloads/download_package.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../domain/market_package.dart';
import '../domain/package_download_state.dart';
import 'system_manager_controller.dart';

class SystemManagerScreen extends ConsumerWidget {
  const SystemManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(systemManagerControllerProvider);
    final controller = ref.read(systemManagerControllerProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final filtered = state.filteredCatalog;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(s.marketTitle),
        actions: [
          IconButton(
            icon: (state.isSyncing || state.isFetchingKiwix)
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: (state.isSyncing || state.isFetchingKiwix)
                ? null
                : () {
                    controller.refreshInstalledAndStorage();
                    controller.syncKiwixCatalog();
                  },
          ),
        ],
      ),
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: _StorageSummaryCard(summary: state.storageSummary, s: s),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: controller.setSearchQuery,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.searchPackagesHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          // Kategori ve Dil açılır menü filtreleri
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: InputDecorator(
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          key: const ValueKey('category_filter_dropdown'),
                          value: state.selectedCategory?.name ?? '__all__',
                          isExpanded: true,
                          menuMaxHeight: 320,
                          items: [
                            DropdownMenuItem<String>(
                              value: '__all__',
                              child: Text(
                                s.allCategories,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...KasaPackageType.values.map(
                              (type) => DropdownMenuItem<String>(
                                value: type.name,
                                child: Text(
                                  type.localizedName(s),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val == null || val == '__all__') {
                              controller.setCategory(null);
                            } else {
                              final matched = KasaPackageType.values.firstWhere(
                                (e) => e.name == val,
                              );
                              controller.setCategory(matched);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InputDecorator(
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          key: const ValueKey('language_filter_dropdown'),
                          value: state.selectedLanguageCode ?? '__all__',
                          isExpanded: true,
                          menuMaxHeight: 320,
                          items: () {
                            final seen = <String>{'__all__', 'global'};
                            final list = <DropdownMenuItem<String>>[
                              DropdownMenuItem<String>(
                                value: '__all__',
                                child: Text(
                                  s.allLanguages,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem<String>(
                                value: 'global',
                                child: Text(
                                  s.globalLanguage,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ];

                            for (final lang in state.availableLanguages) {
                              if (!seen.add(lang.iso639_3)) continue;
                              list.add(
                                DropdownMenuItem<String>(
                                  value: lang.iso639_3,
                                  child: Text(
                                    '${lang.iso639_3.toUpperCase()} • ${lang.name}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              );
                            }

                            final selected = state.selectedLanguageCode;
                            if (selected != null && seen.add(selected)) {
                              list.add(
                                DropdownMenuItem<String>(
                                  value: selected,
                                  child: Text(
                                    selected.toUpperCase(),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              );
                            }

                            return list;
                          }(),
                          onChanged: (val) {
                            if (val == null || val == '__all__') {
                              controller.setLanguageFilter(null);
                            } else {
                              controller.setLanguageFilter(val);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: state.isFetchingKiwix
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(strokeWidth: 2.5),
                            const SizedBox(height: 12),
                            Text(
                              ref.watch(kasaLanguageProvider) == KasaLanguage.tr
                                  ? 'Canlı kaynaklar yükleniyor...'
                                  : 'Loading live catalog...',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        )
                      : Text(s.noPackagesFound),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final pkg = filtered[index];
                  final dlState = state.stateFor(pkg);
                  return _MarketPackageCard(
                    package: pkg,
                    downloadState: dlState,
                    s: s,
                    onDownload: () => controller.startOrResumeDownload(pkg),
                    onPause: () => controller.pauseDownload(pkg.id),
                    onCancel: () => controller.cancelDownload(pkg),
                    onDelete: () => _confirmDelete(context, pkg, controller, s),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MarketPackage pkg,
    SystemManagerController controller,
    AppStrings s,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteDialogTitle),
        content: Text(pkg.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.deleteLabel),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.deletePackage(pkg);
    }
  }
}

class _StorageSummaryCard extends StatelessWidget {
  const _StorageSummaryCard({required this.summary, required this.s});

  final StorageSummary summary;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.sd_storage_rounded,
                  size: 16,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  s.offlineStorageTitle,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '• ${summary.installedCount}',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  formatBytes(summary.totalBytes),
                  style: textTheme.labelLarge?.copyWith(
                    fontFamily: 'monospace',
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: KasaPackageType.values.map((type) {
                final bytes = summary.bytesByType[type] ?? 0;
                return Text(
                  '${type.localizedName(s)}: ${formatBytes(bytes)}',
                  style: textTheme.labelSmall?.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 10.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarketPackageCard extends StatelessWidget {
  const _MarketPackageCard({
    required this.package,
    required this.downloadState,
    required this.s,
    required this.onDownload,
    required this.onPause,
    required this.onCancel,
    required this.onDelete,
  });

  final MarketPackage package;
  final PackageDownloadState downloadState;
  final AppStrings s;
  final VoidCallback onDownload;
  final VoidCallback onPause;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  IconData _iconForType(KasaPackageType type) {
    return switch (type) {
      KasaPackageType.aiModel => Icons.memory_rounded,
      KasaPackageType.knowledgeZim => Icons.menu_book_rounded,
      KasaPackageType.offlineMap => Icons.map_rounded,
      KasaPackageType.survivalPack => Icons.health_and_safety_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = downloadState.status;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(
                    _iconForType(package.type),
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            package.name,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          if (package.isMostStable)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    colorScheme.primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: colorScheme.primary
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    s.mostStableLabel,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${package.type.localizedName(s)} • v${package.version} • ${package.formattedSize}',
                        style: textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _MetaPill(label: package.languageBadge, accent: true),
              ],
            ),
            if (package.type != KasaPackageType.aiModel &&
                package.description.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                package.description,
                style: textTheme.bodyMedium?.copyWith(
                  height: 1.38,
                  color: colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (package.minRamGb != null)
                  _MetaPill(
                    label: 'Min ${package.minRamGb} GB RAM',
                    accent: true,
                  ),
                ...package.tags.map((t) => _MetaPill(label: t)),
              ],
            ),
            const SizedBox(height: 14),
            _buildActionArea(context, status),
          ],
        ),
      ),
    );
  }

  Widget _buildActionArea(BuildContext context, PackageInstallStatus status) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    switch (status) {
      case PackageInstallStatus.available:
        return Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: onDownload,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text('${s.downloadLabel} (${package.formattedSize})'),
          ),
        );

      case PackageInstallStatus.downloading:
        final speedText = downloadState.bytesPerSecond > 0
            ? ' • ${formatBytes(downloadState.bytesPerSecond.round())}/s'
            : '';
        final torrentBadge = downloadState.isTorrent
            ? ' • P2P (${downloadState.peers})'
            : '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: downloadState.progress > 0 ? downloadState.progress : null,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${formatBytes(downloadState.downloadedBytes)} / ${formatBytes(downloadState.totalBytes)}$speedText$torrentBadge',
                    style: textTheme.labelSmall,
                  ),
                ),
                TextButton(
                  onPressed: onPause,
                  child: Text(s.pauseLabel),
                ),
                TextButton(
                  onPressed: onCancel,
                  child: Text(s.cancelLabel),
                ),
              ],
            ),
          ],
        );

      case PackageInstallStatus.paused:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: downloadState.progress,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.pauseLabel} (${formatBytes(downloadState.downloadedBytes)})',
                    style: textTheme.labelSmall,
                  ),
                ),
                TextButton(
                  onPressed: onCancel,
                  child: Text(s.cancelLabel),
                ),
                const SizedBox(width: 6),
                FilledButton.icon(
                  onPressed: onDownload,
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(s.resumeLabel),
                ),
              ],
            ),
          ],
        );

      case PackageInstallStatus.verifying:
        return Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(s.verifyingSha256, style: textTheme.labelMedium),
          ],
        );

      case PackageInstallStatus.installed:
        return Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: colorScheme.secondary,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              s.installedLabel,
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.secondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(s.deleteLabel),
            ),
          ],
        );

      case PackageInstallStatus.failed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (downloadState.errorMessage != null)
              Text(
                downloadState.errorMessage!,
                style: textTheme.bodySmall?.copyWith(color: colorScheme.error),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onDownload,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(s.retryLabel),
              ),
            ),
          ],
        );
    }
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, this.accent = false});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent
            ? colorScheme.primary.withValues(alpha: 0.16)
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent ? colorScheme.primary : null,
              fontWeight: accent ? FontWeight.w700 : FontWeight.w500,
            ),
      ),
    );
  }
}
