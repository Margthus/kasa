import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Personal Vault ve SQLCipher veritabanı şifreleme anahtarını
/// Android Keystore destekli güvenli depolamada yönetir.
class VaultKeyService {
  VaultKeyService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _dbKeyName = 'kasa_sqlcipher_master_key_v1';
  final FlutterSecureStorage _storage;

  Future<String> getOrCreateDatabaseKey() async {
    final existing = await _storage.read(key: _dbKeyName);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final encoded = base64UrlEncode(bytes);
    await _storage.write(key: _dbKeyName, value: encoded);
    return encoded;
  }
}
