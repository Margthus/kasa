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
      final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
      if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
        final start =
            int.parse(rangeHeader.substring('bytes='.length).split('-').first);
        final slice = payloadBytes.sublist(start);
        request.response.statusCode = HttpStatus.partialContent;
        request.response.headers.contentLength = slice.length;
        request.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-${payloadBytes.length - 1}/${payloadBytes.length}',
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
        expectedSha256: '0000000000000000000000000000000000000000000000000000000000000000',
      ),
      throwsA(isA<Sha256MismatchException>()),
    );

    expect(await dest.exists(), isFalse);
    expect(await partFile.exists(), isFalse);
  });
}
