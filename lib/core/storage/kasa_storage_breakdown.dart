import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import 'storage_paths.dart';

/// KASA veri dizinlerindeki kategori bazlı gerçek disk kullanımı.
class KasaStorageBreakdown {
  const KasaStorageBreakdown({
    this.llmBytes = 0,
    this.pdfBytes = 0,
    this.zimBytes = 0,
    this.mapsBytes = 0,
    this.otherBytes = 0,
  });

  static const empty = KasaStorageBreakdown();

  final int llmBytes;
  final int pdfBytes;
  final int zimBytes;
  final int mapsBytes;
  final int otherBytes;

  int get totalBytes =>
      llmBytes + pdfBytes + zimBytes + mapsBytes + otherBytes;

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const kb = 1024.0;
    const mb = kb * 1024.0;
    const gb = mb * 1024.0;
    if (bytes >= gb) {
      return '${(bytes / gb).toStringAsFixed(2)} GB';
    }
    if (bytes >= mb) {
      return '${(bytes / mb).toStringAsFixed(1)} MB';
    }
    if (bytes >= kb) {
      return '${(bytes / kb).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }
}

class KasaStorageScanner {
  const KasaStorageScanner();

  Future<KasaStorageBreakdown> scan() async {
    try {
      final paths = await StoragePaths.initialize();

      final llm = await _dirSize(paths.modelsDir);
      final maps = await _dirSize(paths.mapsDir);
      final survival = await _dirSize(paths.survivalDir);
      final vault = await _dirSize(paths.vaultDir);
      final db = await _dirSize(paths.databaseDir);

      var pdf = 0;
      var zim = 0;
      var knowledgeOther = 0;

      if (await paths.zimDir.exists()) {
        await for (final entity in paths.zimDir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is! File) continue;
          final size = await _safeLength(entity);
          final ext = p.extension(entity.path).toLowerCase();
          if (ext == '.pdf') {
            pdf += size;
          } else if (ext == '.zim') {
            zim += size;
          } else {
            knowledgeOther += size;
          }
        }
      }

      return KasaStorageBreakdown(
        llmBytes: llm,
        pdfBytes: pdf,
        zimBytes: zim,
        mapsBytes: maps,
        otherBytes: survival + vault + db + knowledgeOther,
      );
    } on MissingPluginException {
      return KasaStorageBreakdown.empty;
    } catch (_) {
      return KasaStorageBreakdown.empty;
    }
  }

  Future<int> _dirSize(Directory dir) async {
    if (!await dir.exists()) return 0;
    var total = 0;
    try {
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) {
          total += await _safeLength(entity);
        }
      }
    } catch (_) {
      // Erişilemeyen dosya varsa atla.
    }
    return total;
  }

  Future<int> _safeLength(File file) async {
    try {
      return await file.length();
    } catch (_) {
      return 0;
    }
  }
}

final kasaStorageBreakdownProvider =
    FutureProvider.autoDispose<KasaStorageBreakdown>((ref) {
      return const KasaStorageScanner().scan();
    });
