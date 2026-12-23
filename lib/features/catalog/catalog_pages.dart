import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/constants/app_theme.dart';

/// Pages of one PDF, as pictures, added as they are drawn.
class _Drawn extends ChangeNotifier {
  final pages = <MemoryImage>[];
  bool failed = false;

  Future<void> addAll(Stream<Uint8List> pictures) async {
    try {
      await for (final p in pictures) {
        pages.add(MemoryImage(p));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Drawing the catalog failed: $e');
      failed = true;
      notifyListeners();
    }
  }
}

/// The catalog's pages in a scrolling list; tap one to zoom.
class CatalogPages extends StatefulWidget {
  const CatalogPages({
    super.key,
    required this.pdf,
    required this.loading,
    required this.failed,
    this.draw = _draw,
  });

  final Uint8List pdf;
  final Widget loading, failed;
  final Stream<Uint8List> Function(Uint8List pdf, double dpi) draw;

  static Stream<Uint8List> _draw(Uint8List pdf, double dpi) =>
      Printing.raster(pdf, dpi: dpi).asyncMap((page) => page.toPng());

  @override
  State<CatalogPages> createState() => _CatalogPagesState();
}

class _CatalogPagesState extends State<CatalogPages> {
  // Kept exactly as long as the PDF itself, so going back to a design is instant.
  static final _all = Expando<_Drawn>();
  _Drawn? _drawn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_drawn != null) return;
    var drawn = _all[widget.pdf];
    if (drawn == null || drawn.failed) {
      final screen = MediaQuery.of(context);
      final dpi = screen.size.shortestSide * screen.devicePixelRatio / 595 * 72; // A4 is 595 points wide
      drawn = _all[widget.pdf] = _Drawn()..addAll(widget.draw(widget.pdf, dpi));
    }
    _drawn = drawn;
  }

  void _zoom(ImageProvider page) => showDialog<void>(
        context: context,
        builder: (context) => Dialog.fullscreen(
          child: SafeArea(
            child: Column(children: [
              const Align(alignment: Alignment.centerRight, child: CloseButton()),
              Expanded(
                child: InteractiveViewer(maxScale: 4, child: SizedBox.expand(child: Image(image: page))),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _drawn!,
        builder: (_, __) {
          final pages = _drawn!.pages;
          if (pages.isEmpty) return _drawn!.failed ? widget.failed : widget.loading;
          return ColoredBox(
            color: AppTheme.blank,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: pages.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => _zoom(pages[i]),
                child: AspectRatio(
                  aspectRatio: 210 / 297,
                  child: ColoredBox(color: Colors.white, child: Image(image: pages[i], gaplessPlayback: true)),
                ),
              ),
            ),
          );
        },
      );
}
