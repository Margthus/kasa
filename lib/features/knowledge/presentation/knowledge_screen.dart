import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/downloads/download_package.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../system_manager/domain/market_package.dart';
import '../../system_manager/presentation/system_manager_controller.dart';
import '../domain/knowledge_item.dart';
import 'knowledge_controller.dart';
import 'pdf_reader_screen.dart';
import 'zim_reader_screen.dart';

class KnowledgeScreen extends ConsumerWidget {
  const KnowledgeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(knowledgeControllerProvider);
    final controller = ref.read(knowledgeControllerProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final visible = state.visibleItems;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Knowledge Base'),
        actions: [
          IconButton(
            tooltip: s.refreshLabel,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => controller.loadItems(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => controller.importFromDevice(),
        icon: const Icon(Icons.upload_file_rounded),
        label: Text(s.knowledgeAddFab),
      ),
      body: state.items.isEmpty && state.searchQuery.isEmpty && !state.isLoading
          ? _EmptyKnowledgeState(
              s: s,
              onImportLocal: () => controller.importFromDevice(),
              onOpenMarket: () {
                ref
                    .read(systemManagerControllerProvider.notifier)
                    .setCategory(KasaPackageType.knowledgeZim);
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
                        hintText: s.knowledgeSearchHint,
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
                            selected: state.selectedFilter == null,
                            onSelected: (_) => controller.setFilter(null),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: const Text('ZIM (Kiwix)'),
                            selected:
                                state.selectedFilter == KnowledgeItemType.zim,
                            onSelected: (_) =>
                                controller.setFilter(KnowledgeItemType.zim),
                          ),
                        ),
                        FilterChip(
                          label: const Text('PDF'),
                          selected:
                              state.selectedFilter == KnowledgeItemType.pdf,
                          onSelected: (_) =>
                              controller.setFilter(KnowledgeItemType.pdf),
                        ),
                      ],
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(s.knowledgeEmptySearch),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    sliver: SliverList.separated(
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        final isZim = item.type == KnowledgeItemType.zim;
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
                                isZim
                                    ? Icons.public_rounded
                                    : Icons.picture_as_pdf_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                isZim
                                    ? 'ZIM • ${formatBytes(item.sizeBytes)}${item.articleCount != null ? ' • ${item.articleCount} madde' : ''}'
                                    : 'PDF • ${formatBytes(item.sizeBytes)}',
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Sil',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => controller.deleteItem(item),
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => isZim
                                      ? ZimReaderScreen(item: item)
                                      : PdfReaderScreen(item: item),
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

class _EmptyKnowledgeState extends StatelessWidget {
  const _EmptyKnowledgeState({
    required this.s,
    required this.onImportLocal,
    required this.onOpenMarket,
  });

  final AppStrings s;
  final VoidCallback onImportLocal;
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
                  Icons.menu_book_rounded,
                  size: 48,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  s.knowledgeEmptyTitle,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  s.knowledgeEmptySubtitle,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: onOpenMarket,
                      icon: const Icon(Icons.storefront_rounded),
                      label: Text(s.knowledgeOpenAssetsButton),
                    ),
                    OutlinedButton.icon(
                      onPressed: onImportLocal,
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(s.knowledgeImportButton),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
