import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Yüksek hızlı, kesintiye dayanıklı (HTTP Range) ve akışlı SHA-256 doğrulamalı indirme servisi.
///
/// Optimizasyonlar:
/// - `HttpClient.autoUncompress = false` (ikili ZIM/GGUF dosyalarında gereksiz gzip yükü yok).
/// - 250 ms progress throttle (UI thread'i ve TCP soketini boğmaz).
/// - Sunucu `Accept-Ranges: bytes` destekliyorsa büyük dosyalarda **4 paralel bağlantı**.
class ResumableDownloadService {
  ResumableDownloadService({
    HttpClient? httpClient,
    this.parallelConnections = 4,
    this.parallelThresholdBytes = 8 * 1024 * 1024,
  }) : _externalClient = httpClient;

  final HttpClient? _externalClient;
  final int parallelConnections;
  final int parallelThresholdBytes;

  HttpClient? _ownedClient;
  final Map<String, _ActiveDownloadControl> _activeControls = {};

  HttpClient get _client {
    if (_externalClient != null) return _externalClient;
    return _ownedClient ??= (HttpClient()
      ..autoUncompress = false
      ..maxConnectionsPerHost = 8
      ..connectionTimeout = const Duration(seconds: 20));
  }

  /// Dosyayı indirir; varsa yarım kalmış `.part` (veya paralel `.part.N`) üzerinden devam eder.
  /// [mirrorUrls] verilirse 4 paralel parça tüm aynalara dağıtılarak hız artırılır.
  Future<File> downloadWithResume({
    required String id,
    required Uri url,
    required File destinationFile,
    List<Uri> mirrorUrls = const [],
    String expectedSha256 = '',
    void Function(int downloadedBytes, int totalBytes, double bytesPerSecond)?
        onProgress,
    void Function()? onVerifying,
  }) async {
    final control = _ActiveDownloadControl();
    _activeControls[id] = control;

    final partFile = File('${destinationFile.path}.part');
    await destinationFile.parent.create(recursive: true);

    final mirrors = mirrorUrls.isNotEmpty ? mirrorUrls : <Uri>[url];

    try {
      // Tekil .part dosyası zaten varsa tek akışlı devam et.
      final hasSinglePart =
          await partFile.exists() && await partFile.length() > 0;

      if (!hasSinglePart && parallelConnections > 1) {
        final probe = await _probeRangeSupport(mirrors.first);
        if (probe != null &&
            probe.supportsRange &&
            probe.contentLength >= parallelThresholdBytes) {
          await _downloadParallel(
            mirrors: mirrors,
            partFile: partFile,
            totalBytes: probe.contentLength,
            control: control,
            onProgress: onProgress,
          );
        } else {
          await _downloadSingleStream(
            url: mirrors.first,
            partFile: partFile,
            control: control,
            onProgress: onProgress,
          );
        }
      } else {
        await _downloadSingleStream(
          url: mirrors.first,
          partFile: partFile,
          control: control,
          onProgress: onProgress,
        );
      }

      if (control.isPaused) {
        throw const DownloadPausedException();
      }
      if (control.isCancelled) {
        await _cleanupPartFiles(destinationFile);
        throw const DownloadCancelledException();
      }

      if (expectedSha256.trim().isNotEmpty) {
        onVerifying?.call();
        final actualHash = await computeSha256(partFile);
        if (actualHash.toLowerCase() != expectedSha256.trim().toLowerCase()) {
          await _cleanupPartFiles(destinationFile);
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

  /// Aktif indirmeyi duraklatır; `.part` dosyaları korunur.
  void pause(String id) {
    _activeControls[id]?.pause();
  }

  /// Aktif indirmeyi iptal eder ve tüm `.part` dosyalarını siler.
  Future<void> cancel(String id, File destinationFile) async {
    _activeControls[id]?.cancel();
    await _cleanupPartFiles(destinationFile);
  }

  /// Dosyanın akışlı (düşük RAM kullanımlı) SHA-256 özetini hesaplar.
  Future<String> computeSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  Future<_ProbeResult?> _probeRangeSupport(Uri url) async {
    try {
      final req = await _client.headUrl(url);
      req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      final res = await req.close();
      await res.drain<void>();

      final length = res.contentLength;
      final acceptRanges =
          (res.headers.value(HttpHeaders.acceptRangesHeader) ?? '')
              .toLowerCase();
      if (length > 0 && acceptRanges.contains('bytes')) {
        return _ProbeResult(contentLength: length, supportsRange: true);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _downloadParallel({
    required List<Uri> mirrors,
    required File partFile,
    required int totalBytes,
    required _ActiveDownloadControl control,
    void Function(int downloadedBytes, int totalBytes, double bytesPerSecond)?
        onProgress,
  }) async {
    final segments = parallelConnections;
    final segmentSize = (totalBytes / segments).ceil();
    final segmentFiles = List<File>.generate(
      segments,
      (i) => File('${partFile.path}.seg$i'),
    );
    final segmentProgress = List<int>.filled(segments, 0);

    // Önceki duraklatmadan kalan segment boyutlarını oku.
    for (var i = 0; i < segments; i++) {
      if (await segmentFiles[i].exists()) {
        segmentProgress[i] = await segmentFiles[i].length();
      }
    }

    final reporter = _ThrottledProgressReporter(
      totalBytes: totalBytes,
      initialBytes: segmentProgress.fold(0, (a, b) => a + b),
      onProgress: onProgress,
    );

    final futures = <Future<void>>[];
    for (var i = 0; i < segments; i++) {
      final start = i * segmentSize;
      if (start >= totalBytes) break;
      final end = ((i + 1) * segmentSize - 1).clamp(start, totalBytes - 1);
      final expectedLen = end - start + 1;
      final segFile = segmentFiles[i];

      if (segmentProgress[i] >= expectedLen) continue;

      // Her segmenti farklı bir aynaya dağıt; hata olursa diğer aynalara geç (failover).
      final orderedMirrors = <Uri>[
        for (var m = 0; m < mirrors.length; m++)
          mirrors[(i + m) % mirrors.length],
      ];

      futures.add(
        _downloadSegmentWithFailover(
          mirrors: orderedMirrors,
          segmentFile: segFile,
          segmentStart: start,
          rangeEnd: end,
          initialSegmentBytes: segmentProgress[i],
          control: control,
          onBytes: (delta) {
            segmentProgress[i] += delta;
            final sum = segmentProgress.fold(0, (a, b) => a + b);
            reporter.report(sum);
          },
        ),
      );
    }

    await Future.wait(futures);
    reporter.flush(segmentProgress.fold(0, (a, b) => a + b));

    if (control.isPaused || control.isCancelled) return;

    // Tüm segmentleri sırayla `.part` dosyasına birleştir ve segmentleri temizle.
    final outSink = partFile.openWrite(mode: FileMode.write);
    try {
      for (final seg in segmentFiles) {
        if (await seg.exists()) {
          await outSink.addStream(seg.openRead());
        }
      }
      await outSink.flush();
    } finally {
      await outSink.close();
    }

    for (final seg in segmentFiles) {
      if (await seg.exists()) {
        await seg.delete();
      }
    }
  }

  Future<void> _downloadSegmentWithFailover({
    required List<Uri> mirrors,
    required File segmentFile,
    required int segmentStart,
    required int rangeEnd,
    required int initialSegmentBytes,
    required _ActiveDownloadControl control,
    required void Function(int deltaBytes) onBytes,
  }) async {
    Object? lastError;
    var currentOffset = initialSegmentBytes;

    for (final mirror in mirrors) {
      if (control.isPaused || control.isCancelled) return;
      try {
        await _downloadSegment(
          url: mirror,
          segmentFile: segmentFile,
          rangeStart: segmentStart + currentOffset,
          rangeEnd: rangeEnd,
          control: control,
          onBytes: (delta) {
            currentOffset += delta;
            onBytes(delta);
          },
        );
        return;
      } catch (e) {
        lastError = e;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
  }

  Future<void> _downloadSegment({
    required Uri url,
    required File segmentFile,
    required int rangeStart,
    required int rangeEnd,
    required _ActiveDownloadControl control,
    required void Function(int deltaBytes) onBytes,
  }) async {
    final req = await _client.getUrl(url);
    req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    req.headers.set(HttpHeaders.rangeHeader, 'bytes=$rangeStart-$rangeEnd');
    final res = await req.close();

    if (res.statusCode != HttpStatus.partialContent &&
        res.statusCode != HttpStatus.ok) {
      await res.drain<void>();
      throw HttpException(
        'Parça indirme başarısız (HTTP ${res.statusCode})',
        uri: url,
      );
    }

    final sink = segmentFile.openWrite(mode: FileMode.append);
    try {
      await for (final chunk in res) {
        if (control.isPaused || control.isCancelled) {
          break;
        }
        sink.add(chunk);
        onBytes(chunk.length);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
  }

  Future<void> _downloadSingleStream({
    required Uri url,
    required File partFile,
    required _ActiveDownloadControl control,
    void Function(int downloadedBytes, int totalBytes, double bytesPerSecond)?
        onProgress,
  }) async {
    var existingBytes = await partFile.exists() ? await partFile.length() : 0;

    final req = await _client.getUrl(url);
    req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    if (existingBytes > 0) {
      req.headers.set(HttpHeaders.rangeHeader, 'bytes=$existingBytes-');
    }

    final res = await req.close();

    if (res.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
      await res.drain<void>();
      return;
    }

    final FileMode mode;
    final int totalBytes;
    if (res.statusCode == HttpStatus.partialContent) {
      mode = FileMode.append;
      final contentLength = res.contentLength;
      totalBytes = contentLength > 0 ? existingBytes + contentLength : 0;
    } else if (res.statusCode == HttpStatus.ok) {
      existingBytes = 0;
      mode = FileMode.write;
      totalBytes = res.contentLength > 0 ? res.contentLength : 0;
    } else {
      await res.drain<void>();
      throw HttpException(
        'İndirme başarısız oldu (HTTP ${res.statusCode})',
        uri: url,
      );
    }

    final reporter = _ThrottledProgressReporter(
      totalBytes: totalBytes,
      initialBytes: existingBytes,
      onProgress: onProgress,
    );

    final sink = partFile.openWrite(mode: mode);
    var downloaded = existingBytes;
    try {
      await for (final chunk in res) {
        if (control.isPaused || control.isCancelled) {
          break;
        }
        sink.add(chunk);
        downloaded += chunk.length;
        reporter.report(downloaded);
      }
      await sink.flush();
      reporter.flush(downloaded);
    } finally {
      await sink.close();
    }
  }

  Future<void> _cleanupPartFiles(File destinationFile) async {
    final partFile = File('${destinationFile.path}.part');
    if (await partFile.exists()) {
      await partFile.delete();
    }
    for (var i = 0; i < parallelConnections; i++) {
      final seg = File('${partFile.path}.seg$i');
      if (await seg.exists()) {
        await seg.delete();
      }
    }
  }

  void dispose() {
    _ownedClient?.close(force: true);
  }
}

class _ProbeResult {
  const _ProbeResult({
    required this.contentLength,
    required this.supportsRange,
  });

  final int contentLength;
  final bool supportsRange;
}

class _ThrottledProgressReporter {
  _ThrottledProgressReporter({
    required this.totalBytes,
    required int initialBytes,
    required this.onProgress,
  })  : _lastReportedBytes = initialBytes,
        _stopwatch = Stopwatch()..start();

  static const _intervalMs = 250;

  final int totalBytes;
  final void Function(int downloaded, int total, double bytesPerSecond)?
      onProgress;
  final Stopwatch _stopwatch;
  int _lastEmitMs = 0;
  int _lastReportedBytes;

  void report(int currentBytes) {
    if (onProgress == null) return;
    final nowMs = _stopwatch.elapsedMilliseconds;
    final elapsedMs = nowMs - _lastEmitMs;
    if (elapsedMs < _intervalMs) return;

    final deltaBytes = currentBytes - _lastReportedBytes;
    final speed = elapsedMs > 0 ? (deltaBytes * 1000.0) / elapsedMs : 0.0;
    _lastEmitMs = nowMs;
    _lastReportedBytes = currentBytes;
    onProgress!(currentBytes, totalBytes, speed);
  }

  void flush(int currentBytes) {
    if (onProgress == null) return;
    final nowMs = _stopwatch.elapsedMilliseconds;
    final elapsedMs = (nowMs - _lastEmitMs).clamp(1, 60000);
    final deltaBytes = (currentBytes - _lastReportedBytes).clamp(0, currentBytes);
    final speed = (deltaBytes * 1000.0) / elapsedMs;
    onProgress!(currentBytes, totalBytes, speed);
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
