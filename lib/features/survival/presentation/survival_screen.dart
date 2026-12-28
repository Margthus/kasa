import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/downloads/download_package.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../knowledge/presentation/zim_reader_screen.dart';
import '../../system_manager/domain/market_package.dart';
import '../../system_manager/presentation/system_manager_controller.dart';
import '../domain/survival_guide_item.dart';
import 'survival_controller.dart';

class SurvivalScreen extends ConsumerWidget {
  const SurvivalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(survivalControllerProvider);
    final controller = ref.read(survivalControllerProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final visible = state.visibleGuides;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Survival Library'),
        actions: [
          IconButton(
            tooltip: s.refreshLabel,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => controller.loadGuides(),
          ),
        ],
      ),
      body: state.isEmptyAll && state.searchQuery.isEmpty && !state.isLoading
          ? _EmptySurvivalState(
              s: s,
              onOpenMarket: () {
                ref
                    .read(systemManagerControllerProvider.notifier)
                    .setCategory(KasaPackageType.survivalPack);
                context.go('/system-manager');
              },
            )
          : CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: TextField(
                      onChanged: controller.search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: s.survivalSearchHint,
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
                      ),
                    ),
                  ),
                ),
                if (state.categories.isNotEmpty)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 50,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(s.allCategories),
                              selected: state.selectedCategory == null,
                              onSelected: (_) => controller.setCategory(null),
                            ),
                          ),
                          ...state.categories.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(cat),
                                selected: state.selectedCategory == cat,
                                onSelected: (_) => controller.setCategory(cat),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (state.zimArchives.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    sliver: SliverList.separated(
                      itemCount: state.zimArchives.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final zim = state.zimArchives[index];
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.16),
                              child: Icon(
                                Icons.menu_book_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            title: Text(
                              zim.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${s.survivalKiwixArchive} • ${formatBytes(zim.sizeBytes)}${zim.articleCount != null ? ' • ${zim.articleCount} ${s.survivalArticlesWord}' : ''}',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ZimReaderScreen(item: zim),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                if (visible.isEmpty && state.zimArchives.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(s.survivalEmptySearch),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final guide = visible[index];
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.16),
                              child: Icon(
                                Icons.health_and_safety_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            title: Text(
                              guide.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                guide.checklistItems.isEmpty
                                    ? guide.category
                                    : '${guide.category} • ${guide.checklistItems.length} ${s.survivalChecklistSteps}',
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      SurvivalGuideDetailScreen(guide: guide),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class _EmptySurvivalState extends StatelessWidget {
  const _EmptySurvivalState({
    required this.s,
    required this.onOpenMarket,
  });

  final AppStrings s;
  final VoidCallback onOpenMarket;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.health_and_safety_rounded,
                  size: 48,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  s.survivalEmptyTitle,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  s.survivalEmptySubtitle,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onOpenMarket,
                  icon: const Icon(Icons.storefront_rounded),
                  label: Text(s.survivalDownloadButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SurvivalGuideDetailScreen extends ConsumerWidget {
  const SurvivalGuideDetailScreen({super.key, required this.guide});

  final SurvivalGuideItem guide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(survivalControllerProvider);
    final controller = ref.read(survivalControllerProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text(guide.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            children: [
              Chip(label: Text(guide.category)),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(
                guide.bodyMarkdown,
                style: textTheme.bodyLarge?.copyWith(height: 1.55),
              ),
            ),
          ),
          if (guide.checklistItems.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Acil Durum Kontrol Listesi',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: List.generate(guide.checklistItems.length, (i) {
                  final checked = state.isChecked(guide.slug, i);
                  return CheckboxListTile(
                    value: checked,
                    title: Text(
                      guide.checklistItems[i],
                      style: TextStyle(
                        decoration:
                            checked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    onChanged: (_) =>
                        controller.toggleChecklistItem(guide.slug, i),
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
