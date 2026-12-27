import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

class TorrentProgressEvent {
  const TorrentProgressEvent({
    required this.id,
    required this.status,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.bytesPerSecond = 0,
    this.peers = 0,
    this.localPath,
  });

  final String id;
  final String status; // downloading | paused | completed | cancelled
  final int downloadedBytes;
  final int totalBytes;
  final double bytesPerSecond;
  final int peers;
  final String? localPath;

  factory TorrentProgressEvent.fromMap(Map<Object?, Object?> raw) {
    return TorrentProgressEvent(
      id: raw['id'] as String? ?? '',
      status: raw['status'] as String? ?? '',
      downloadedBytes: (raw['downloadedBytes'] as num?)?.toInt() ?? 0,
      totalBytes: (raw['totalBytes'] as num?)?.toInt() ?? 0,
      bytesPerSecond: (raw['bytesPerSecond'] as num?)?.toDouble() ?? 0,
      peers: (raw['peers'] as num?)?.toInt() ?? 0,
      localPath: raw['localPath'] as String?,
    );
  }
}

/// Android native `libtorrent4j` motoruna MethodChannel + EventChannel köprüsü.
class TorrentDownloadService {
  TorrentDownloadService({http.Client? client}) : _externalClient = client;

  static const _methodChannel = MethodChannel('com.example.kasa/torrent');
  static const _eventChannel = EventChannel('com.example.kasa/torrent_events');

  final http.Client? _externalClient;
  Stream<TorrentProgressEvent>? _eventStream;

  bool get isSupported => Platform.isAndroid;

  Stream<TorrentProgressEvent> get events {
    if (!isSupported) return const Stream.empty();
    return _eventStream ??= _eventChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return TorrentProgressEvent.fromMap(event);
      }
      return const TorrentProgressEvent(id: '', status: '');
    });
  }

  /// Verilen Kiwix `.zim` veya `.zim.meta4` URL'si için resmi `.zim.torrent` dosyasını indirir.
  /// Geçerli bencode (`.torrent`) dosyası değilse `null` döner ve HTTP fallback devreye girer.
  Future<File?> fetchKiwixTorrentFile({
    required String packageId,
    required Uri packageUri,
    required Directory saveDir,
  }) async {
    final torrentUri = buildTorrentUri(packageUri);
    if (torrentUri == null) return null;

    final client = _externalClient ?? http.Client();
    try {
      final response = await client.get(torrentUri);
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        return null;
      }
      // Geçerli bir .torrent dosyası bencoded dictionary ('d' = 0x64) ile başlar.
      if (response.bodyBytes.first != 0x64) {
        return null;
      }

      await saveDir.create(recursive: true);
      final file = File(p.join(saveDir.path, '.$packageId.torrent'));
      await file.writeAsBytes(response.bodyBytes, flush: true);
      return file;
    } catch (_) {
      return null;
    } finally {
      if (_externalClient == null) {
        client.close();
      }
    }
  }

  /// Kiwix `.zim` veya `.zim.meta4` adresinden `.zim.torrent` adresini üretir.
  Uri? buildTorrentUri(Uri packageUri) {
    final raw = packageUri.toString();
    if (raw.endsWith('.torrent')) return packageUri;
    if (raw.endsWith('.zim.meta4')) {
      return Uri.parse('${raw.substring(0, raw.length - '.meta4'.length)}.torrent');
    }
    if (raw.endsWith('.zim')) {
      return Uri.parse('$raw.torrent');
    }
    return null;
  }

  Future<void> startTorrent({
    required String id,
    required File torrentFile,
    required Directory saveDir,
    List<String> urlSeeds = const [],
  }) async {
    await _methodChannel.invokeMethod<dynamic>('startTorrent', {
      'id': id,
      'torrentPath': torrentFile.path,
      'saveDir': saveDir.path,
      'urlSeeds': urlSeeds,
    });
  }

  Future<void> pauseTorrent(String id) async {
    await _methodChannel.invokeMethod<dynamic>('pauseTorrent', {'id': id});
  }

  Future<void> resumeTorrent(String id) async {
    await _methodChannel.invokeMethod<dynamic>('resumeTorrent', {'id': id});
  }

  Future<void> cancelTorrent(String id) async {
    await _methodChannel.invokeMethod<dynamic>('cancelTorrent', {'id': id});
  }
}
