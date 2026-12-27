import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/local_zim_server.dart';
import '../domain/knowledge_item.dart';

/// `LocalZimServer` (127.0.0.1) + `WebViewWidget` ile çevrimdışı ZIM okuyucu.
class ZimReaderScreen extends StatefulWidget {
  const ZimReaderScreen({super.key, required this.item});

  final KnowledgeItem item;

  @override
  State<ZimReaderScreen> createState() => _ZimReaderScreenState();
}

class _ZimReaderScreenState extends State<ZimReaderScreen> {
  final _server = LocalZimServer();
  WebViewController? _webViewController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startServerAndLoad();
  }

  Future<void> _startServerAndLoad() async {
    try {
      final uri = await _server.startForArchive(widget.item);
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF0B0C0E))
        ..loadRequest(uri);
      if (mounted) {
        setState(() => _webViewController = controller);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Yerel ZIM sunucusu başlatılamadı: $e');
      }
    }
  }

  @override
  void dispose() {
    _server.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item.title),
        actions: [
          if (_server.port != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Text(
                  '127.0.0.1:${_server.port}',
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
