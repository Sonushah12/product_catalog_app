import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:product_catalog_app/data/models.dart';
import 'package:product_catalog_app/features/catalog/catalog_fonts.dart';
import 'package:product_catalog_app/features/catalog/catalog_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every design has its fonts inside the app, with a rupee sign', () async {
    final printed = <String>[];
    await runZoned(() async {
      for (final t in CatalogTemplate.values) {
        final f = await loadCatalogFonts(t);
        expect([f.display, f.regular, f.bold, f.fallback], everyElement(isA<pw.TtfFont>()), reason: t.name);
        await buildCatalogPdf(
          brand: Brand(name: 'Riya Sarees', phone: '9876543210'),
          products: [Product(id: '1', name: 'Mug', price: 1299, mrp: 1499)],
          template: t,
          fonts: f,
        );
      }
    }, zoneSpecification: ZoneSpecification(print: (_, __, ___, line) => printed.add(line)));
    expect(printed, isEmpty);
  });
}
