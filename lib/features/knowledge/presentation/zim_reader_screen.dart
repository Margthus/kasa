import 'dart:convert';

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
  bool _canGoBack = false;
  bool _canGoForward = false;
  bool _isLoadingPage = true;
  String? _error;

  static const _imageTapInjectionJs = '''
(function() {
  // Kiwix Wikipedia ana sayfasındaki "Kullanıcı:The other Kiwix guy/Landing" başlığını ve alt-sayfa bağlantısını gizle
  try {
    var kiwixMarker = /the other kiwix guy/i;
    var candidates = document.querySelectorAll('h1, #firstHeading, #contentSub, .subpages, .mw-subpages, .pcs-edit-section-title, header');
    for (var i = 0; i < candidates.length; i++) {
      var node = candidates[i];
      var txt = (node.innerText || node.textContent || '').trim();
      if (kiwixMarker.test(txt) && txt.length < 180) {
        node.style.display = 'none';
      }
    }
    var links = document.querySelectorAll('a');
    for (var j = 0; j < links.length; j++) {
      var a = links[j];
      if (kiwixMarker.test(a.textContent || '')) {
        var parent = a.parentElement;
        if (parent && (parent.innerText || '').trim().length < 120) {
          parent.style.display = 'none';
        } else {
          a.style.display = 'none';
        }
      }
    }
  } catch (_) {}

  if (window.__kasaImgHooked) return;
  window.__kasaImgHooked = true;
  document.addEventListener('click', function(e) {
    var el = e.target;
    while (el && el.tagName !== 'IMG' && el !== document.body) {
      el = el.parentElement;
    }
    if (!el || el.tagName !== 'IMG') return;
    var w = el.naturalWidth || el.width || 0;
    var h = el.naturalHeight || el.height || 0;
    if (w < 32 && h < 32) return;
    var src = el.currentSrc || el.src || '';
    if (!src) return;
    e.preventDefault();
    e.stopPropagation();
    var caption = el.alt || el.title || '';
    if (!caption) {
      var fig = el.closest('figure');
      if (fig) {
        var fc = fig.querySelector('figcaption');
        if (fc) caption = (fc.innerText || '').trim();
      }
    }
    if (window.KasaImageViewer) {
      window.KasaImageViewer.postMessage(JSON.stringify({ src: src, caption: caption }));
    }
  }, true);
})();
''';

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

      late final WebViewController controller;
      controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF0B0C0E))
        ..addJavaScriptChannel(
          'KasaImageViewer',
          onMessageReceived: (message) {
            _handleImageTap(message.message);
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              if (mounted) {
                setState(() => _isLoadingPage = true);
              }
            },
            onPageFinished: (_) async {
              await controller
                  .runJavaScript(_imageTapInjectionJs)
                  .catchError((_) {});
              await _syncNavState(controller);
              if (mounted) {
                setState(() => _isLoadingPage = false);
              }
            },
            onUrlChange: (_) async {
              await _syncNavState(controller);
            },
          ),
        )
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

  Future<void> _syncNavState(WebViewController controller) async {
    try {
      final back = await controller.canGoBack();
      final forward = await controller.canGoForward();
      if (mounted && (back != _canGoBack || forward != _canGoForward)) {
        setState(() {
          _canGoBack = back;
          _canGoForward = forward;
        });
      }
    } catch (_) {}
  }

  void _handleImageTap(String payload) {
    if (!mounted) return;
    try {
      final decoded = jsonDecode(payload) as Map<String, dynamic>;
      final src = (decoded['src'] as String? ?? '').trim();
      final caption = (decoded['caption'] as String? ?? '').trim();
      if (src.isEmpty) return;

      showDialog<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.92),
        builder: (ctx) => _ZimImageLightbox(
          imageUrl: src,
          caption: caption,
        ),
      );
    } catch (_) {}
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item.title),
        actions: [
          if (_port != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  _isNativeKiwix ? 'libkiwix :$_port' : '127.0.0.1:$_port',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                      ),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          else if (_webViewController == null)
            const Center(child: CircularProgressIndicator())
          else
            WebViewWidget(controller: _webViewController!),
          if (_isLoadingPage && _webViewController != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                minHeight: 2,
                color: colorScheme.primary,
                backgroundColor: Colors.transparent,
              ),
            ),
        ],
      ),
      bottomNavigationBar: _webViewController == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: colorScheme.outline.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: 'Geri',
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 20),
                      color: _canGoBack
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
                      onPressed: _canGoBack
                          ? () async {
                              await _webViewController!.goBack();
                              await _syncNavState(_webViewController!);
                            }
                          : null,
                    ),
                    IconButton(
                      tooltip: 'İleri',
                      icon: const Icon(Icons.arrow_forward_ios_rounded,
                          size: 20),
                      color: _canGoForward
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
                      onPressed: _canGoForward
                          ? () async {
                              await _webViewController!.goForward();
                              await _syncNavState(_webViewController!);
                            }
                          : null,
                    ),
                    IconButton(
                      tooltip: 'Ana Sayfa',
                      icon: const Icon(Icons.home_rounded, size: 22),
                      color: colorScheme.primary,
                      onPressed: () async {
                        if (_homeUri != null) {
                          await _webViewController!.loadRequest(_homeUri!);
                          await _syncNavState(_webViewController!);
                        }
                      },
                    ),
                    IconButton(
                      tooltip: 'Yenile',
                      icon: const Icon(Icons.refresh_rounded, size: 21),
                      color: colorScheme.onSurface,
                      onPressed: () => _webViewController!.reload(),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ZimImageLightbox extends StatelessWidget {
  const _ZimImageLightbox({
    required this.imageUrl,
    required this.caption,
  });

  final String imageUrl;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black.withValues(alpha: 0.94),
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 5.0,
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    );
                  },
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: Colors.white54,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: SafeArea(
              child: Material(
                color: Colors.black.withValues(alpha: 0.65),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Kapat',
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
          if (caption.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
