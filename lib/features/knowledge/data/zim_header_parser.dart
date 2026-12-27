import 'dart:io';
import 'dart:typed_data';

/// OpenZIM ikili dosya başlığından (ilk 80 byte) okunan temel arşiv bilgileri.
class ZimHeaderInfo {
  const ZimHeaderInfo({
    required this.majorVersion,
    required this.minorVersion,
    required this.articleCount,
    required this.clusterCount,
  });

  final int majorVersion;
  final int minorVersion;
  final int articleCount;
  final int clusterCount;

  String get versionString => '$majorVersion.$minorVersion';
}

/// OpenZIM spesifikasyonuna göre `.zim` dosyasının 80 byte'lık başlığını doğrular ve okur.
///
/// Magic number (little-endian uint32): `0x044D495A` (`Z`, `I`, `M`, `\x04`).
class ZimHeaderParser {
  static const int zimMagicNumber = 0x044D495A;
  static const int minHeaderBytes = 80;

  static Future<ZimHeaderInfo?> parseFile(File file) async {
    if (!await file.exists()) return null;
    final raf = await file.open();
    try {
      final length = await raf.length();
      if (length < minHeaderBytes) return null;
      final bytes = await raf.read(minHeaderBytes);
      return parseBytes(bytes);
    } finally {
      await raf.close();
    }
  }

  static ZimHeaderInfo? parseBytes(Uint8List bytes) {
    if (bytes.length < minHeaderBytes) return null;
    final data = ByteData.sublistView(bytes);
    final magic = data.getUint32(0, Endian.little);
    if (magic != zimMagicNumber) return null;

    final majorVersion = data.getUint16(4, Endian.little);
    final minorVersion = data.getUint16(6, Endian.little);
    // Offset 24: articleCount (uint32), Offset 28: clusterCount (uint32)
    final articleCount = data.getUint32(24, Endian.little);
    final clusterCount = data.getUint32(28, Endian.little);

    return ZimHeaderInfo(
      majorVersion: majorVersion,
      minorVersion: minorVersion,
      articleCount: articleCount,
      clusterCount: clusterCount,
    );
  }
}
