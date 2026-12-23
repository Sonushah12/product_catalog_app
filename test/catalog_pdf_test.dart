import 'dart:io';
import 'package:image/image.dart' as img;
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
    for (final t in [CatalogTemplate.grid, CatalogTemplate.list, CatalogTemplate.showcase]) {
      final pdf = await buildCatalogPdf(brand: brand, products: p, template: t);
      expect(pageCount(pdf), 2);
    }
  });

  test('pdf builds with empty brand', () async {
    final pdf = await buildCatalogPdf(brand: Brand(), products: products(1), template: CatalogTemplate.grid);
    expect(pageCount(pdf), 2);
  });

  test('designs place every product, for any product count', () async {
    // Pages for 1..9 products.
    const expected = {
      CatalogTemplate.magazine: [2, 2, 2, 2, 3, 3, 3, 4, 4],
      CatalogTemplate.studio: [1, 1, 1, 1, 2, 2, 2, 2, 2],
      CatalogTemplate.bold: [1, 1, 1, 2, 2, 2, 3, 3, 3],
      CatalogTemplate.wave: [1, 1, 2, 2, 2, 2, 2, 2, 2],
    };
    for (final e in expected.entries) {
      for (var n = 1; n <= 9; n++) {
        final pdf = await buildCatalogPdf(brand: brand, products: products(n), template: e.key);
        expect(pageCount(pdf), e.value[n - 1], reason: '${e.key.name} with $n products');
      }
    }
  });

  test('80-character product name does not break any template', () async {
    final p = [Product(id: '1', name: '${'A' * 40} ${'B' * 39}', price: 1299, description: 'D ' * 200)];
    for (final t in CatalogTemplate.values) {
      await buildCatalogPdf(brand: brand, products: p, template: t);
    }
  });

  test('address and email appear once, without adding pages', () async {
    final full = Brand(
        name: 'Riya', phone: '9876543210', address: '12 MG Road, Pune 411001', email: 'riya@example.com');
    for (final t in CatalogTemplate.values) {
      for (final n in [1, 2, 5, 9]) {
        final plain = await buildCatalogPdf(brand: brand, products: products(n), template: t, compress: false);
        final pdf = await buildCatalogPdf(brand: full, products: products(n), template: t, compress: false);
        final reason = '${t.name} with $n products';
        expect('mailto:riya@example.com'.allMatches(latin1.decode(pdf)).length, 1, reason: reason);
        expect('mailto:'.allMatches(latin1.decode(plain)), isEmpty, reason: reason);
        expect(pageCount(pdf), pageCount(plain), reason: reason);
      }
    }
  });

  test('every design links to WhatsApp', () async {
    for (final t in CatalogTemplate.values) {
      final pdf = await buildCatalogPdf(brand: brand, products: products(2), template: t, compress: false);
      expect(latin1.decode(pdf), contains('https://wa.me/919876543210'), reason: t.name);
    }
  });

  test('where and how a photo was taken is not shared, but its rotation is kept', () async {
    final photo = img.Image(width: 20, height: 10);
    photo.exif.imageIfd.orientation = 6;
    photo.exif.imageIfd.make = 'SECRETCAMERA';
    final file = File('${Directory.systemTemp.createTempSync('exif').path}/a.jpg')
      ..writeAsBytesSync(img.encodeJpg(photo));
    addTearDown(() => file.parent.deleteSync(recursive: true));
    expect(latin1.decode(file.readAsBytesSync()), contains('SECRETCAMERA'));
    final kept = img.decodeJpgExif(withoutPhotoDetails(file.readAsBytesSync()))!;
    expect(kept.imageIfd.orientation, 6);
    for (final t in CatalogTemplate.values) {
      final pdf = await buildCatalogPdf(
          brand: Brand(name: 'x', logoPath: file.path),
          products: products(1)..first.imagePath = file.path,
          template: t,
          compress: false);
      expect(latin1.decode(pdf), isNot(contains('SECRETCAMERA')), reason: t.name);
    }
  });
}
