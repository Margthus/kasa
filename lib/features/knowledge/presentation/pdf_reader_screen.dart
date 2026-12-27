import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/knowledge_item.dart';

/// PDFium (`pdfrx`) tabanlı hızlı çevrimdışı PDF okuyucu.
class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({super.key, required this.item});

  final KnowledgeItem item;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  final _controller = PdfViewerController();
  int _currentPage = 1;
  int _totalPages = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item.title),
        actions: [
          if (_totalPages > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '$_currentPage / $_totalPages',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
        ],
      ),
      body: PdfViewer.file(
        widget.item.filePath,
        controller: _controller,
        params: PdfViewerParams(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          onViewerReady: (document, controller) {
            if (mounted) {
              setState(() => _totalPages = document.pages.length);
            }
          },
          onPageChanged: (pageNumber) {
            if (mounted && pageNumber != null) {
              setState(() => _currentPage = pageNumber);
            }
          },
        ),
      ),
    );
  }
}
