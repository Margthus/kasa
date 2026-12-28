import 'dart:async';
import 'dart:io';

import 'package:llama_flutter_android/llama_flutter_android.dart' as llama;

import '../domain/local_model_info.dart';

/// Android'de `llama.cpp` (`llama_flutter_android`) üzerinden GGUF modellerini
/// Vulkan/CPU hızlandırmalı ve streaming token üretimiyle çalıştıran servis.
class LocalLlmService {
  llama.LlamaController? _controller;
  String? _loadedModelPath;
  Completer<void>? _activeGenDone;
  bool _pendingUnload = false;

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
    int contextSize = 1024,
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

    // ARM64 big.LITTLE işlemcilerde 4 performans çekirdeği (4T), yavaş LITTLE çekirdekleri
    // bekleyen 6-8 thread'e göre belirgin şekilde daha hızlı token üretir.
    final resolvedLayers =
        gpuLayers ?? (isMali ? 0 : (gpu?.recommendedGpuLayers ?? 0));
    final resolvedThreads = threads ?? 4;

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
        'You are KASA, a fast, practical offline assistant. Reply in the exact same language as the user (Turkish for Turkish). Be concise, direct, and immediately actionable.',
    int maxTokens = 384,
    double temperature = 0.6,
  }) {
    final ctrl = _controller;
    if (ctrl == null || _loadedModelPath == null) {
      return Stream.error(
        StateError('Önce bir GGUF modeli yüklenmelidir.'),
      );
    }

    // Hızlı prompt prefill için son 4 mesajı gönder.
    final recent = history.length > 4
        ? history.sublist(history.length - 4)
        : history;

    final chatMessages = <llama.ChatMessage>[
      llama.ChatMessage(role: 'system', content: systemPrompt),
      ...recent.map(
        (m) => llama.ChatMessage(role: m.role, content: m.content),
      ),
    ];

    final doneCompleter = Completer<void>();
    _activeGenDone = doneCompleter;
    _pendingUnload = false;

    final rawStream = ctrl.generateChat(
      messages: chatMessages,
      maxTokens: maxTokens,
      temperature: temperature,
      topK: 24,
      repeatLastN: 32,
    );

    final out = StreamController<String>();
    rawStream.listen(
      (token) {
        if (!out.isClosed) out.add(token);
      },
      onError: (Object error, StackTrace st) {
        if (!doneCompleter.isCompleted) doneCompleter.complete();
        if (!out.isClosed) {
          out.addError(error, st);
          out.close();
        }
        if (_pendingUnload) {
          _pendingUnload = false;
          unawaited(_disposeNativeSafely());
        }
      },
      onDone: () {
        if (!doneCompleter.isCompleted) doneCompleter.complete();
        if (!out.isClosed) out.close();
        if (_pendingUnload) {
          _pendingUnload = false;
          unawaited(_disposeNativeSafely());
        }
      },
    );

    return out.stream;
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
    } catch (_) {}

    final active = _activeGenDone;
    if (active != null && !active.isCompleted) {
      // Native llama_decode (OpenMP matris çarpımı) bitmeden dispose çağrılırsa SIGSEGV oluşur.
      // Önce native üretimin bitmesini bekle; süre dolarsa dispose'u onDone'a ertele.
      try {
        await active.future.timeout(const Duration(seconds: 6));
      } on TimeoutException {
        _pendingUnload = true;
        _loadedModelPath = null;
        return;
      }
    }

    await _disposeNativeSafely();
  }

  Future<void> _disposeNativeSafely() async {
    final ctrl = _controller;
    _controller = null;
    _loadedModelPath = null;
    _activeGenDone = null;
    if (ctrl == null) return;
    try {
      // OpenMP worker thread'lerinin bariyerden güvenle çıkması için kısa bekleme.
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await ctrl.dispose();
    } catch (_) {
      // Temizleme sırasında oluşan hataları yoksay.
    }
  }
}
