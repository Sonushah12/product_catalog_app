import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models.dart';
import 'catalog_pdf.dart' show pieces;
import 'hindi_text.dart';

const _w = 595.0, _h = 842.0; // A4 in points
const _ink = PdfColor.fromInt(0xFF1D1D1F);
const _grey = PdfColor.fromInt(0xFF66666B);
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December', //
];

/// Draws the full-page designs. Every page is a free-form A4 canvas ([_page])
/// with items placed by [_at], and all colours come from the brand colour.
class CatalogDesigner {
  CatalogDesigner({
    required this.doc,
    required this.brand,
    required this.shop,
    required this.products,
    required this.display,
    required this.price,
    required this.image,
    required this.text,
    DateTime? now,
  }) : now = now ?? DateTime.now();

  final pw.Document doc;
  final Brand brand;
  final String shop;
  final List<Product> products;
  final pw.Font? display;
  final String Function(double) price;
  final pw.ImageProvider? Function(String?) image;
  final CatalogText text;
  final DateTime now;

  late final PdfColor color = PdfColor.fromInt(brand.colorValue);
  late final _hsl = color.toHsl();
  late final PdfColor dark = PdfColorHsl(_hsl.hue, _hsl.saturation * .8, _hsl.lightness * .55);
  late final PdfColor tint = PdfColorHsl(_hsl.hue, _hsl.saturation * .55, .93);

  /// Neighbouring hue, so gradients look designed whatever the brand colour is.
  late final PdfColor glow =
      PdfColorHsl((_hsl.hue + 38) % 360, _hsl.saturation, (_hsl.lightness + .16).clamp(0, .68).toDouble());

  late final int maxOff = products.fold(0, (m, p) => math.max(m, p.percentOff));

  // ── Building blocks ──────────────────────────────────────────────────────

  void _page(List<pw.Widget> children, {PdfColor background = PdfColors.white}) => doc.addPage(pw.Page(
        pageFormat: const PdfPageFormat(_w, _h),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(children: [
          pw.Container(width: _w, height: _h, color: background),
          ...children,
        ]),
      ));

  pw.Widget _at(double x, double y, double w, pw.Widget child, {double? h}) =>
      pw.Positioned(left: x, top: y, child: pw.SizedBox(width: w, height: h, child: child));

  pw.Widget _svg(String body) => _at(0, 0, _w,
      pw.SvgImage(svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 595 842">$body</svg>', width: _w, height: _h),
      h: _h);

  String _hex(PdfColor c) => c.toHex().substring(0, 7);

  pw.Widget _title(String s, double size,
          {PdfColor color = _ink, int lines = 2, pw.TextAlign align = pw.TextAlign.left}) =>
      text(s, maxLines: _lines(s, lines), align: align,
          style: pw.TextStyle(font: display, fontBold: display, fontSize: _size(s, size, lines), color: color,
              fontWeight: pw.FontWeight.bold, lineSpacing: -size * .12));

  // The PDF library drops words that don't fit, so long names get smaller type and more lines.
  int _lines(String s, int lines) => lines > 1 && s.length > 26 ? lines + (s.length > 50 ? 2 : 1) : lines;
  double _size(String s, double size, int lines) =>
      lines > 1 && s.length > 26 ? size * (s.length > 50 ? .62 : .76) : size;

  /// One line of [_title] that shrinks to fit [height] and the width around it.
  pw.Widget _fit(String s, double height,
          {PdfColor color = _ink, pw.Alignment align = pw.Alignment.centerLeft}) =>
      pw.SizedBox(height: height, child: pw.FittedBox(fit: pw.BoxFit.scaleDown, alignment: align,
          child: _title(s, height * .74, color: color, lines: 1)));

  pw.Widget _bold(String s, double size,
          {PdfColor color = _ink, int lines = 2, pw.TextAlign align = pw.TextAlign.left}) =>
      text(s, maxLines: _lines(s, lines), align: align,
          style: pw.TextStyle(fontSize: _size(s, size, lines), color: color, fontWeight: pw.FontWeight.bold));

  pw.Widget _text(String s, double size,
          {PdfColor color = _grey, int lines = 3, pw.TextAlign align = pw.TextAlign.left}) =>
      s.trim().isEmpty
          ? pw.SizedBox()
          : text(s.trim(), maxLines: lines, align: align,
              style: pw.TextStyle(fontSize: size, color: color, lineSpacing: size * .3));

  pw.Widget _price(Product p, double size,
          {PdfColor color = _ink, PdfColor old = _grey, bool center = false, bool stacked = false}) {
    final now = _bold(price(p.price), size, color: color, lines: 1);
    final was = p.percentOff == 0
        ? null
        : pw.Text(price(p.mrp!), style: pw.TextStyle(
            fontSize: size * .66, color: old, decoration: pw.TextDecoration.lineThrough));
    return pw.FittedBox(
      fit: pw.BoxFit.scaleDown,
      alignment: center ? pw.Alignment.center : pw.Alignment.centerLeft,
      child: stacked
          ? pw.Column(children: [if (was != null) was, now])
          : pw.Row(mainAxisSize: pw.MainAxisSize.min, crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              now,
              if (was != null) ...[pw.SizedBox(width: 5), was],
            ]),
    );
  }

