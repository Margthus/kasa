import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/assistant_repository.dart';
import '../data/local_llm_service.dart';
import '../data/offline_rag_service.dart';
import '../domain/local_model_info.dart';

final localLlmServiceProvider = Provider<LocalLlmService>((ref) {
  final svc = LocalLlmService();
  ref.onDispose(() {
    svc.unloadModel();
  });
  return svc;
});

final assistantRepositoryProvider =
    FutureProvider<AssistantRepository?>((ref) async {
  try {
    final db = await ref.watch(appDatabaseProvider.future);
    final paths = await ref.watch(storagePathsProvider.future);
    return AssistantRepository(db: db, modelsDir: paths.modelsDir);
  } catch (_) {
    return null;
  }
});

class AssistantState {
  const AssistantState({
    this.installedModels = const [],
    this.activeModel,
    this.isModelLoading = false,
    this.isModelLoaded = false,
    this.gpuSummary,
    this.messages = const [],
    this.streamingReply = '',
    this.isGenerating = false,
    this.ragEnabled = true,
    this.activeRagSources = const [],
    this.errorMessage,
  });

  final List<LocalModelInfo> installedModels;
  final LocalModelInfo? activeModel;
  final bool isModelLoading;
  final bool isModelLoaded;
  final DeviceGpuSummary? gpuSummary;
  final List<AssistantMessage> messages;
  final String streamingReply;
  final bool isGenerating;
  final bool ragEnabled;
  final List<RagSource> activeRagSources;
  final String? errorMessage;

