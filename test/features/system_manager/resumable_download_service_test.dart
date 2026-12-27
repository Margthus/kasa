import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/features/system_manager/data/resumable_download_service.dart';
import 'package:path/path.dart' as p;

void main() {
  late HttpServer server;
  late Directory tempDir;
  late ResumableDownloadService service;
  late List<int> payloadBytes;
  late String payloadSha256;

  setUp(() async {
    payloadBytes = utf8.encode('KASA_OFFLINE_PACKAGE_PAYLOAD_' * 512);
    payloadSha256 = sha256.convert(payloadBytes).toString();

    tempDir = await Directory.systemTemp.createTemp('kasa_dl_test_');
    service = ResumableDownloadService();

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) async {
      request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      if (request.method == 'HEAD') {
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentLength = payloadBytes.length;
        await request.response.close();
        return;
      }

      final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
      if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
        final rangeSpec = rangeHeader.substring('bytes='.length).split('-');
        final start = int.parse(rangeSpec[0]);
        final end = (rangeSpec.length > 1 && rangeSpec[1].isNotEmpty)
            ? int.parse(rangeSpec[1])
            : payloadBytes.length - 1;
        final slice = payloadBytes.sublist(start, end + 1);
        request.response.statusCode = HttpStatus.partialContent;
        request.response.headers.contentLength = slice.length;
        request.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-$end/${payloadBytes.length}',
        );
        request.response.add(slice);
      } else {
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentLength = payloadBytes.length;
        request.response.add(payloadBytes);
      }
      await request.response.close();
    });
  });

  tearDown(() async {
    service.dispose();
    await server.close(force: true);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('downloads full file and verifies valid SHA-256', () async {
    final dest = File(p.join(tempDir.path, 'pack.bin'));
    final url = Uri.parse('http://127.0.0.1:${server.port}/pack.bin');

    var sawVerifying = false;
    final result = await service.downloadWithResume(
      id: 'test-full',
      url: url,
      destinationFile: dest,
      expectedSha256: payloadSha256,
      onVerifying: () => sawVerifying = true,
    );

    expect(sawVerifying, isTrue);
    expect(await result.exists(), isTrue);
    expect(await result.readAsBytes(), equals(payloadBytes));
  });

  test('downloads with 4 parallel Range connections and verifies SHA-256',
      () async {
    final parallelService = ResumableDownloadService(
      parallelConnections: 4,
      parallelThresholdBytes: 1024,
    );
    try {
      final dest = File(p.join(tempDir.path, 'parallel.bin'));
      final url = Uri.parse('http://127.0.0.1:${server.port}/parallel.bin');

      final result = await parallelService.downloadWithResume(
        id: 'test-parallel',
        url: url,
        destinationFile: dest,
        expectedSha256: payloadSha256,
      );

      expect(await result.exists(), isTrue);
      expect(await result.readAsBytes(), equals(payloadBytes));
    } finally {
      parallelService.dispose();
    }
  });

  test('distributes segments across multiple mirrors with failover', () async {
    final secondServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var secondServerHits = 0;
    secondServer.listen((HttpRequest request) async {
      secondServerHits++;
      request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
      if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
        final rangeSpec = rangeHeader.substring('bytes='.length).split('-');
        final start = int.parse(rangeSpec[0]);
        final end = int.parse(rangeSpec[1]);
        final slice = payloadBytes.sublist(start, end + 1);
        request.response.statusCode = HttpStatus.partialContent;
        request.response.headers.contentLength = slice.length;
        request.response.add(slice);
      } else {
        request.response.statusCode = HttpStatus.ok;
        request.response.add(payloadBytes);
      }
      await request.response.close();
    });

    final multiMirrorService = ResumableDownloadService(
      parallelConnections: 4,
      parallelThresholdBytes: 1024,
    );
    try {
      final dest = File(p.join(tempDir.path, 'multi_mirror.bin'));
      final m1 = Uri.parse('http://127.0.0.1:${server.port}/multi.bin');
      final m2 = Uri.parse('http://127.0.0.1:${secondServer.port}/multi.bin');

      final result = await multiMirrorService.downloadWithResume(
        id: 'test-multi-mirror',
        url: m1,
        mirrorUrls: [m1, m2],
        destinationFile: dest,
        expectedSha256: payloadSha256,
      );

      expect(secondServerHits, greaterThan(0));
      expect(await result.readAsBytes(), equals(payloadBytes));
    } finally {
      multiMirrorService.dispose();
      await secondServer.close(force: true);
    }
  });

  test('resumes partial download using HTTP Range header', () async {
    final dest = File(p.join(tempDir.path, 'resumed.bin'));
    final partFile = File('${dest.path}.part');
    final splitPoint = payloadBytes.length ~/ 2;
    await partFile.writeAsBytes(payloadBytes.sublist(0, splitPoint));

    final url = Uri.parse('http://127.0.0.1:${server.port}/resumed.bin');
    final result = await service.downloadWithResume(
      id: 'test-resume',
      url: url,
      destinationFile: dest,
      expectedSha256: payloadSha256,
    );

    expect(await result.exists(), isTrue);
    expect(await partFile.exists(), isFalse);
    expect(await result.readAsBytes(), equals(payloadBytes));
  });

  test('throws Sha256MismatchException and deletes corrupted .part file',
      () async {
    final dest = File(p.join(tempDir.path, 'corrupted.bin'));
    final partFile = File('${dest.path}.part');
    final url = Uri.parse('http://127.0.0.1:${server.port}/corrupted.bin');

    await expectLater(
      service.downloadWithResume(
        id: 'test-bad-hash',
        url: url,
        destinationFile: dest,
        expectedSha256:
            '0000000000000000000000000000000000000000000000000000000000000000',
      ),
      throwsA(isA<Sha256MismatchException>()),
    );

    expect(await dest.exists(), isFalse);
    expect(await partFile.exists(), isFalse);
  });
}