  /// Photos fill the frame; background-cleaned products float whole on [panel].
  pw.Widget _photo(Product? p, {PdfColor? panel, double radius = 0, double pad = .08}) {
    final img = image(p?.imagePath);
    return pw.LayoutBuilder(builder: (_, c) {
      final w = c!.maxWidth, h = c.maxHeight;
      final cut = p?.hasCleanBackground ?? false;
      return pw.ClipRRect(
        horizontalRadius: radius,
        verticalRadius: radius,
        child: pw.Container(
          width: w,
          height: h,
          color: panel ?? tint,
          padding: pw.EdgeInsets.all(cut ? math.min(w, h) * pad : 0),
          child: img == null
              ? pw.Center(child: _title(String.fromCharCode((p == null || p.name.isEmpty ? shop : p.name).runes.first).toUpperCase(),
                  math.min(w, h) * .4, color: color))
              : cut
                  ? pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain))
                  : pw.Image(img, fit: pw.BoxFit.cover),
        ),
      );
    });
  }

  pw.Widget _circlePhoto(Product p, double d, {PdfColor ring = PdfColors.white, double border = 4}) => pw.Container(
        width: d,
        height: d,
        padding: pw.EdgeInsets.all(border),
        decoration: pw.BoxDecoration(color: ring, shape: pw.BoxShape.circle),
        child: pw.ClipOval(child: pw.SizedBox(width: d - 2 * border, height: d - 2 * border,
            child: _photo(p, pad: .17))),
      );

  pw.Widget _disc(double d, PdfColor c, pw.Widget child, {PdfColor? to}) => pw.Container(
        width: d,
        height: d,
        alignment: pw.Alignment.center,
        padding: pw.EdgeInsets.all(d * .12),
        decoration: pw.BoxDecoration(
          shape: pw.BoxShape.circle,
          color: c,
          gradient: to == null ? null : pw.LinearGradient(
              colors: [c, to], begin: pw.Alignment.topCenter, end: pw.Alignment.bottomCenter),
        ),
        child: child,
      );

  pw.Widget _bar(double w, {PdfColor color = _ink, double h = 5}) => pw.Container(width: w, height: h, color: color);

  pw.Widget? _logo(double h) {
    final l = image(brand.logoPath);
    return l == null ? null : pw.SizedBox(height: h, child: pw.Image(l, fit: pw.BoxFit.contain));
  }

  late final String? _waLink = () {
    final number = normalizePhone(brand.phone);
    return number == null ? null : 'https://wa.me/$number';
  }();

  pw.Widget _order(double size, {PdfColor color = _ink}) {
    if (brand.phone.trim().isEmpty) return pw.SizedBox();
    final t = _bold('Order on WhatsApp: ${brand.phone.trim()}', size, color: color, lines: 1);
    return _waLink == null ? t : pw.UrlLink(destination: _waLink!, child: t);
  }

  late final bool _hasContact = brand.email.trim().isNotEmpty || brand.address.trim().isNotEmpty;

  /// Email and address, for the last page.
  pw.Widget _contact(double size, {PdfColor color = _grey, int lines = 2, pw.TextAlign align = pw.TextAlign.left}) {
    final email = brand.email.trim();
    return pw.Column(
      crossAxisAlignment: switch (align) {
        pw.TextAlign.center => pw.CrossAxisAlignment.center,
        pw.TextAlign.right => pw.CrossAxisAlignment.end,
        _ => pw.CrossAxisAlignment.start,
      },
      children: [
        if (email.isNotEmpty)
          pw.UrlLink(destination: 'mailto:$email', child: pw.FittedBox(fit: pw.BoxFit.scaleDown,
              child: _text(email, size, color: color, lines: 1))),
        _text(brand.address.replaceAll(RegExp(r'\s+'), ' '), size, color: color, lines: lines, align: align),
      ],
    );
  }

  pw.Widget _qr(double size) => _waLink == null
      ? pw.SizedBox()
      : pw.UrlLink(
          destination: _waLink!,
          child: pw.Container(
            width: size, height: size, color: PdfColors.white, padding: pw.EdgeInsets.all(size * .08),
            child: pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: _waLink!, drawText: false),
          ),
        );

  /// Products with photos first, so covers never lead with an empty frame.
  late final List<Product> _covers = [
    ...products.where((p) => image(p.imagePath) != null),
    ...products.where((p) => image(p.imagePath) == null),
  ];

  // ── Magazine: calm serif editorial ───────────────────────────────────────

  void magazine() {
    const paper = PdfColor.fromInt(0xFFF1EEE9);
    final logo = _logo(44);
    _page(background: paper, [
      _at(335, 0, 260, _photo(_covers.first, panel: tint, pad: .1), h: 560),
      if (_covers.length > 1)
        _at(215, 500, 190, pw.Container(color: paper, padding: const pw.EdgeInsets.all(8),
            child: _photo(_covers[1], panel: PdfColors.white)), h: 230),
      if (_covers.length > 2) _at(425, 580, 130, pw.Container(color: color), h: 150),
      if (_covers.length > 2) _at(433, 588, 114, _photo(_covers[2], panel: PdfColors.white), h: 134),
      _at(44, 50, 270, pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        if (logo != null) ...[logo, pw.SizedBox(height: 10)],
        _bold(shop, 15, color: color),
      ])),
      _at(44, 200, 280, pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        _fit('Product', 74), _fit('Catalog', 74),
        pw.SizedBox(height: 18), _bar(62),
        pw.SizedBox(height: 22),
        _text(pieces(products.length, shop), 12),
      ])),
      _at(44, 740, 200, _fit('${now.year}', 62)),
      _at(270, 765, 285, pw.Align(alignment: pw.Alignment.centerRight, child: _order(10, color: color))),
    ]);

    pw.Widget copy(Product p, {double name = 15, int lines = 5}) =>
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          _title(p.name, name),
          pw.SizedBox(height: 7),
          _text(p.description, 9.5, lines: lines),
          pw.SizedBox(height: 9),
          _price(p, 12, color: color),
          pw.SizedBox(height: 7),
          _bar(28, color: color, h: 3),
        ]);

    const heads = ['Our\nCollection', 'More\nto Love', 'Take a\nCloser Look', 'Made to\nImpress'];
    var i = 0;
    for (var n = 0; i < products.length; n++) {
      final head = heads[n % heads.length];
      final left = products.length - i;
      final take = left == 4 || (n.isOdd && left > 4) ? 4 : math.min(3, left);
      final g = products.sublist(i, i + take);
      i += take;
      final contact = _hasContact && i == products.length;
      final footY = contact ? 787.0 : 802.0;
      final foot = [
        _at(44, footY, 300, _text(shop, 8.5, lines: 1)),
        _at(351, footY, 200, pw.Align(alignment: pw.Alignment.centerRight, child: _order(8.5, color: color))),
        if (contact) _at(44, footY + 12, 507, _contact(8)),
      ];
      if (take == 4) {
        // Tinted feature column on the left, three stacked stories on the right.
        _page([
          _at(0, 0, 285, pw.Container(color: paper), h: _h),
          _at(44, 60, 225, _title(head, 34)),
          _at(44, 165, 197, _photo(g[0], panel: PdfColors.white), h: 360),
          _at(44, 545, 197, copy(g[0], name: 19)),
          for (var k = 1; k < 4; k++) ...[
            _at(315, 60 + (k - 1) * 245, 118, _photo(g[k]), h: 215),
            _at(447, 60 + (k - 1) * 245, 112, copy(g[k], name: 14)),
          ],
          ...foot,
        ]);
      } else {
        // One wide hero, then up to two smaller stories below.
        final heroH = take == 1 ? 470.0 : 310.0;
        final y = 165 + heroH + 22;
        _page([
          _at(44, 52, 330, _title(head, 36)),
          _at(489, 60, 62, pw.Align(alignment: pw.Alignment.topRight, child: _bar(62, color: color))),
          _at(44, 165, 507, _photo(g[0]), h: heroH),
          _at(44, y, 330, pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            _title(g[0].name, 21), pw.SizedBox(height: 7), _text(g[0].description, 10, lines: 3),
          ])),
          _at(391, y + 4, 160, pw.Align(alignment: pw.Alignment.centerRight, child: _price(g[0], 17, color: color))),
          if (take == 2) ...[
            _at(44, 595, 245, _photo(g[1], panel: paper), h: 185),
            _at(309, 605, 242, copy(g[1], name: 18)),
          ],
          if (take == 3)
            for (var k = 1; k < 3; k++) ...[
              _at(44 + (k - 1) * 261, 595, 122, _photo(g[k], panel: paper), h: 185),
              _at(178 + (k - 1) * 261, 595, 112, copy(g[k], name: 14)),
            ],
          ...foot,
        ]);
      }
    }
  }

  // ── Studio: italic display type, circles, stripes and a black band ───────

  void studio() {
    final t = _hex(tint), c = _hex(color), g = _hex(glow);
    String stripes(double y0, double y1) => [
          '<rect x="0" y="$y0" width="595" height="${y1 - y0}" fill="$t"/>',
          for (double x = -(y1 - y0); x < _w; x += 9) _clippedStripe(x, y0, y1, _hex(PdfColorHsl(_hsl.hue, _hsl.saturation * .5, .87))),
        ].join();
    final dots = [
      for (var a = 0; a < 6; a++)
        for (var b = 0; b < 6; b++) '<circle cx="${520 + a * 7}" cy="${46 + b * 7}" r="1.7" fill="#1D1D1F"/>',
    ].join();
    final logo = _logo(46);

    final hero = _covers.first;
    final trio = _covers.skip(1).take(3).toList();
    final rest = _covers.skip(4).toList();
    final contactHere = _hasContact && rest.isEmpty;
    _page([
      _svg('<defs><linearGradient id="a" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="$g" stop-opacity="0.75"/>'
          '<stop offset="1" stop-color="$t"/></linearGradient></defs>'
          '<path d="M0 0H275L0 275Z" fill="url(#a)"/>$dots${stripes(400, 632)}'
          '<rect x="0" y="632" width="595" height="210" fill="#0E0E10"/>'),
      _at(42, 34, logo == null ? 420 : 350, pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        _title(shop, 42),
        pw.SizedBox(height: 10),
        _text('Product Catalog  |  ${_months[now.month - 1]} ${now.year}', 11, color: _ink),
      ])),
      if (logo != null) _at(405, 40, 100, pw.Align(alignment: pw.Alignment.centerRight, child: logo)),
      _at(66, 180, 463, pw.Container(color: PdfColors.white), h: 345),
      _at(66, 180, 463, _photo(hero), h: 295),
      _at(205, 484, 310, _text(hero.description, 9, lines: 2, align: pw.TextAlign.right, color: _ink)),
      if (maxOff > 0)
        _at(425, 118, 132, _disc(132, color, to: dark, pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
          _bold('UP TO', 9, color: PdfColors.white),
          _fit('$maxOff%', 44, color: PdfColors.white, align: pw.Alignment.center),
          _bold('DISCOUNT', 11, color: PdfColors.white),
        ]))),
      _at(40, 404, 148, _disc(148, color, to: dark, pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
        _bold(hero.name, 13, color: PdfColors.white, align: pw.TextAlign.center),
        pw.SizedBox(height: 6),
        _price(hero, 17, color: PdfColors.white, old: tint, center: true, stacked: true),
      ]))),
      for (var k = 0; k < trio.length; k++) ...[
        _at(_col(k, trio.length) - 62, 572, 124, _circlePhoto(trio[k], 124, border: 0)),
        _at(_col(k, trio.length) - 78, 706, 156, pw.Column(children: [
          _bold(trio[k].name, 12, color: PdfColors.white, align: pw.TextAlign.center),
          pw.SizedBox(height: 4),
          _text(trio[k].description, 8, lines: 2, color: PdfColors.grey400, align: pw.TextAlign.center),
          pw.SizedBox(height: 5),
          _price(trio[k], 15, color: PdfColors.white, old: PdfColors.grey500, center: true),
        ])),
        if (k > 0) _at((_col(k, trio.length) + _col(k - 1, trio.length)) / 2, 690, 1, pw.Container(color: PdfColors.white), h: 100),
      ],
      if (trio.isEmpty)
        _at(42, 720, 511, pw.Center(child: _order(16, color: PdfColors.white)))
      else
        _at(42, contactHere ? 797 : 818, 511, pw.Center(child: _order(9, color: PdfColors.white))),
      if (contactHere)
        _at(42, trio.isEmpty ? 750 : 809, 511,
            pw.Center(child: _contact(trio.isEmpty ? 11 : 7.5, color: PdfColors.grey400, align: pw.TextAlign.center))),
    ]);

    for (var i = 0; i < rest.length; i += 6) {
      final g6 = rest.sublist(i, math.min(i + 6, rest.length));
      final bg = _svg('${stripes(378, 712)}<rect x="0" y="712" width="595" height="130" fill="#0E0E10"/>'
          '<path d="M595 632V842H385Z" fill="$c"/>');
      final contact = _hasContact && i + 6 >= rest.length;
      final footY = contact ? 726.0 : 740.0;
      final footer = [
        _at(42, footY, 340, _fit(shop, 34, color: PdfColors.white)),
        _at(42, footY + 41, 340, _order(10.5, color: PdfColors.white)),
        if (contact) _at(42, 786, 340, _contact(8.5, color: PdfColors.grey400)),
        _at(478, 742, 80, _qr(80)),
      ];
      if (g6.length <= 3) {
        final rowH = 670 / g6.length, d = math.min(rowH - 30, 300.0);
        _page([
          bg,
          for (var k = 0; k < g6.length; k++) ...[
            _at(k.isEven ? 46 : 549 - d, 28 + k * rowH + (rowH - d) / 2, d, _circlePhoto(g6[k], d, border: 6)),
            _at(k.isEven ? 70 + d : 46, 28 + k * rowH, 455 - d, h: rowH,
                pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center,
                    crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              _title(g6[k].name, 25, lines: 4),
              pw.SizedBox(height: 10),
              _text(g6[k].description, 10.5, lines: 5, color: _ink),
              pw.SizedBox(height: 12),
              _price(g6[k], 20, color: color),
            ])),
          ],
          ...footer,
        ]);
      } else {
        _page([
          bg,
          for (var k = 0; k < g6.length; k++) ...[
            _at(_col(k % 3, k < 3 ? 3 : g6.length - 3) - 72, 36 + (k ~/ 3) * 338, 144, _circlePhoto(g6[k], 144, border: 3)),
            _at(_col(k % 3, k < 3 ? 3 : g6.length - 3) - 78, 194 + (k ~/ 3) * 338, 156, pw.Column(children: [
              _bold(g6[k].name, 13.5, align: pw.TextAlign.center),
              pw.SizedBox(height: 6),
              _text(g6[k].description, 8.5, color: _ink, align: pw.TextAlign.center),
              pw.SizedBox(height: 7),
              _price(g6[k], 15, color: color, center: true),
            ])),
          ],
          ...footer,
        ]);
      }
    }
  }

  /// Centre x of column [k] when [n] items share the page width.
  double _col(int k, int n) => n >= 3 ? 110 + k * 187.5 : _w / 2 + (k - (n - 1) / 2) * 220;

  /// A 45° line from (x, y1) up to (x + height, y0), trimmed to the page.
  String _clippedStripe(double x, double y0, double y1, String stroke) {
    final h = y1 - y0;
    final a = math.max(0.0, x), b = math.min(_w, x + h);
    if (a >= b) return '';
    return '<path d="M$a ${y1 - (a - x)}L$b ${y1 - (b - x)}" stroke="$stroke" stroke-width="0.8"/>';
  }

  // ── Bold: gradient tiles, zigzag rows and price bubbles ──────────────────

  void bold() {
    final lime = PdfColorHsl((_hsl.hue + 315) % 360, _hsl.saturation < .1 ? 0 : .9, .8);
    final logo = _logo(40);
    const circles = '<g fill="#EFEFF1"><circle cx="470" cy="60" r="180"/><circle cx="20" cy="330" r="120"/>'
        '<circle cx="268" cy="150" r="27"/><circle cx="380" cy="470" r="56"/><circle cx="480" cy="850" r="215"/></g>';
    var i = 0;
    for (var n = 0; i < products.length; n++) {
      final first = n == 0;
      final g = products.sublist(i, math.min(i + 3, products.length));
      i += g.length;
      final last = i == products.length;
      final top = first ? 205.0 : 34.0, bottom = last ? 716.0 : 800.0;
      final rowH = (bottom - top) / g.length;
      _page([
        _svg(circles),
        if (first) ...[
          _svg('<defs><linearGradient id="r" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${_hex(glow)}"/>'
              '<stop offset="1" stop-color="${_hex(color)}"/></linearGradient></defs>'
              '<path d="M46 0H210V152L128 190L46 152Z" fill="url(#r)"/>'),
          _at(58, 26, 140, h: 124, pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center, children: maxOff > 0
              ? [
                  _text('GET UP TO', 13, color: PdfColors.white),
                  _fit('$maxOff%', 66, color: PdfColors.white, align: pw.Alignment.center),
                  _text('DISCOUNT', 13, color: PdfColors.white),
                ]
              : [
                  _text(_months[now.month - 1].toUpperCase(), 13, color: PdfColors.white),
                  _fit('${now.year}', 66, color: PdfColors.white, align: pw.Alignment.center),
                  _text('CATALOG', 13, color: PdfColors.white),
                ])),
          _at(240, 34, 309, pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            if (logo != null) ...[logo, pw.SizedBox(height: 6)],
            _bold('PRODUCT CATALOG', 12, color: color),
            pw.SizedBox(height: 4),
            _title(shop.toUpperCase(), shop.length > 14 ? 36 : 50, align: pw.TextAlign.right),
          ])),
        ],
        for (var k = 0; k < g.length; k++) ..._boldRow(g[k], top + k * rowH, rowH, (k + n).isEven, lime),
        if (last) ...[
          _at(0, 742, _w, pw.Container(color: const PdfColor.fromInt(0xFF0E0E10)), h: 100),
          _at(0, 724, 330, pw.Container(
            padding: const pw.EdgeInsets.only(left: 46, right: 16),
            alignment: pw.Alignment.centerLeft,
            decoration: pw.BoxDecoration(
              borderRadius: const pw.BorderRadius.only(
                  topRight: pw.Radius.circular(6), bottomRight: pw.Radius.circular(6)),
              gradient: pw.LinearGradient(colors: [glow, color]),
            ),
            child: _fit(shop.toUpperCase(), 26, color: PdfColors.white),
          ), h: 36),
          _at(46, _hasContact ? 772 : 782, 380, _order(13, color: PdfColors.white)),
          if (_hasContact) _at(46, 795, 380, _contact(8.5, color: PdfColors.grey400)),
          _at(477, 756, 72, _qr(72)),
        ] else
          _at(46, 810, 503, pw.Center(child: _order(9, color: color))),
      ]);
    }
  }

  List<pw.Widget> _boldRow(Product p, double y, double rowH, bool photoRight, PdfColor bubble) {
    final s = math.min(rowH - 46, 250.0);
    final top = y + (rowH - s) / 2;
    final x = photoRight ? 535 - s : 60.0; // tile left edge
    final tx = photoRight ? 46.0 : x + s + 34;
    final tw = (photoRight ? x - 34 : 549.0) - tx;
    final align = photoRight ? pw.TextAlign.left : pw.TextAlign.right;
    final cross = photoRight ? pw.CrossAxisAlignment.start : pw.CrossAxisAlignment.end;
    final side = photoRight ? pw.Alignment.centerLeft : pw.Alignment.centerRight;
    final hx = photoRight ? x + 16 : x - 16;
    final cut = p.hasCleanBackground && image(p.imagePath) != null;
    final lineY = y + rowH / 2 + 34;
    final off = p.percentOff;
    return [
      _svg([
        for (double o = 0; o < s * 2; o += 6)
          () {
            final a = math.max(0.0, o - s), b = math.min(s, o);
            return '<path d="M${hx + a} ${top + 16 + o - a}L${hx + b} ${top + 16 + o - b}" stroke="${_hex(color)}" stroke-width="1.6"/>';
          }(),
      ].join()),
      _at(x, top, s, h: s, pw.Container(decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(18),
        gradient: pw.LinearGradient(colors: [glow, color], begin: pw.Alignment.topLeft, end: pw.Alignment.bottomRight),
      ))),
      // Cut-out products spill over the tile; ordinary photos sit inside it.
      if (cut)
        _at(x - 14, top + 14, s + 20, h: s - 10, pw.Image(image(p.imagePath)!, fit: pw.BoxFit.contain))
      else
        _at(x + 9, top + 9, s - 18, _photo(p, radius: 12), h: s - 18),
      _at(photoRight ? x - 34 : x + s - 50, top - 14, 86, _disc(86, bubble, _price(p, 18, center: true, stacked: true))),
      _at(tx, y, tw, h: rowH / 2 + 26, pw.Column(mainAxisAlignment: pw.MainAxisAlignment.end, crossAxisAlignment: cross, children: [
        _title(p.name.toUpperCase(), 25, align: align),
        pw.SizedBox(height: 7),
        _text(p.description, 9.5, align: align, lines: 4),
      ])),
      _at(photoRight ? 46 : x + s, lineY, photoRight ? x - 46 : 549 - x - s, _bar(500, color: color, h: 2), h: 2),
      _at((photoRight ? x : x + s) - 6, lineY - 5, 12, pw.Container(decoration: pw.BoxDecoration(
          color: color, shape: pw.BoxShape.circle, border: pw.Border.all(color: PdfColors.white, width: 2.5))), h: 12),
      if (off > 0)
        _at(tx, lineY + 13, tw, pw.Align(alignment: side, child: pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
          pw.Container(color: color, padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              child: _bold('$off% OFF', 9, color: PdfColors.white)),
          pw.Container(
              decoration: pw.BoxDecoration(border: pw.Border.all(color: color, width: .7)),
              padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3.6),
              child: _text('You save ${price(p.mrp! - p.price)}', 9, color: _ink)),
        ]))),
    ];
  }

  // ── Wave: flowing gradients and stamped prices ───────────────────────────

  void wave() {
    final grad = '<defs><linearGradient id="w" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="${_hex(color)}"/>'
        '<stop offset="1" stop-color="${_hex(glow)}"/></linearGradient></defs>';
    const bottom = '<path d="M255 842C320 760 375 790 440 806C515 824 560 770 595 722V842Z" fill="url(#w)"/>'
        '';
    final blob = '<ellipse cx="486" cy="772" rx="34" ry="17" transform="rotate(-18 486 772)" fill="${_hex(color)}"/>';
    pw.Widget monthBox() => _at(330, 30, 226, h: 80, pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 18),
          decoration: pw.BoxDecoration(color: PdfColors.white, border: pw.Border.all(color: _ink, width: 1.2)),
          child: pw.Row(children: [
            pw.Expanded(child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              _bold("This Month's", 15), _text('Catalog', 15, color: _ink),
              pw.SizedBox(height: 4),
              _bold(_months[now.month - 1].toUpperCase(), 7),
            ])),
            pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
              _title('${now.year ~/ 100}', 22), _title('${now.year % 100}'.padLeft(2, '0'), 22),
            ]),
          ]),
        ));
    List<pw.Widget> footer(bool last) {
      final contact = last && _hasContact;
      return [
      _at(46, contact ? 765 : 797, 190, pw.Align(alignment: pw.Alignment.centerLeft,
          child: pw.FittedBox(fit: pw.BoxFit.scaleDown, child: _bold(shop, 9, lines: 1)))),
      _at(46, contact ? 778 : 811, 230, _order(9)),
      if (contact) _at(46, 792, 190, _contact(7.5, lines: 3)),
      ];
    }
    final logo = _logo(34);

    // Page 1: two headline products.
    final lead = _covers.take(2).toList();
    final rest = _covers.skip(2).toList();
    _page([
      _svg('$grad<path d="M0 0H595C560 62 480 18 415 96C360 160 300 170 235 146C130 108 70 215 0 262Z" fill="url(#w)"/>$bottom$blob'),
      _at(46, 0, 156, pw.Container(color: _ink), h: 222),
      _at(66, 26, 118, h: 176, pw.Column(mainAxisAlignment: pw.MainAxisAlignment.end,
          crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        if (logo != null) ...[logo, pw.Spacer()],
        _bold(shop, 21, color: PdfColors.white, lines: 4),
        pw.SizedBox(height: 12), _bar(54, color: PdfColors.white, h: 7),
      ])),
      monthBox(),
      for (var k = 0; k < lead.length; k++) ..._waveHero(lead[k],
          lead.length == 1 ? 290 : 250 + k * 268, lead.length == 1 ? 430 : 250, k.isEven),
      ...footer(rest.isEmpty),
    ]);

    // Then one headline product and a grid of up to six per page.
    for (var i = 0; i < rest.length;) {
      final left = rest.length - i;
      final g = rest.sublist(i, i + math.min(7, left));
      i += g.length;
      final grid = g.skip(1).toList();
      final top = _svg('$grad<path d="M0 0H375C320 40 300 104 215 104C140 104 70 60 0 136Z" fill="url(#w)"/>'
          '<ellipse cx="84" cy="124" rx="27" ry="15" transform="rotate(-16 84 124)" fill="${_hex(color)}"/>$bottom');
      final small = grid.length > 3;
      _page([
        top,
        _at(46, 30, 230, _fit(shop, 34, color: PdfColors.white)),
        monthBox(),
        ..._waveHero(g[0], small ? 130 : 140, grid.isEmpty ? 560 : small ? 200 : 300, i % 2 == 0),
        for (var k = 0; k < grid.length; k++)
          _at(_col(k % 3, k < 3 && small ? 3 : grid.length - (k < 3 ? 0 : 3)) - 76,
              (small ? 338 : 480) + (k ~/ 3) * 212, 152, pw.Column(children: [
            pw.SizedBox(width: small ? 128 : 152, height: small ? 118 : 160,
                child: _photo(grid[k], panel: grid[k].hasCleanBackground ? PdfColors.white : null, radius: 10, pad: .02)),
            pw.SizedBox(height: 7),
            _bold(grid[k].name, 11, align: pw.TextAlign.center, lines: small ? 1 : 2),
            pw.SizedBox(height: 3),
            _text(grid[k].description, 7.5, lines: 2, align: pw.TextAlign.center),
            pw.SizedBox(height: 5),
            _price(grid[k], 13, color: color, center: true),
          ])),
        ...footer(i == rest.length),
      ]);
    }
  }

  List<pw.Widget> _waveHero(Product p, double y, double h, bool photoRight) {
    final pw_ = math.min(h * 1.15, 285.0), ph = math.min(h - 26, 300.0);
    final top = y + (h - ph) / 2;
    final x = photoRight ? 549 - pw_ : 46.0;
    final tx = photoRight ? 46.0 : x + pw_ + 48;
    final tw = photoRight ? x - 94 : 549 - tx;
    final stamp = photoRight ? x - 38 : x + pw_ - 58;
    return [
      _at(x, top, pw_, _photo(p, panel: p.hasCleanBackground ? PdfColors.white : null, radius: 14, pad: .02), h: ph),
      _at(stamp, top + ph - 82, 96, h: 96, pw.Stack(alignment: pw.Alignment.center, children: [
        pw.SvgImage(width: 96, height: 96, svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
            '<path d="${_seal()}" fill="#FFFFFF" stroke="#1D1D1F" stroke-width="1.3"/>'
            '<circle cx="50" cy="50" r="38" fill="none" stroke="#1D1D1F" stroke-width="1"/></svg>'),
        pw.Transform.rotateBox(angle: .2, child: pw.SizedBox(width: 62, child: _price(p, 17, center: true, stacked: true))),
      ])),
      _at(tx, y, tw, h: h, pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        if (p.percentOff > 0) _fit('${p.percentOff}% OFF', 62, color: color),
        _bold(p.name, 18),
        pw.SizedBox(height: 8),
        _text(p.description, 10, lines: 5),
        pw.SizedBox(height: 12),
        _bar(60, h: 6),
      ])),
    ];
  }

  /// Scalloped edge of the price stamp.
  static String _seal() {
    const n = 26;
    String pt(double r, double a) => '${50 + r * math.cos(a)} ${50 + r * math.sin(a)}';
    const step = 2 * math.pi / n;
    return 'M${pt(44, 0)}${[
      for (var k = 0; k < n; k++) 'Q${pt(51, (k + .5) * step)} ${pt(44, (k + 1) * step)}',
    ].join()}Z';
  }
}
