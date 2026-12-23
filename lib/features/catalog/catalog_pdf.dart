import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models.dart';
import 'catalog_designs.dart';
import 'hindi_text.dart';

enum CatalogTemplate { magazine, studio, bold, wave, grid, list, showcase }

const templateLabels = {
  CatalogTemplate.magazine: 'Magazine',
  CatalogTemplate.studio: 'Studio',
  CatalogTemplate.bold: 'Bold',
  CatalogTemplate.wave: 'Wave',
  CatalogTemplate.grid: 'Grid',
  CatalogTemplate.list: 'List',
  CatalogTemplate.showcase: 'Showcase',
};

class CatalogFonts {
  const CatalogFonts({required this.display, required this.regular, required this.bold, required this.fallback});
  final pw.Font display, regular, bold;

  /// Noto Sans: supplies ₹ and other glyphs the design fonts lack.
  final pw.Font fallback;
}

String _shopName(Brand brand) => brand.name.trim().isEmpty ? 'My Shop' : brand.name.trim();

String pieces(int count, String shop) => '$count ${count == 1 ? 'piece' : 'pieces'} from $shop';

/// Draws every Hindi word [buildCatalogPdf] will need for this catalog.
Future<HindiWords> hindiFor(Brand brand, List<Product> products) {
  final shop = _shopName(brand);
  final names = [shop, for (final p in products) p.name.trim()];
  return HindiWords.render(
    bold: [
      ...names,
      for (final n in names) n.toUpperCase(), // some designs set names in capitals
      for (final n in names) if (n.isNotEmpty) String.fromCharCode(n.runes.first), // stands in for a photo
    ],
    regular: [shop, pieces(products.length, shop), brand.address, for (final p in products) p.description],
  );
}

