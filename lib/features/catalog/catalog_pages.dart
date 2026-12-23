import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/constants/app_theme.dart';

/// How many pages [pdf], made by this app, has.
int countPages(Uint8List pdf) {
  const mark = [0x2F, 0x50, 0x61, 0x67, 0x65, 0x2F]; // "/Page/", which starts each page's entry
  var count = 0;
  for (var i = 0; i <= pdf.length - mark.length; i++) {
    var j = 0;
    while (j < mark.length && pdf[i + j] == mark[j]) {
      j++;
    }
    if (j == mark.length) count++;
  }
  return count;
}

/// The last few pages drawn of one PDF. All pages of a long catalog would not
/// fit in a cheap phone's memory.
class _Drawn {
  _Drawn(Uint8List pdf) : count = countPages(pdf);

  static const _keep = 10;
  final int count;
  final _pages = <int, MemoryImage>{}; // oldest use first
  Future<void> _queue = Future.value();

  MemoryImage? operator [](int page) {
    final image = _pages.remove(page);
    if (image != null) _pages[page] = image;
    return image;
  }

  /// Draws one page at a time, skipping those scrolled past meanwhile.
  Future<void> draw(int page, Future<Uint8List> Function() draw, {required bool Function() wanted}) {
    final drawing = _queue.then((_) async {
      if (!wanted() || _pages.containsKey(page)) return;
      _pages[page] = MemoryImage(await draw());
      if (_pages.length > _keep) _pages.remove(_pages.keys.first);
    });
    _queue = drawing.catchError((_) {});
    return drawing;
  }
}

/// The catalog's pages in a scrolling list; tap one to zoom.
class CatalogPages extends StatelessWidget {
  const CatalogPages({
    super.key,
    required this.pdf,
    required this.loading,
    required this.failed,
    this.draw = _draw,
  });

  final Uint8List pdf;

  /// Shown until the first page is there.
  final Widget loading;
  final Widget Function(VoidCallback retry) failed;
  final Future<Uint8List> Function(Uint8List pdf, int page, double dpi) draw;

  static Future<Uint8List> _draw(Uint8List pdf, int page, double dpi) async =>
      (await Printing.raster(pdf, pages: [page], dpi: dpi).first).toPng();

  // Kept exactly as long as the PDF itself, so going back to a design is instant.
  static final _all = Expando<_Drawn>();

  @override
  Widget build(BuildContext context) {
    final drawn = _all[pdf] ??= _Drawn(pdf);
    final screen = MediaQuery.of(context);
    final dpi = screen.size.shortestSide * screen.devicePixelRatio / 595 * 72; // A4 is 595 points wide
    Widget page(int i, {required Widget waiting, required Widget Function(ImageProvider) ready}) => _Page(
          key: ValueKey(i),
          drawn: drawn,
          page: i,
          draw: () => draw(pdf, i, dpi),
          waiting: waiting,
          failed: failed,
          ready: ready,
        );

    return page(
      0,
      waiting: loading,
      ready: (_) => ColoredBox(
        color: AppTheme.blank,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: drawn.count,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, i) => AspectRatio(
            aspectRatio: 210 / 297,
            child: ColoredBox(
              color: Colors.white,
              child: page(
                i,
                waiting: const SizedBox(),
                ready: (image) => GestureDetector(
                  onTap: () => _zoom(context, image),
                  child: Image(image: image, gaplessPlayback: true),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _zoom(BuildContext context, ImageProvider page) => showDialog<void>(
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
}

class _Page extends StatefulWidget {
  const _Page({
    super.key,
    required this.drawn,
    required this.page,
    required this.draw,
    required this.waiting,
    required this.failed,
    required this.ready,
  });

  final _Drawn drawn;
  final int page;
  final Future<Uint8List> Function() draw;
  final Widget waiting;
  final Widget Function(VoidCallback retry) failed;
  final Widget Function(ImageProvider) ready;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  late ImageProvider? image = widget.drawn[widget.page];
  bool failed = false;

  @override
  void initState() {
    super.initState();
    if (image == null) _draw();
  }

  Future<void> _draw() async {
    try {
      await widget.drawn.draw(widget.page, widget.draw, wanted: () => mounted);
      if (mounted) setState(() => image = widget.drawn[widget.page]);
    } catch (e) {
      debugPrint('Drawing page ${widget.page} failed: $e');
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return widget.failed(() {
        setState(() => failed = false);
        _draw();
      });
    }
    return image == null ? widget.waiting : widget.ready(image!);
  }
}
