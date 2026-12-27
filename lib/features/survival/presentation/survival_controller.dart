import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/database_provider.dart';
import '../../knowledge/data/zim_header_parser.dart';
import '../../knowledge/domain/knowledge_item.dart';
import '../data/survival_repository.dart';
import '../domain/survival_guide_item.dart';

final survivalRepositoryProvider =
    FutureProvider<SurvivalRepository?>((ref) async {
  try {
    final db = await ref.watch(appDatabaseProvider.future);
    final paths = await ref.watch(storagePathsProvider.future);
    final repo = SurvivalRepository(db: db);
    await repo.purgeLegacyPacks(paths.survivalDir);
    await repo.scanAndImportDirectory(paths.survivalDir);
    return repo;
  } catch (_) {
    return null;
  }
});

class SurvivalState {
  const SurvivalState({
    this.guides = const [],
    this.zimArchives = const [],
    this.selectedCategory,
    this.searchQuery = '',
    this.checkedItems = const {},
    this.isLoading = false,
  });

  final List<SurvivalGuideItem> guides;
  final List<KnowledgeItem> zimArchives;
  final String? selectedCategory;
  final String searchQuery;
  final Map<String, Set<int>> checkedItems;
  final bool isLoading;

  bool get isEmptyAll => guides.isEmpty && zimArchives.isEmpty;

  List<String> get categories {
    final set = <String>{};
    for (final g in guides) {
      set.add(g.category);
    }
    return set.toList()..sort();
  }

  List<SurvivalGuideItem> get visibleGuides {
    if (selectedCategory == null) return guides;
    return guides.where((g) => g.category == selectedCategory).toList();
  }

  bool isChecked(String slug, int index) {
    return checkedItems[slug]?.contains(index) ?? false;
  }

  SurvivalState copyWith({
    List<SurvivalGuideItem>? guides,
    List<KnowledgeItem>? zimArchives,
    String? selectedCategory,
    bool clearCategory = false,
    String? searchQuery,
    Map<String, Set<int>>? checkedItems,
    bool? isLoading,
  }) {
    return SurvivalState(
      guides: guides ?? this.guides,
      zimArchives: zimArchives ?? this.zimArchives,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      searchQuery: searchQuery ?? this.searchQuery,
      checkedItems: checkedItems ?? this.checkedItems,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class SurvivalController extends Notifier<SurvivalState> {
  @override
  SurvivalState build() {
    Future.microtask(loadGuides);
    return const SurvivalState();
  }

  Future<void> loadGuides({bool showLoading = true}) async {
    if (showLoading) {
      state = state.copyWith(isLoading: true);
    }
    try {
      final repo = await ref.read(survivalRepositoryProvider.future);
      if (repo == null) {
        if (showLoading) state = state.copyWith(isLoading: false);
        return;
      }
      final items = state.searchQuery.trim().isEmpty
          ? await repo.getAllGuides()
          : await repo.searchGuides(state.searchQuery);

      // İndirilen resmi Kiwix Survival ZIM arşivlerini tara.
      final paths = await ref.read(storagePathsProvider.future);
      final zims = <KnowledgeItem>[];
      if (await paths.survivalDir.exists()) {
        await for (final entity in paths.survivalDir.list()) {
          if (entity is File && entity.path.toLowerCase().endsWith('.zim')) {
            final stat = await entity.stat();
            final header = await ZimHeaderParser.parseFile(entity);
            final title =
                p.basenameWithoutExtension(entity.path).replaceAll('_', ' ');
            zims.add(
              KnowledgeItem(
                id: p.basename(entity.path),
                title: title,
                filePath: entity.path,
                type: KnowledgeItemType.zim,
                sizeBytes: stat.size,
                articleCount: header?.articleCount,
                zimVersion: header?.versionString,
              ),
            );
          }
        }
      }

      state = state.copyWith(
        guides: items,
        zimArchives: zims,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  void setCategory(String? category) {
    if (category == null) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategory: category);
    }
  }

  Future<void> search(String query) async {
    state = state.copyWith(searchQuery: query);
    await loadGuides(showLoading: false);
  }

  void toggleChecklistItem(String slug, int index) {
    final next = Map<String, Set<int>>.from(state.checkedItems);
    final current = Set<int>.from(next[slug] ?? const {});
    if (current.contains(index)) {
      current.remove(index);
    } else {
      current.add(index);
    }
    next[slug] = current;
    state = state.copyWith(checkedItems: next);
  }
}

final survivalControllerProvider =
    NotifierProvider<SurvivalController, SurvivalState>(
  SurvivalController.new,
);
