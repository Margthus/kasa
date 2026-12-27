import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/local_zim_server.dart';
import '../data/native_kiwix_service.dart';
import '../domain/knowledge_item.dart';

/// Android'de resmi C++ `libkiwix` yerel sunucusuyla tam çevrimdışı ZIM okuyucu;
/// diğer platformlarda Dart `LocalZimServer` yedek okuyucusunu kullanır.
class ZimReaderScreen extends StatefulWidget {
  const ZimReaderScreen({super.key, required this.item});

  final KnowledgeItem item;

  @override
  State<ZimReaderScreen> createState() => _ZimReaderScreenState();
}

class _ZimReaderScreenState extends State<ZimReaderScreen> {
  final _nativeKiwix = NativeKiwixService();
  final _fallbackServer = LocalZimServer();

  WebViewController? _webViewController;
  Uri? _homeUri;
  int? _port;
  bool _isNativeKiwix = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startServerAndLoad();
  }

  Future<void> _startServerAndLoad() async {
    try {
      Uri targetUri;
      int? activePort;
      var nativeActive = false;

      if (_nativeKiwix.isSupported) {
        final nativeInfo =
            await _nativeKiwix.startZimServer(widget.item.filePath);
        if (nativeInfo != null) {
          targetUri = nativeInfo.contentUrl;
          activePort = nativeInfo.port;
          nativeActive = true;
        } else {
          targetUri = await _fallbackServer.startForArchive(widget.item);
          activePort = _fallbackServer.port;
        }
      } else {
        targetUri = await _fallbackServer.startForArchive(widget.item);
        activePort = _fallbackServer.port;
      }

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF0B0C0E))
        ..loadRequest(targetUri);

      if (mounted) {
        setState(() {
          _homeUri = targetUri;
          _port = activePort;
          _isNativeKiwix = nativeActive;
          _webViewController = controller;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'ZIM sunucusu başlatılamadı: $e');
      }
    }
  }

  @override
  void dispose() {
    if (_isNativeKiwix) {
      _nativeKiwix.stopZimServer();
    }
    _fallbackServer.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item.title),
        actions: [
          if (_webViewController != null) ...[
            IconButton(
              tooltip: 'Geri',
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
              onPressed: () async {
                if (await _webViewController!.canGoBack()) {
                  await _webViewController!.goBack();
                }
              },
            ),
            IconButton(
              tooltip: 'Ana Sayfa',
              icon: const Icon(Icons.home_outlined, size: 20),
              onPressed: () {
                if (_homeUri != null) {
                  _webViewController!.loadRequest(_homeUri!);
                }
              },
            ),
          ],
          if (_port != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  _isNativeKiwix ? 'libkiwix :$_port' : '127.0.0.1:$_port',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
              ),
            ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : _webViewController == null
              ? const Center(child: CircularProgressIndicator())
              : WebViewWidget(controller: _webViewController!),
    );
  }
}
