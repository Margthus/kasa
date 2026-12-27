import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kasa/core/database/app_database.dart';
import 'package:kasa/features/knowledge/data/knowledge_repository.dart';
import 'package:kasa/features/knowledge/data/local_zim_server.dart';
import 'package:kasa/features/knowledge/data/zim_header_parser.dart';
import 'package:kasa/features/knowledge/domain/knowledge_item.dart';
import 'package:path/path.dart' as p;

Uint8List _buildMockZimHeader({
  int major = 6,
  int minor = 1,
  int articleCount = 125000,
  int clusterCount = 420,
}) {
  final bytes = Uint8List(80);
  final data = ByteData.sublistView(bytes);
  data.setUint32(0, ZimHeaderParser.zimMagicNumber, Endian.little);
  data.setUint16(4, major, Endian.little);
  data.setUint16(6, minor, Endian.little);
  data.setUint32(24, articleCount, Endian.little);
  data.setUint32(28, clusterCount, Endian.little);
  return bytes;
}

void main() {
  test('ZimHeaderParser parses valid OpenZIM header and rejects invalid data',
      () {
    final valid = ZimHeaderParser.parseBytes(_buildMockZimHeader());
    expect(valid, isNotNull);
    expect(valid!.versionString, '6.1');
    expect(valid.articleCount, 125000);
    expect(valid.clusterCount, 420);

    final invalid = ZimHeaderParser.parseBytes(Uint8List(80));
    expect(invalid, isNull);
  });

  test('LocalZimServer serves archive landing HTML over 127.0.0.1', () async {
    final server = LocalZimServer();
    const archive = KnowledgeItem(
      id: 'wiki.zim',
      title: 'Wikipedia TR Test',
      filePath: '/tmp/wiki.zim',
      type: KnowledgeItemType.zim,
      sizeBytes: 1024 * 1024,
      articleCount: 54000,
      zimVersion: '6.1',
    );

    final uri = await server.startForArchive(archive);
    expect(uri.host, '127.0.0.1');
    expect(server.isRunning, isTrue);

    final response = await http.get(uri);
    expect(response.statusCode, 200);
    expect(response.body, contains('Wikipedia TR Test'));
    expect(response.body, contains('54000'));

    await server.stop();
    expect(server.isRunning, isFalse);
  });

  test('KnowledgeRepository lists ZIM/PDF files and searches via FTS5',
      () async {
    final db = AppDatabase.inMemory();
    final tempDir = await Directory.systemTemp.createTemp('kasa_kb_test_');
    try {
      final zimFile = File(p.join(tempDir.path, 'wikipedia_tr_mini.zim'));
      await zimFile.writeAsBytes(_buildMockZimHeader(articleCount: 42000));

      final pdfFile = File(p.join(tempDir.path, 'ilk_yardim_kitabi.pdf'));
      await pdfFile.writeAsString('%PDF-1.4 dummy');

      final repo = KnowledgeRepository(db: db, knowledgeDir: tempDir);
      final all = await repo.listAllItems();
      expect(all, hasLength(2));

      final zimItem = all.firstWhere((e) => e.type == KnowledgeItemType.zim);
      expect(zimItem.articleCount, 42000);
      expect(zimItem.zimVersion, '6.1');

      final hits = await repo.searchItems('yardim');
      expect(hits, hasLength(1));
      expect(hits.first.type, KnowledgeItemType.pdf);
    } finally {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