/// Builds the catalog PDF. Without [fonts]
/// the built-in font is used, which has no ₹ glyph, so prices fall back to
/// "Rs.".
Future<Uint8List> buildCatalogPdf({
  required Brand brand,
  required List<Product> products,
  required CatalogTemplate template,
  CatalogFonts? fonts,
  HindiWords hindi = const HindiWords(),
  bool compress = true,
  void Function(String word)? onMissingWord,
}) async {
  final rupee = fonts != null;
  final text = CatalogText(hindi, onMissingWord: onMissingWord);
  final color = PdfColor.fromInt(brand.colorValue);
  final shop = _shopName(brand);
  final doc = pw.Document(
    title: '$shop catalog',
    compress: compress,
    theme: fonts == null
        ? null
        : pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold, fontFallback: [fonts.fallback]),
  );
  String price(Product p) => formatPrice(p.price, rupee: rupee);

  if (template.index < CatalogTemplate.grid.index) {
    final images = <String?, pw.ImageProvider?>{}; // a photo used twice is embedded once
    final designer = CatalogDesigner(
      doc: doc,
      brand: brand,
      shop: shop,
      products: products,
      display: fonts?.display,
      price: (v) => formatPrice(v, rupee: rupee),
      text: text,
      image: (path) => images.putIfAbsent(path, () => _image(path)),
    );
    if (products.isNotEmpty) {
      switch (template) {
        case CatalogTemplate.magazine:
          designer.magazine();
        case CatalogTemplate.studio:
          designer.studio();
        case CatalogTemplate.bold:
          designer.bold();
        default:
          designer.wave();
      }
    }
    return doc.save();
  }

  final order = pw.Text('Order on WhatsApp: ${brand.phone}',
      style: pw.TextStyle(color: color, fontSize: 11, fontWeight: pw.FontWeight.bold));
  final whatsapp = normalizePhone(brand.phone);
  final footer = brand.phone.trim().isEmpty
      ? null
      : pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.only(top: 8),
          child: whatsapp == null
              ? order
              : pw.UrlLink(destination: 'https://wa.me/$whatsapp', child: order),
        );

  pw.Widget header() => pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        margin: const pw.EdgeInsets.only(bottom: 12),
        decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: color, width: 2))),
        child: text(shop, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: color)),
      ));

  pw.Widget nameText(Product p, double size) => text(p.name,
      maxLines: 2, style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold));
  pw.Widget priceText(Product p, double size) => pw.Text(price(p),
      style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold, color: color));

  // ── Cover ────────────────────────────────────────────────────────────────
  final logo = _image(brand.logoPath);
  final email = brand.email.trim(), address = brand.address.trim().replaceAll(RegExp(r'\s+'), ' ');
  const small = pw.TextStyle(fontSize: 11, color: PdfColors.grey700);
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    build: (_) => pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        if (logo != null) pw.SizedBox(height: 140, child: pw.Image(logo, fit: pw.BoxFit.contain)),
        pw.SizedBox(height: 24),
        text(shop, align: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 36, fontWeight: pw.FontWeight.bold, color: color)),
        pw.SizedBox(height: 8),
        pw.Text('Product Catalog', style: const pw.TextStyle(fontSize: 18, color: PdfColors.grey700)),
        pw.SizedBox(height: 16),
        pw.Container(width: 80, height: 4, color: color),
        pw.SizedBox(height: 16),
        pw.Text('${products.length} products', style: const pw.TextStyle(color: PdfColors.grey700)),
        if (footer != null) footer,
        if (email.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 8),
            child: pw.UrlLink(destination: 'mailto:$email', child: pw.Text(email, style: small)),
          ),
        if (address.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: text(address, align: pw.TextAlign.center, maxLines: 2, style: small),
          ),
      ],
    ),
  ));

  switch (template) {
    case CatalogTemplate.magazine || CatalogTemplate.studio || CatalogTemplate.bold || CatalogTemplate.wave:
      break; // returned above
    case CatalogTemplate.grid:
      for (var i = 0; i < products.length; i += 4) {
        final chunk = products.sublist(i, (i + 4).clamp(0, products.length));
        doc.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
            header(),
            // Fixed 2×2 cells; empty cells stay blank so a short last page stays top-aligned.
            for (var r = 0; r < 2; r++) ...[
              if (r == 1) pw.SizedBox(height: 12),
              pw.Expanded(
                child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
                  for (var c = 0; c < 2; c++) ...[
                    if (c == 1) pw.SizedBox(width: 12),
                    pw.Expanded(
                      child: r * 2 + c >= chunk.length
                          ? pw.SizedBox()
                          : pw.Container(
                              padding: const pw.EdgeInsets.all(8),
                              decoration: pw.BoxDecoration(
                                  border: pw.Border.all(color: PdfColors.grey300),
                                  borderRadius: pw.BorderRadius.circular(6)),
                              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                                pw.Expanded(child: _photo(chunk[r * 2 + c].imagePath)),
                                pw.SizedBox(height: 6),
                                nameText(chunk[r * 2 + c], 12),
                                pw.SizedBox(height: 2),
                                priceText(chunk[r * 2 + c], 13),
                              ]),
                            ),
                    ),
                  ],
                ]),
              ),
            ],
            if (footer != null) footer,
          ]),
        ));
      }
    case CatalogTemplate.list:
      doc.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (_) => header(),
        footer: footer == null ? null : (_) => footer,
        build: (_) => [
          for (final p in products)
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 8),
              decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300))),
              child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.SizedBox(width: 90, height: 90, child: _photo(p.imagePath)),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    nameText(p, 13),
                    if (p.description.trim().isNotEmpty)
                      text(p.description, maxLines: 3,
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                  ]),
                ),
                pw.SizedBox(width: 12),
                priceText(p, 14),
              ]),
            ),
        ],
      ));
    case CatalogTemplate.showcase:
      for (final p in products) {
        doc.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (_) => pw.Column(children: [
            header(),
            pw.Expanded(child: _photo(p.imagePath)),
            pw.SizedBox(height: 16),
            text(p.name, maxLines: 2, align: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            if (p.description.trim().isNotEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 6),
                child: text(p.description, maxLines: 4, align: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
              ),
            pw.SizedBox(height: 10),
            priceText(p, 24),
            if (footer != null) footer,
          ]),
        ));
      }
  }

  return doc.save();
}

/// Phones write where and when a photo was taken into its file. Catalogs go to
/// strangers, so only the rotation stays.
Uint8List withoutPhotoDetails(Uint8List photo) {
  final details = img.decodeJpgExif(photo); // null for other formats, which the PDF re-encodes
  if (details == null) return photo;
  final kept = img.ExifData();
  final rotation = details.imageIfd.orientation;
  if (rotation != null) kept.imageIfd.orientation = rotation;
  return img.injectJpgExif(photo, kept) ?? photo;
}

pw.ImageProvider? _image(String? path) {
  if (path == null) return null;
  try {
    final f = File(path);
    return f.existsSync() ? pw.MemoryImage(withoutPhotoDetails(f.readAsBytesSync())) : null;
  } catch (_) {
    return null; // unreadable or not an image: show the placeholder instead
  }
}

pw.Widget _photo(String? path) {
  final img = _image(path);
  if (img == null) {
    return pw.Container(
      color: PdfColors.grey200,
      alignment: pw.Alignment.center,
      child: pw.Text('No photo', style: const pw.TextStyle(color: PdfColors.grey500)),
    );
  }
  return pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain));
}
