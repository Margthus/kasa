import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/database/app_database.dart';
import 'package:kasa/features/assistant/data/assistant_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late AssistantRepository repo;

  setUp(() async {
    db = AppDatabase.inMemory();
    tempDir = await Directory.systemTemp.createTemp('kasa_ai_test_');
    repo = AssistantRepository(db: db, modelsDir: tempDir);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('lists .gguf models sorted by size and persists chat messages',
      () async {
    final small = File(p.join(tempDir.path, 'qwen2.5-0.5b.gguf'));
    await small.writeAsBytes(List<int>.filled(128, 1));

    final big = File(p.join(tempDir.path, 'qwen2.5-1.5b.gguf'));
    await big.writeAsBytes(List<int>.filled(512, 2));

    final ignored = File(p.join(tempDir.path, 'notes.txt'));
    await ignored.writeAsString('ignore');

    final models = await repo.listInstalledModels();
    expect(models, hasLength(2));
    expect(models.first.id, 'qwen2.5-0.5b.gguf');
    expect(models.last.id, 'qwen2.5-1.5b.gguf');

    await repo.saveMessage(
      role: 'user',
      content: 'Suyu nasıl arıtırım?',
      modelName: 'qwen2.5-0.5b',
    );
    await repo.saveMessage(
      role: 'assistant',
      content: 'Suyu temiz bezden süzüp en az 1 dakika kaynatın.',
      modelName: 'qwen2.5-0.5b',
    );

    final history = await repo.getMessages();
    expect(history, hasLength(2));
    expect(history.first.isUser, isTrue);
    expect(history.last.isUser, isFalse);

    await repo.clearHistory();
    expect(await repo.getMessages(), isEmpty);
  });
}
