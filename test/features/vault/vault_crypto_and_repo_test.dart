import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/database/app_database.dart';
import 'package:kasa/core/security/vault_file_crypto.dart';
import 'package:kasa/features/vault/data/vault_repository.dart';

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late String masterKey;
  late VaultRepository repo;

  setUp(() async {
    db = AppDatabase.inMemory();
    tempDir = await Directory.systemTemp.createTemp('kasa_vault_test_');
    masterKey = base64UrlEncode(List<int>.generate(32, (i) => i + 1));
    repo = VaultRepository(
      db: db,
      vaultDir: tempDir,
      masterKeyBase64: masterKey,
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('AES-256-GCM encrypts, decrypts, and detects tampered bytes', () async {
    final crypto = VaultFileCryptoService();
    final plain = Uint8List.fromList(utf8.encode('Gizli kimlik ve kan grubu'));

    final encrypted = await crypto.encryptBytes(
      plainBytes: plain,
      base64MasterKey: masterKey,
    );
    expect(encrypted, isNot(equals(plain)));

    final decrypted = await crypto.decryptBytes(
      encryptedBytes: encrypted,
      base64MasterKey: masterKey,
    );
    expect(decrypted, equals(plain));

    // Tek bir byte değiştirildiğinde doğrulama hatası fırlatmalı
    final tampered = Uint8List.fromList(encrypted);
    tampered[tampered.length - 1] ^= 0xFF;

    await expectLater(
      crypto.decryptBytes(
        encryptedBytes: tampered,
        base64MasterKey: masterKey,
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });

  test('VaultRepository manages notes (FTS5) and encrypted files', () async {
    final id = await repo.createNote(
      title: 'Acil Toplanma Planı',
      content: 'Aile buluşma noktası parkın kuzey girişi.',
      tags: 'aile,acil',
    );

    final hits = await repo.searchNotes('kuzey');
    expect(hits, hasLength(1));
    expect(hits.first.id, id);

    // Kısmi önek, kelime ortası ve Türkçe aksan-bağımsız aramalar
    expect(await repo.searchNotes('kuz'), hasLength(1));
    expect(await repo.searchNotes('topla'), hasLength(1));
    expect(await repo.searchNotes('plani'), hasLength(1));
    expect(await repo.searchNotes('aile gir'), hasLength(1));

    await repo.deleteNote(id);
    expect(await repo.getAllNotes(), isEmpty);
    expect(await repo.searchNotes('kuzey'), isEmpty);

    // Şifreli dosya testi
    final secretData = Uint8List.fromList(utf8.encode('PASAPORT_KOPYASI'));
    final encFile = await repo.saveEncryptedFile(
      fileName: 'pasaport.txt',
      plainBytes: secretData,
    );

    expect(encFile.path.endsWith('.kasaenc'), isTrue);
    expect(await repo.listEncryptedFiles(), hasLength(1));
    expect(await repo.readDecryptedFile(encFile), equals(secretData));

    await repo.deleteEncryptedFile(encFile);
    expect(await repo.listEncryptedFiles(), isEmpty);
  });
}
