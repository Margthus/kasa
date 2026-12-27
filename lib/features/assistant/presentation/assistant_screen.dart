import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/downloads/download_package.dart';
import '../../system_manager/domain/market_package.dart';
import '../../system_manager/presentation/system_manager_controller.dart';
import '../domain/local_model_info.dart';
import 'assistant_controller.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(assistantControllerProvider);
    final controller = ref.read(assistantControllerProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    if (state.streamingReply.isNotEmpty) {
      _scrollToBottom();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Local AI'),
        actions: [
          if (state.isModelLoaded)
            IconButton(
              tooltip: 'Modeli RAM\'den Boşalt',
              icon: const Icon(Icons.eject_rounded),
              onPressed: state.isGenerating || state.isModelLoading
                  ? null
                  : () => controller.unloadModel(),
            ),
          if (state.messages.isNotEmpty)
            IconButton(
              tooltip: 'Sohbeti Temizle',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => controller.clearHistory(),
            ),
          IconButton(
            tooltip: 'Modelleri Yenile',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => controller.initialize(),
          ),
        ],
      ),
      body: state.installedModels.isEmpty
          ? _EmptyModelsState(
              gpuSummary: state.gpuSummary,
              onOpenMarket: () {
                ref
                    .read(systemManagerControllerProvider.notifier)
                    .setCategory(KasaPackageType.aiModel);
                context.push('/system-manager');
              },
              onImportGguf: () => controller.importLocalGguf(),
            )
          : Column(
              children: [
                // Üst Model & GPU/RAM Durum Çubuğu
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.memory_rounded,
                                size: 20,
                                color: state.isModelLoaded
                                    ? colorScheme.secondary
                                    : colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<LocalModelInfo>(
                                    isExpanded: true,
                                    isDense: true,
                                    value: state.activeModel,
                                    items: state.installedModels.map((m) {
                                      return DropdownMenuItem(
                                        value: m,
                                        child: Text(
                                          '${m.name} (${formatBytes(m.sizeBytes)})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: state.isModelLoading ||
                                            state.isGenerating
                                        ? null
                                        : (m) {
                                            if (m != null) {
                                              controller.loadModel(m);
                                            }
                                          },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (state.isModelLoading)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              else if (!state.isModelLoaded &&
                                  state.activeModel != null)
                                FilledButton.tonal(
                                  onPressed: () =>
                                      controller.loadModel(state.activeModel!),
                                  child: const Text('Yükle'),
                                )
                              else
                                Text(
                                  'Hazır',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: colorScheme.secondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                            ],
                          ),
                          if (state.gpuSummary != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    state.gpuSummary!.displayBadge,
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ),
                                FilterChip(
                                  visualDensity: VisualDensity.compact,
                                  label: const Text('RAG Bağlamı'),
                                  selected: state.ragEnabled,
                                  onSelected: state.isGenerating
                                      ? null
                                      : (_) => controller.toggleRag(),
                                ),
                              ],
                            ),
                          ] else ...[
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilterChip(
                                visualDensity: VisualDensity.compact,
                                label: const Text('RAG Bağlamı'),
                                selected: state.ragEnabled,
                                onSelected: state.isGenerating
                                    ? null
                                    : (_) => controller.toggleRag(),
                              ),
                            ),
                          ],
                          if (state.activeRagSources.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: state.activeRagSources.map((src) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${src.typeBadge}: ${src.title}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          if (state.errorMessage != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              state.errorMessage!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: colorScheme.error),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Sohbet Mesaj Listesi
                Expanded(
                  child: state.messages.isEmpty && state.streamingReply.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              state.isModelLoaded
                                  ? 'Model RAM\'de hazır. İnternet olmadan istediğini sorabilirsin.'
                                  : 'Soru gönderdiğinde seçili GGUF modeli otomatik olarak cihazına yüklenecek.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                          itemCount: state.messages.length +
                              (state.isGenerating ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == state.messages.length) {
                              return _ChatBubble(
                                isUser: false,
                                text: state.streamingReply.isEmpty
                                    ? 'Düşünüyor...'
                                    : '${state.streamingReply} ▌',
                              );
                            }
                            final msg = state.messages[index];
                            return _ChatBubble(
                              isUser: msg.isUser,
                              text: msg.content,
                            );
                          },
                        ),
                ),

                // Mesaj Giriş Alanı
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputCtrl,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(controller),
                            decoration: InputDecoration(
                              hintText: 'Çevrimdışı asistana sor...',
                              filled: true,
                              fillColor: colorScheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: colorScheme.outline,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: colorScheme.outline,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (state.isGenerating)
                          FilledButton(
                            onPressed: () => controller.stopGeneration(),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.all(14),
                            ),
                            child: const Icon(Icons.stop_rounded),
                          )
                        else
                          FilledButton(
                            onPressed: () => _send(controller),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.all(14),
                            ),
                            child: const Icon(Icons.send_rounded),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  void _send(AssistantController controller) {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    controller.sendMessage(text);
    _scrollToBottom();
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.isUser, required this.text});

  final bool isUser;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser
              ? colorScheme.primary.withValues(alpha: 0.22)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUser ? colorScheme.primary : colorScheme.outline,
          ),
        ),
        child: SelectableText(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
        ),
      ),
    );
  }
}

class _EmptyModelsState extends StatelessWidget {
  const _EmptyModelsState({
    required this.gpuSummary,
    required this.onOpenMarket,
    required this.onImportGguf,
  });

  final DeviceGpuSummary? gpuSummary;
  final VoidCallback onOpenMarket;
  final VoidCallback onImportGguf;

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
                  Icons.memory_rounded,
                  size: 48,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  'Henüz Yerel AI Modeli Kurulu Değil',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Paket Marketi\'nden 469 MB\'lık Qwen 2.5 0.5B veya 1.5B/3B GGUF modellerini indirebilir ya da cihazındaki bir .gguf dosyasını ekleyebilirsin.',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (gpuSummary != null) ...[
                  const SizedBox(height: 10),
                  Chip(label: Text(gpuSummary!.displayBadge)),
                ],
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: onOpenMarket,
                      icon: const Icon(Icons.storefront_rounded),
                      label: const Text('Paket Marketi (AI Modelleri)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onImportGguf,
                      icon: const Icon(Icons.upload_file_rounded),
                      label: const Text('Cihazdan .GGUF Ekle'),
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
