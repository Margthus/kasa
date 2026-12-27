import 'dart:io';

import 'package:llama_flutter_android/llama_flutter_android.dart' as llama;

import '../domain/local_model_info.dart';

/// Android'de `llama.cpp` (`llama_flutter_android`) üzerinden GGUF modellerini
/// Vulkan/CPU hızlandırmalı ve streaming token üretimiyle çalıştıran servis.
class LocalLlmService {
  llama.LlamaController? _controller;
  String? _loadedModelPath;

  bool get isSupported => Platform.isAndroid;
  bool get isModelLoaded => _loadedModelPath != null;
  String? get loadedModelPath => _loadedModelPath;

  llama.LlamaController _ensureController() {
    return _controller ??= llama.LlamaController();
  }

  Future<DeviceGpuSummary?> detectGpu() async {
    if (!isSupported) return null;
    try {
      final info = await _ensureController().detectGpu();
      return DeviceGpuSummary(
        vulkanSupported: info.vulkanSupported,
        gpuName: info.gpuName,
        freeRamMb: info.freeRamBytes ~/ (1024 * 1024),
        recommendedGpuLayers: info.recommendedGpuLayers,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> loadModel({
    required String modelPath,
    int? threads,
    int contextSize = 1536,
    int? gpuLayers,
  }) async {
    if (!isSupported) {
      throw UnsupportedError('Yerel llama.cpp yalnızca Android cihazda çalışır.');
    }

    final ctrl = _ensureController();
    if (_loadedModelPath != null) {
      await unloadModel();
    }

    final gpu = await detectGpu();
    final isMali = gpu != null && gpu.gpuName.toLowerCase().contains('mali');

    // Giriş seviyesi Mali GPU'larda Vulkan yerine 6-thread ARM64 NEON CPU 2-3x daha hızlıdır.
    final resolvedLayers =
        gpuLayers ?? (isMali ? 0 : (gpu?.recommendedGpuLayers ?? 0));
    final resolvedThreads = threads ?? (resolvedLayers == 0 ? 6 : 4);

    await ctrl.loadModel(
      modelPath: modelPath,
      threads: resolvedThreads,
      contextSize: contextSize,
      gpuLayers: resolvedLayers,
    );
    _loadedModelPath = modelPath;
  }

  Stream<String> generateChat({
    required List<AssistantMessage> history,
    String systemPrompt =
        'You are KASA, a helpful, friendly, and knowledgeable general-purpose assistant. Always answer the user directly and helpfully in the exact same language they use (reply in Turkish when asked in Turkish).',
    int maxTokens = 512,
    double temperature = 0.7,
  }) {
    final ctrl = _controller;
    if (ctrl == null || _loadedModelPath == null) {
      return Stream.error(
        StateError('Önce bir GGUF modeli yüklenmelidir.'),
      );
    }

    // Bağlam penceresini aşmamak için son 8 mesajı gönder.
    final recent = history.length > 8
        ? history.sublist(history.length - 8)
        : history;

    final chatMessages = <llama.ChatMessage>[
      llama.ChatMessage(role: 'system', content: systemPrompt),
      ...recent.map(
        (m) => llama.ChatMessage(role: m.role, content: m.content),
      ),
    ];

    return ctrl.generateChat(
      messages: chatMessages,
      maxTokens: maxTokens,
      temperature: temperature,
    );
  }

  Future<void> stop() async {
    try {
      await _controller?.stop();
    } catch (_) {
      // Zaten durmuş olabilir.
    }
  }

  Future<void> unloadModel() async {
    try {
      await _controller?.stop();
      // OpenMP (libggml-cpu) worker thread'lerinin aktif matris çarpımından
      // güvenle çıkması için kısa bekleme (SIGSEGV koruması).
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await _controller?.dispose();
    } catch (_) {
      // Temizleme sırasında oluşan hataları yoksay.
    } finally {
      _controller = null;
      _loadedModelPath = null;
    }
  }
}
