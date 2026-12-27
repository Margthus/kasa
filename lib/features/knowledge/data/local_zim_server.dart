import 'dart:convert';
import 'dart:io';

import '../../system_manager/domain/market_package.dart';
import '../domain/knowledge_item.dart';

/// Native `libzim` (C++ NDK/JNI) katmanı bağlandığında ham HTML/CSS/JS içeriklerini
/// sunacak arayüz.
abstract class ZimContentProvider {
  Future<ZimContentResponse?> getContent(String path);
}

class ZimContentResponse {
  const ZimContentResponse({
    required this.bytes,
    required this.mimeType,
  });

  final List<int> bytes;
  final String mimeType;
}

/// Kiwix/ZIM arşivlerini WebView içinde göstermek için yalnızca `127.0.0.1`
/// (loopback) üzerinde çalışan çevrimdışı yerel HTTP sunucusu.
class LocalZimServer {
  LocalZimServer({this.nativeProvider});

  final ZimContentProvider? nativeProvider;
  HttpServer? _server;
  KnowledgeItem? _activeArchive;

  bool get isRunning => _server != null;
  int? get port => _server?.port;

  Uri? get baseUri =>
      _server == null ? null : Uri.parse('http://127.0.0.1:${_server!.port}/');

  Future<Uri> startForArchive(KnowledgeItem archive) async {
    _activeArchive = archive;
    if (_server != null) {
      return baseUri!;
    }

    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen(_handleRequest);
    return baseUri!;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final path = request.uri.path;

    // Native libzim sağlayıcısı bağlıysa doğrudan içerik sun.
    if (nativeProvider != null) {
      final nativeResponse = await nativeProvider!.getContent(path);
      if (nativeResponse != null) {
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType =
            ContentType.parse(nativeResponse.mimeType);
        request.response.add(nativeResponse.bytes);
        await request.response.close();
        return;
      }
    }

    // Native libzim ikili paketi henüz bağlanmadıysa arşiv başlık özetini
    // Dark + Rust Turuncusu HTML arayüzünde sun.
    final archive = _activeArchive;
    final html = _buildArchiveLandingHtml(archive);
    request.response.statusCode = HttpStatus.ok;
    request.response.headers.contentType = ContentType.html;
    request.response.add(utf8.encode(html));
    await request.response.close();
  }

  String _buildArchiveLandingHtml(KnowledgeItem? archive) {
    final title = _escapeHtml(archive?.title ?? 'ZIM Arşivi');
    final size = formatBytes(archive?.sizeBytes ?? 0);
    final articles = archive?.articleCount != null
        ? '${archive!.articleCount}'
        : 'Doğrulanıyor';
    final version = _escapeHtml(archive?.zimVersion ?? '-');

    return '''
<!DOCTYPE html>
<html lang="tr">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>$title</title>
  <style>
    body {
      margin: 0;
      padding: 20px;
      background: #0B0C0E;
      color: #ECEEF2;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    }
    .card {
      background: #14161A;
      border: 1px solid #252932;
      border-radius: 16px;
      padding: 20px;
      margin-bottom: 16px;
    }
    .badge {
      display: inline-block;
      background: rgba(217, 78, 40, 0.18);
      color: #EA623C;
      padding: 4px 10px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 700;
      margin-bottom: 10px;
    }
    h1 { margin: 0 0 8px 0; font-size: 20px; }
    p { margin: 6px 0; color: #A0A7B4; line-height: 1.5; }
    .grid {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 10px;
      margin-top: 14px;
    }
    .stat {
      background: #1C1F24;
      padding: 12px;
      border-radius: 12px;
    }
    .stat-label { font-size: 11px; color: #A0A7B4; }
    .stat-val { font-size: 16px; font-weight: 700; color: #ECEEF2; margin-top: 4px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">KASA Yerel ZIM Sunucusu • 127.0.0.1</div>
    <h1>$title</h1>
    <p>OpenZIM dosya başlığı doğrulandı ve yerel çevrimdışı sunucu üzerinden servis ediliyor.</p>
    <div class="grid">
      <div class="stat">
        <div class="stat-label">Dosya Boyutu</div>
        <div class="stat-val">$size</div>
      </div>
      <div class="stat">
        <div class="stat-label">OpenZIM Sürümü</div>
        <div class="stat-val">v$version</div>
      </div>
      <div class="stat">
        <div class="stat-label">Madde Sayısı</div>
        <div class="stat-val">$articles</div>
      </div>
      <div class="stat">
        <div class="stat-label">Sunucu Durumu</div>
        <div class="stat-val">Çevrimdışı Hazır</div>
      </div>
    </div>
  </div>
  <div class="card">
    <p><strong>Not:</strong> Tam madde içeriği ve gömülü görselleri açmak için C++ <code>libzim</code> NDK köprüsü bu yerel sunucuya (<code>ZimContentProvider</code>) bağlanacaktır.</p>
  </div>
</body>
</html>
''';
  }

  String _escapeHtml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    _activeArchive = null;
  }
}
