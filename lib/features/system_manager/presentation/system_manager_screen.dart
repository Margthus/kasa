import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/downloads/download_package.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../data/kiwix_opds_service.dart';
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
      appBar: AppBar(
        title: Text(s.marketTitle),
        actions: [
          IconButton(
            icon: state.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: state.isSyncing
                ? null
                : () => controller.refreshInstalledAndStorage(),
          ),
        ],
      ),
      body: CustomScrollView(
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
          // Kategori filtreleri
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(s.allCategories),
                      selected: state.selectedCategory == null,
                      onSelected: (_) => controller.setCategory(null),
                    ),
                  ),
                  ...KasaPackageType.values.map(
                    (type) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(type.localizedName(s)),
                        selected: state.selectedCategory == type,
                        onSelected: (_) => controller.setCategory(type),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Dil filtreleri (Tüm Diller, Global, TR, EN + Kiwix Tüm Diller Seçicisi)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(s.allLanguages),
                      selected: state.selectedLanguageCode == null,
                      onSelected: (_) => controller.setLanguageFilter(null),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(s.globalLanguage),
                      selected: state.selectedLanguageCode == 'global',
                      onSelected: (_) => controller.setLanguageFilter('global'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('TUR • Türkçe'),
                      selected: state.selectedLanguageCode == 'tur',
                      onSelected: (_) => controller.setLanguageFilter('tur'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('ENG • English'),
                      selected: state.selectedLanguageCode == 'eng',
                      onSelected: (_) => controller.setLanguageFilter('eng'),
                    ),
                  ),
                  if (state.selectedLanguageCode != null &&
                      state.selectedLanguageCode != 'global' &&
                      state.selectedLanguageCode != 'tur' &&
                      state.selectedLanguageCode != 'eng')
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(state.selectedLanguageCode!.toUpperCase()),
                        selected: true,
                        onSelected: (_) => controller.setLanguageFilter(null),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.translate_rounded, size: 16),
                    label: Text(
                      '${s.moreLanguages} (${state.availableLanguages.length})',
                    ),
                    onPressed: () =>
                        _openKiwixLanguagePicker(context, state, controller, s),
                  ),
                ],
              ),
            ),
          ),
          // Kiwix OPDS Canlı Katalog Çubuğu
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.public_rounded,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.kiwixLiveCount > 0
                                  ? 'Kiwix OPDS • ${state.kiwixLiveCount} canlı arşiv yüklendi'
                                  : 'Kiwix OPDS v2 Canlı Kataloğu',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (state.kiwixError != null)
                              Text(
                                state.kiwixError!,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                    ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: state.isFetchingKiwix
                            ? null
                            : () => controller.syncKiwixCatalog(),
                        icon: state.isFetchingKiwix
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.cloud_download_outlined, size: 16),
                        label: const Text('Kiwix Çek'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(s.noPackagesFound),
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

  Future<void> _openKiwixLanguagePicker(
    BuildContext context,
    SystemManagerState initialState,
    SystemManagerController controller,
    AppStrings s,
  ) async {
    controller.loadAllKiwixLanguages();
    var query = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final langs = initialState.availableLanguages.where((lang) {
              if (query.trim().isEmpty) return true;
              final q = query.trim().toLowerCase();
              return lang.name.toLowerCase().contains(q) ||
                  lang.iso639_3.toLowerCase().contains(q);
            }).toList();

            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.72,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.moreLanguages,
                            style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      onChanged: (v) => setSheetState(() => query = v),
                      decoration: InputDecoration(
                        hintText: s.searchLanguageHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: langs.length,
                      itemBuilder: (ctx, index) {
                        final KiwixLanguageOption lang = langs[index];
                        final selected =
                            initialState.selectedLanguageCode == lang.iso639_3;
                        return ListTile(
                          title: Text(lang.name),
                          subtitle: Text(
                            lang.entryCount > 0
                                ? '${lang.iso639_3.toUpperCase()} • ${lang.entryCount} ZIM'
                                : lang.iso639_3.toUpperCase(),
                          ),
                          trailing: selected
                              ? Icon(
                                  Icons.check_rounded,
                                  color: Theme.of(ctx).colorScheme.primary,
                                )
                              : null,
                          onTap: () {
                            controller.setLanguageFilter(lang.iso639_3);
                            Navigator.of(ctx).pop();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sd_storage_rounded, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.offlineStorageTitle,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  formatBytes(summary.totalBytes),
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${summary.installedCount} ${s.installedPackagesSummary}',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: KasaPackageType.values.map((type) {
                final bytes = summary.bytesByType[type] ?? 0;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${type.localizedName(s)}: ${formatBytes(bytes)}',
                    style: textTheme.labelSmall,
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
                CircleAvatar(
                  radius: 20,
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.16),
                  child: Icon(
                    _iconForType(package.type),
                    color: colorScheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        package.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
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
            const SizedBox(height: 10),
            Text(package.description, style: textTheme.bodyMedium),
            const SizedBox(height: 10),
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
