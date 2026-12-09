import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/data/models.dart';
import 'package:product_catalog_app/features/catalog/catalog_pdf.dart';

int pageCount(Uint8List bytes) =>
    RegExp(r'/Type\s*/Page(?![a-zA-Z])').allMatches(latin1.decode(bytes)).length;

List<Product> products(int n) => [
      for (var i = 0; i < n; i++)
        Product(id: '$i', name: 'Product $i', price: 499.0 + i, description: 'Cotton, size M')
    ];

final brand = Brand(name: 'Riya Sarees', phone: '9876543210', colorValue: 0xFFB71C1C);

void main() {
  test('grid puts 4 per page after the cover', () async {
    final pdf = await buildCatalogPdf(brand: brand, products: products(5), template: CatalogTemplate.grid);
    expect(pageCount(pdf), 3);
  });

  test('showcase puts 1 per page after the cover', () async {
    final pdf = await buildCatalogPdf(brand: brand, products: products(5), template: CatalogTemplate.showcase);
    expect(pageCount(pdf), 6);
  });

  test('list builds', () async {
    final pdf = await buildCatalogPdf(brand: brand, products: products(5), template: CatalogTemplate.list);
    expect(pageCount(pdf), greaterThanOrEqualTo(2));
  });

  test('pdf builds when image file missing', () async {
    final p = products(1)..first.imagePath = '/does/not/exist.jpg';
    for (final t in CatalogTemplate.values) {
      final pdf = await buildCatalogPdf(brand: brand, products: p, template: t);
      expect(pageCount(pdf), 2);
    }
  });

  test('pdf builds with empty brand', () async {
    final pdf = await buildCatalogPdf(brand: Brand(), products: products(1), template: CatalogTemplate.grid);
    expect(pageCount(pdf), 2);
  });

  test('80-character product name does not break any template', () async {
    final p = [Product(id: '1', name: '${'A' * 40} ${'B' * 39}', price: 1299, description: 'D ' * 200)];
    for (final t in CatalogTemplate.values) {
      await buildCatalogPdf(brand: brand, products: p, template: t);
    }
  });
}