  AssistantState copyWith({
    List<LocalModelInfo>? installedModels,
    LocalModelInfo? activeModel,
    bool clearActiveModel = false,
    bool? isModelLoading,
    bool? isModelLoaded,
    DeviceGpuSummary? gpuSummary,
    List<AssistantMessage>? messages,
    String? streamingReply,
    bool? isGenerating,
    bool? ragEnabled,
    List<RagSource>? activeRagSources,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AssistantState(
      installedModels: installedModels ?? this.installedModels,
      activeModel:
          clearActiveModel ? null : (activeModel ?? this.activeModel),
      isModelLoading: isModelLoading ?? this.isModelLoading,
      isModelLoaded: isModelLoaded ?? this.isModelLoaded,
      gpuSummary: gpuSummary ?? this.gpuSummary,
      messages: messages ?? this.messages,
      streamingReply: streamingReply ?? this.streamingReply,
      isGenerating: isGenerating ?? this.isGenerating,
      ragEnabled: ragEnabled ?? this.ragEnabled,
      activeRagSources: activeRagSources ?? this.activeRagSources,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AssistantController extends Notifier<AssistantState> {
  StreamSubscription<String>? _genSub;

  @override
  AssistantState build() {
    ref.onDispose(() {
      _genSub?.cancel();
    });
    Future.microtask(initialize);
    return const AssistantState();
  }

  Future<void> initialize() async {
    final llm = ref.read(localLlmServiceProvider);
    final gpu = await llm.detectGpu();
    final repo = await ref.read(assistantRepositoryProvider.future);
    if (repo == null) {
      state = state.copyWith(gpuSummary: gpu);
      return;
    }

    final models = await repo.listInstalledModels();
    final messages = await repo.getMessages();

    state = state.copyWith(
      installedModels: models,
      activeModel:
          state.activeModel ?? (models.isNotEmpty ? models.first : null),
      isModelLoaded: llm.isModelLoaded,
      gpuSummary: gpu,
      messages: messages,
    );
  }

  Future<void> loadModel(LocalModelInfo model) async {
    state = state.copyWith(
      activeModel: model,
      isModelLoading: true,
      clearError: true,
    );

    try {
      final llm = ref.read(localLlmServiceProvider);
      await llm.loadModel(modelPath: model.filePath);
      final gpu = await llm.detectGpu();
      state = state.copyWith(
        isModelLoading: false,
        isModelLoaded: true,
        gpuSummary: gpu,
      );
    } catch (e) {
      state = state.copyWith(
        isModelLoading: false,
        isModelLoaded: false,
        errorMessage: 'Model yüklenemedi: $e',
      );
    }
  }

  void toggleRag() {
    state = state.copyWith(
      ragEnabled: !state.ragEnabled,
      activeRagSources: !state.ragEnabled ? state.activeRagSources : const [],
    );
  }

  Future<void> unloadModel() async {
    await stopGeneration();
    await ref.read(localLlmServiceProvider).unloadModel();
    state = state.copyWith(isModelLoaded: false, clearError: true);
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.isGenerating) return;

    final activeModel = state.activeModel;
    if (activeModel == null) {
      state = state.copyWith(
        errorMessage: 'Önce Kaynaklar\'dan bir GGUF modeli indirin.',
      );
      return;
    }

    if (!state.isModelLoaded) {
      await loadModel(activeModel);
      if (!state.isModelLoaded) return;
    }

    final repo = await ref.read(assistantRepositoryProvider.future);
    await repo?.saveMessage(
      role: 'user',
      content: text,
      modelName: activeModel.name,
    );

    final updatedMessages = repo != null
        ? await repo.getMessages()
        : [
            ...state.messages,
            AssistantMessage(
              id: DateTime.now().millisecondsSinceEpoch,
              role: 'user',
              content: text,
              modelName: activeModel.name,
              createdAt: DateTime.now(),
            ),
          ];

    // RAG etkinse ZIM arşivleri (HTML + gömülü PDF), PDF dosyaları ve FTS5'ten bağlam çek.
    var systemPrompt = OfflineRagService.baseSystemPrompt;
    var ragSources = const <RagSource>[];
    if (state.ragEnabled && repo != null) {
      final paths = await ref.read(storagePathsProvider.future);
      final rag = await OfflineRagService(
        db: repo.db,
        paths: paths,
      ).retrieve(text);
      systemPrompt = rag.systemPrompt;
      ragSources = rag.sources;
    }

    state = state.copyWith(
      messages: updatedMessages,
      streamingReply: '',
      isGenerating: true,
      activeRagSources: ragSources,
      clearError: true,
    );

    final llm = ref.read(localLlmServiceProvider);
    final buffer = StringBuffer();
    var lastUiPush = DateTime.fromMillisecondsSinceEpoch(0);
    Timer? flushTimer;

    void pushStreamingToUi() {
      lastUiPush = DateTime.now();
      state = state.copyWith(streamingReply: buffer.toString());
    }

    await _genSub?.cancel();
    _genSub = llm
        .generateChat(history: updatedMessages, systemPrompt: systemPrompt)
        .listen(
      (token) {
        buffer.write(token);
        final elapsed = DateTime.now().difference(lastUiPush).inMilliseconds;
        if (elapsed >= 60) {
          flushTimer?.cancel();
          flushTimer = null;
          pushStreamingToUi();
        } else {
          flushTimer ??= Timer(
            Duration(milliseconds: 60 - elapsed),
            () {
              flushTimer = null;
              if (state.isGenerating) {
                pushStreamingToUi();
              }
            },
          );
        }
      },
      onError: (Object error) async {
        flushTimer?.cancel();
        state = state.copyWith(
          isGenerating: false,
          streamingReply: '',
          errorMessage: 'Yanıt üretilemedi: $error',
        );
      },
      onDone: () async {
        flushTimer?.cancel();
        final finalReply = buffer.toString().trim();
        if (finalReply.isNotEmpty) {
          await repo?.saveMessage(
            role: 'assistant',
            content: finalReply,
            modelName: activeModel.name,
          );
          final refreshed = repo != null
              ? await repo.getMessages()
              : [
                  ...state.messages,
                  AssistantMessage(
                    id: DateTime.now().millisecondsSinceEpoch,
                    role: 'assistant',
                    content: finalReply,
                    modelName: activeModel.name,
                    createdAt: DateTime.now(),
                  ),
                ];
          state = state.copyWith(
            messages: refreshed,
            streamingReply: '',
            isGenerating: false,
          );
        } else {
          state = state.copyWith(streamingReply: '', isGenerating: false);
        }
      },
    );
  }

  Future<void> stopGeneration() async {
    if (!state.isGenerating) return;
    await ref.read(localLlmServiceProvider).stop();
    await _genSub?.cancel();
    _genSub = null;

    final partial = state.streamingReply.trim();
    if (partial.isNotEmpty && state.activeModel != null) {
      final repo = await ref.read(assistantRepositoryProvider.future);
      await repo?.saveMessage(
        role: 'assistant',
        content: partial,
        modelName: state.activeModel!.name,
      );
      final refreshed = repo != null ? await repo.getMessages() : state.messages;
      state = state.copyWith(
        messages: refreshed,
        streamingReply: '',
        isGenerating: false,
      );
    } else {
      state = state.copyWith(streamingReply: '', isGenerating: false);
    }
  }

  Future<void> clearHistory() async {
    final repo = await ref.read(assistantRepositoryProvider.future);
    await repo?.clearHistory();
    state = state.copyWith(messages: const [], streamingReply: '');
  }

  Future<void> importLocalGguf() async {
    final repo = await ref.read(assistantRepositoryProvider.future);
    if (repo == null) return;

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['gguf'],
    );
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) return;

    final model = await repo.importLocalGguf(File(path));
    await initialize();
    state = state.copyWith(activeModel: model);
  }
}

final assistantControllerProvider =
    NotifierProvider<AssistantController, AssistantState>(
  AssistantController.new,
);
