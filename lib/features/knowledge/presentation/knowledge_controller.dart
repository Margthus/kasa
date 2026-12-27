import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/knowledge_repository.dart';
import '../domain/knowledge_item.dart';

final knowledgeRepositoryProvider =
    FutureProvider<KnowledgeRepository?>((ref) async {
  try {
    final db = await ref.watch(appDatabaseProvider.future);
    final paths = await ref.watch(storagePathsProvider.future);
    return KnowledgeRepository(db: db, knowledgeDir: paths.zimDir);
  } catch (_) {
    return null;
  }
});

class KnowledgeState {
  const KnowledgeState({
    this.items = const [],
    this.selectedFilter,
    this.searchQuery = '',
    this.isLoading = false,
    this.statusMessage,
  });

  final List<KnowledgeItem> items;
  final KnowledgeItemType? selectedFilter;
  final String searchQuery;
  final bool isLoading;
  final String? statusMessage;

  List<KnowledgeItem> get visibleItems {
    if (selectedFilter == null) return items;
    return items.where((i) => i.type == selectedFilter).toList();
  }

  KnowledgeState copyWith({
    List<KnowledgeItem>? items,
    KnowledgeItemType? selectedFilter,
    bool clearFilter = false,
    String? searchQuery,
    bool? isLoading,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return KnowledgeState(
      items: items ?? this.items,
      selectedFilter:
          clearFilter ? null : (selectedFilter ?? this.selectedFilter),
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      statusMessage:
          clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class KnowledgeController extends Notifier<KnowledgeState> {
  @override
  KnowledgeState build() {
    Future.microtask(loadItems);
    return const KnowledgeState();
  }

  Future<void> loadItems({bool showLoading = true}) async {
    if (showLoading) {
      state = state.copyWith(isLoading: true, clearStatus: true);
    }
    try {
      final repo = await ref.read(knowledgeRepositoryProvider.future);
      if (repo == null) {
        if (showLoading) state = state.copyWith(isLoading: false);
        return;
      }
      final items = state.searchQuery.trim().isEmpty
          ? await repo.listAllItems()
          : await repo.searchItems(state.searchQuery);
      state = state.copyWith(items: items, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  void setFilter(KnowledgeItemType? filter) {
    if (filter == null) {
      state = state.copyWith(clearFilter: true);
    } else {
      state = state.copyWith(selectedFilter: filter);
    }
  }

  Future<void> search(String query) async {
    state = state.copyWith(searchQuery: query);
    await loadItems(showLoading: false);
  }

  Future<void> importFromDevice() async {
    final repo = await ref.read(knowledgeRepositoryProvider.future);
    if (repo == null) return;

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'zim'],
    );
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) return;

    state = state.copyWith(isLoading: true);
    try {
      await repo.importLocalFile(File(path));
      await loadItems();
      state = state.copyWith(
        statusMessage: 'Dosya Knowledge Base arşivine eklendi.',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        statusMessage: 'Dosya eklenemedi: $e',
      );
    }
  }

  Future<void> deleteItem(KnowledgeItem item) async {
    final repo = await ref.read(knowledgeRepositoryProvider.future);
    if (repo == null) return;
    await repo.deleteItem(item);
    await loadItems();
  }
}

final knowledgeControllerProvider =
    NotifierProvider<KnowledgeController, KnowledgeState>(
  KnowledgeController.new,
);
