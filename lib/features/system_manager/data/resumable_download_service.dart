import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

/// Kesintiye dayanıklı (HTTP Range) dosya indirme ve akışlı SHA-256 doğrulama servisi.
class ResumableDownloadService {
  ResumableDownloadService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, _ActiveDownloadControl> _activeControls = {};

  /// Dosyayı `.part` geçici dosyasına indirir; varsa mevcut `.part` üzerinden devam eder.
  /// İndirme bitince [expectedSha256] boş değilse bütünlük doğrulaması yapar.
  Future<File> downloadWithResume({
    required String id,
    required Uri url,
    required File destinationFile,
    String expectedSha256 = '',
    void Function(int downloadedBytes, int totalBytes)? onProgress,
    void Function()? onVerifying,
  }) async {
    final control = _ActiveDownloadControl();
    _activeControls[id] = control;

    final partFile = File('${destinationFile.path}.part');
    await destinationFile.parent.create(recursive: true);

    var existingBytes = await partFile.exists() ? await partFile.length() : 0;

    try {
      final request = http.Request('GET', url);
      if (existingBytes > 0) {
        request.headers[HttpHeaders.rangeHeader] = 'bytes=$existingBytes-';
      }

      final response = await _client.send(request);

      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
        // Dosya zaten tam indirilmiş olabilir; doğrudan doğrulamaya geç.
      } else if (response.statusCode == HttpStatus.partialContent) {
        final contentLength = response.contentLength ?? 0;
        final totalBytes =
            contentLength > 0 ? existingBytes + contentLength : 0;
        await _writeStreamToFile(
          stream: response.stream,
          target: partFile,
          mode: FileMode.append,
          initialBytes: existingBytes,
          totalBytes: totalBytes,
          control: control,
          onProgress: onProgress,
        );
      } else if (response.statusCode == HttpStatus.ok) {
        // Sunucu Range desteklemiyorsa baştan yaz.
        existingBytes = 0;
        final totalBytes = response.contentLength ?? 0;
        await _writeStreamToFile(
          stream: response.stream,
          target: partFile,
          mode: FileMode.write,
          initialBytes: 0,
          totalBytes: totalBytes,
          control: control,
          onProgress: onProgress,
        );
      } else {
        throw HttpException(
          'İndirme başarısız oldu (HTTP ${response.statusCode})',
          uri: url,
        );
      }

      if (control.isPaused) {
        throw const DownloadPausedException();
      }
      if (control.isCancelled) {
        if (await partFile.exists()) {
          await partFile.delete();
        }
        throw const DownloadCancelledException();
      }

      if (expectedSha256.trim().isNotEmpty) {
        onVerifying?.call();
        final actualHash = await computeSha256(partFile);
        if (actualHash.toLowerCase() != expectedSha256.trim().toLowerCase()) {
          if (await partFile.exists()) {
            await partFile.delete();
          }
          throw Sha256MismatchException(
            expected: expectedSha256,
            actual: actualHash,
          );
        }
      }

      if (await destinationFile.exists()) {
        await destinationFile.delete();
      }
      return await partFile.rename(destinationFile.path);
    } finally {
      _activeControls.remove(id);
    }
  }

  /// Aktif indirmeyi duraklatır; `.part` dosyası korunur.
  void pause(String id) {
    _activeControls[id]?.pause();
  }

  /// Aktif indirmeyi iptal eder ve `.part` dosyasını siler.
  Future<void> cancel(String id, File destinationFile) async {
    _activeControls[id]?.cancel();
    final partFile = File('${destinationFile.path}.part');
    if (await partFile.exists()) {
      await partFile.delete();
    }
  }

  /// Dosyanın akışlı (düşük RAM kullanımlı) SHA-256 özetini hesaplar.
  Future<String> computeSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  Future<void> _writeStreamToFile({
    required http.ByteStream stream,
    required File target,
    required FileMode mode,
    required int initialBytes,
    required int totalBytes,
    required _ActiveDownloadControl control,
    void Function(int downloadedBytes, int totalBytes)? onProgress,
  }) async {
    final sink = target.openWrite(mode: mode);
    var downloaded = initialBytes;

    try {
      await for (final chunk in stream) {
        if (control.isPaused || control.isCancelled) {
          break;
        }
        sink.add(chunk);
        downloaded += chunk.length;
        onProgress?.call(downloaded, totalBytes);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
  }

  void dispose() {
    _client.close();
  }
}

class _ActiveDownloadControl {
  bool isPaused = false;
  bool isCancelled = false;

  void pause() => isPaused = true;
  void cancel() => isCancelled = true;
}

class DownloadPausedException implements Exception {
  const DownloadPausedException();
}

class DownloadCancelledException implements Exception {
  const DownloadCancelledException();
}

class Sha256MismatchException implements Exception {
  const Sha256MismatchException({
    required this.expected,
    required this.actual,
  });

  final String expected;
  final String actual;

  @override
  String toString() =>
      'SHA-256 doğrulama hatası (beklenen: $expected, hesaplanan: $actual)';
}
