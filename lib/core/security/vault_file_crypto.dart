import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Personal Vault içindeki dosyaları AES-256-GCM ile şifreler ve çözer.
///
/// Format: [12 byte nonce] + [ciphertext] + [16 byte GCM MAC]
class VaultFileCryptoService {
  VaultFileCryptoService() : _algorithm = AesGcm.with256bits();

  final AesGcm _algorithm;

  SecretKey _deriveKey(String base64MasterKey) {
    final raw = base64Url.decode(base64MasterKey);
    if (raw.length != 32) {
      throw ArgumentError('AES-256 için 32 byte anahtar gereklidir.');
    }
    return SecretKey(raw);
  }

  /// Verilen ham byte'ları AES-256-GCM ile şifreler.
  Future<Uint8List> encryptBytes({
    required Uint8List plainBytes,
    required String base64MasterKey,
  }) async {
    final secretKey = _deriveKey(base64MasterKey);
    final secretBox = await _algorithm.encrypt(
      plainBytes,
      secretKey: secretKey,
    );

    final out = BytesBuilder(copy: false)
      ..add(secretBox.nonce)
      ..add(secretBox.cipherText)
      ..add(secretBox.mac.bytes);
    return out.toBytes();
  }

  /// Şifreli byte'ları AES-256-GCM ile doğrular ve çözer.
  /// Veri bozulmuşsa [SecretBoxAuthenticationError] fırlatır.
  Future<Uint8List> decryptBytes({
    required Uint8List encryptedBytes,
    required String base64MasterKey,
  }) async {
    const nonceLength = 12;
    const macLength = 16;
    if (encryptedBytes.length < nonceLength + macLength) {
      throw const FormatException('Geçersiz şifreli KASA dosyası.');
    }

    final nonce = encryptedBytes.sublist(0, nonceLength);
    final macStart = encryptedBytes.length - macLength;
    final cipherText = encryptedBytes.sublist(nonceLength, macStart);
    final macBytes = encryptedBytes.sublist(macStart);

    final secretKey = _deriveKey(base64MasterKey);
    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    final clear = await _algorithm.decrypt(
      secretBox,
      secretKey: secretKey,
    );
    return Uint8List.fromList(clear);
  }

  Future<File> encryptToFile({
    required Uint8List plainBytes,
    required File destinationFile,
    required String base64MasterKey,
  }) async {
    final encrypted = await encryptBytes(
      plainBytes: plainBytes,
      base64MasterKey: base64MasterKey,
    );
    await destinationFile.parent.create(recursive: true);
    return destinationFile.writeAsBytes(encrypted, flush: true);
  }

  Future<Uint8List> decryptFromFile({
    required File encryptedFile,
    required String base64MasterKey,
  }) async {
    final bytes = await encryptedFile.readAsBytes();
    return decryptBytes(
      encryptedBytes: bytes,
      base64MasterKey: base64MasterKey,
    );
  }
}
