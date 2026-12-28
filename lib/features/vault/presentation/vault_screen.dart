import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import 'vault_controller.dart';

class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vaultControllerProvider);
    final controller = ref.read(vaultControllerProvider.notifier);
    final s = ref.watch(appStringsProvider);

    if (!state.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!state.isUnlocked) {
      return _buildLockGate(context, state, controller, s);
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Personal Vault'),
        actions: [
          IconButton(
            tooltip: s.vaultLockTooltip,
            icon: const Icon(Icons.lock_rounded),
            onPressed: () {
              _pinController.clear();
              controller.lock();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateNoteDialog(context, controller, s),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.vaultNewNoteButton),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: controller.searchNotes,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: s.vaultSearchHint,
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
          Expanded(
            child: state.notes.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        s.vaultEmptyNotes,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: state.notes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final note = state.notes[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          title: Text(
                            note.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  note.content,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (note.tags.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '#${note.tags.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).join('  #')}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Sil',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => controller.deleteNote(note.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockGate(
    BuildContext context,
    VaultState state,
    VaultController controller,
    AppStrings s,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isSetup = !state.hasPin;

    return Scaffold(
      appBar: AppBar(title: const Text('Personal Vault')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSetup ? Icons.enhanced_encryption_rounded : Icons.lock_rounded,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isSetup ? s.vaultSetupPinTitle : s.vaultLockedTitle,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSetup ? s.vaultSetupPinSubtitle : s.vaultLockedSubtitle,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: InputDecoration(
                      labelText: isSetup ? s.vaultNewPinHint : 'PIN',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      state.errorMessage!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final pin = _pinController.text.trim();
                        if (isSetup) {
                          controller.setupPin(pin);
                        } else {
                          controller.unlockWithPin(pin);
                        }
                      },
                      child: Text(
                        isSetup
                            ? s.vaultCreateUnlockButton
                            : s.vaultUnlockButton,
                      ),
                    ),
                  ),
                  if (!isSetup && state.biometricAvailable) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: controller.unlockWithBiometrics,
                        icon: const Icon(Icons.fingerprint_rounded),
                        label: Text(s.vaultBiometricButton),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateNoteDialog(
    BuildContext context,
    VaultController controller,
    AppStrings s,
  ) async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final tagsCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.vaultNewNoteTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(labelText: s.vaultTitleLabel),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tagsCtrl,
                decoration: InputDecoration(
                  labelText: s.vaultTagsLabel,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: contentCtrl,
                maxLines: 4,
                decoration: InputDecoration(labelText: s.vaultContentLabel),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.saveAction),
          ),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await controller.createNote(
        title: titleCtrl.text,
        content: contentCtrl.text,
        tags: tagsCtrl.text,
      );
    }

    titleCtrl.dispose();
    contentCtrl.dispose();
    tagsCtrl.dispose();
  }
}
