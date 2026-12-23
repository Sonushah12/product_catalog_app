import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

import 'catalog_pdf.dart';

/// Loads the fonts [template] is set in. They are built into the app, so
/// every design works offline.
Future<CatalogFonts> loadCatalogFonts(CatalogTemplate template) async {
  final (display, regular, bold) = switch (template) {
    CatalogTemplate.magazine => ('NotoSerif-Bold', 'NotoSerif-Regular', 'NotoSerif-Bold'),
    CatalogTemplate.studio => ('PlayfairDisplay-BlackItalic', 'Montserrat-Regular', 'Montserrat-Bold'),
    CatalogTemplate.bold => ('Oswald-Bold', 'Poppins-Regular', 'Poppins-SemiBold'),
    CatalogTemplate.wave => ('Oswald-Bold', 'WorkSans-Regular', 'Poppins-Bold'),
    _ => ('NotoSans-Bold', 'NotoSans-Regular', 'NotoSans-Bold'),
  };
  Future<pw.Font> load(String name) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  return CatalogFonts(
    display: await load(display),
    regular: await load(regular),
    bold: await load(bold),
    fallback: await load('NotoSans-Regular'),
  );
}
