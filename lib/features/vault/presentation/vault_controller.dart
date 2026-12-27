import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/security/vault_lock_service.dart';
import '../data/vault_repository.dart';

final vaultLockServiceProvider = Provider<VaultLockService>(
  (ref) => VaultLockService(),
);

final vaultRepositoryProvider = FutureProvider<VaultRepository?>((ref) async {
  try {
    final db = await ref.watch(appDatabaseProvider.future);
    final paths = await ref.watch(storagePathsProvider.future);
    final key = await ref.watch(vaultKeyServiceProvider).getOrCreateDatabaseKey();
    return VaultRepository(
      db: db,
      vaultDir: paths.vaultDir,
      masterKeyBase64: key,
    );
  } catch (_) {
    return null;
  }
});

class VaultState {
  const VaultState({
    this.isInitialized = false,
    this.hasPin = false,
    this.isUnlocked = false,
    this.biometricAvailable = false,
    this.notes = const [],
    this.searchQuery = '',
    this.errorMessage,
  });

  final bool isInitialized;
  final bool hasPin;
  final bool isUnlocked;
  final bool biometricAvailable;
  final List<VaultNote> notes;
  final String searchQuery;
  final String? errorMessage;

  VaultState copyWith({
    bool? isInitialized,
    bool? hasPin,
    bool? isUnlocked,
    bool? biometricAvailable,
    List<VaultNote>? notes,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VaultState(
      isInitialized: isInitialized ?? this.isInitialized,
      hasPin: hasPin ?? this.hasPin,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      notes: notes ?? this.notes,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class VaultController extends Notifier<VaultState> {
  @override
  VaultState build() {
    Future.microtask(_init);
    return const VaultState();
  }

  Future<void> _init() async {
    final lockService = ref.read(vaultLockServiceProvider);
    final hasPin = await lockService.hasPinConfigured();
    final bio = await lockService.isBiometricAvailable();
    state = state.copyWith(
      isInitialized: true,
      hasPin: hasPin,
      biometricAvailable: bio,
    );
  }

  Future<void> setupPin(String pin) async {
    if (pin.length < 4 || pin.length > 8) {
      state = state.copyWith(
        errorMessage: 'PIN 4 ile 8 hane arasında olmalıdır.',
      );
      return;
    }
    await ref.read(vaultLockServiceProvider).setPin(pin);
    state = state.copyWith(
      hasPin: true,
      isUnlocked: true,
      clearError: true,
    );
    await loadNotes();
  }

  Future<void> unlockWithPin(String pin) async {
    final ok = await ref.read(vaultLockServiceProvider).verifyPin(pin);
    if (!ok) {
      state = state.copyWith(errorMessage: 'Hatalı PIN. Tekrar deneyin.');
      return;
    }
    state = state.copyWith(isUnlocked: true, clearError: true);
    await loadNotes();
  }

  Future<void> unlockWithBiometrics() async {
    final ok = await ref.read(vaultLockServiceProvider).authenticateWithBiometrics(
          reason: 'KASA Personal Vault kilidini açmak için doğrulayın',
        );
    if (ok) {
      state = state.copyWith(isUnlocked: true, clearError: true);
      await loadNotes();
    }
  }

  void lock() {
    state = state.copyWith(
      isUnlocked: false,
      notes: const [],
      searchQuery: '',
      clearError: true,
    );
  }

  Future<void> loadNotes() async {
    if (!state.isUnlocked) return;
    final repo = await ref.read(vaultRepositoryProvider.future);
    if (repo == null) return;

    final items = state.searchQuery.trim().isEmpty
        ? await repo.getAllNotes()
        : await repo.searchNotes(state.searchQuery);
    state = state.copyWith(notes: items);
  }

  Future<void> searchNotes(String query) async {
    state = state.copyWith(searchQuery: query);
    await loadNotes();
  }

  Future<void> createNote({
    required String title,
    required String content,
    String tags = '',
  }) async {
    final repo = await ref.read(vaultRepositoryProvider.future);
    if (repo == null) return;
    await repo.createNote(title: title, content: content, tags: tags);
    await loadNotes();
  }

  Future<void> deleteNote(int id) async {
    final repo = await ref.read(vaultRepositoryProvider.future);
    if (repo == null) return;
    await repo.deleteNote(id);
    await loadNotes();
  }
}

final vaultControllerProvider =
    NotifierProvider<VaultController, VaultState>(VaultController.new);
