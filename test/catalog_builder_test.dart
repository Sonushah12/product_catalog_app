import 'package:product_catalog_app/features/catalog/catalog_pages.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/data/models.dart';
import 'package:product_catalog_app/features/catalog/catalog_builder.dart';
import 'package:product_catalog_app/features/catalog/catalog_pdf.dart';

import 'helpers.dart';

void main() {
  useStore();
  const a = CatalogTemplate.magazine, b = CatalogTemplate.studio;

  late List<CatalogTemplate> built;
  late CatalogBuilder builder;
  setUp(() {
    built = [];
    builder = CatalogBuilder(store, make: (t) async {
      built.add(t);
      return Uint8List.fromList([built.length]);
    });
  });

  test('a design already opened is not built again', () async {
    final first = await builder.pdf(a);
    await builder.pdf(b);
    expect(await builder.pdf(a), same(first));
    expect(built, [a, b]);
  });

  test('a change to a product or the shop builds again', () async {
    await builder.pdf(a);
    await store.saveProduct(Product(id: '1', name: 'Mug', price: 1));
    await builder.pdf(a);
    await store.saveBrand(Brand(name: 'New'));
    await builder.pdf(a);
    expect(built, [a, a, a]);
  });

  test('a change while building means the old one is never handed out', () async {
    final gate = Completer<void>();
    var n = 0;
    builder = CatalogBuilder(store, make: (_) async {
      final mine = ++n;
      if (mine == 1) await gate.future;
      return Uint8List.fromList([mine]);
    });
    final old = builder.pdf(a);
    await store.saveBrand(Brand(name: 'New'));
    final fresh = builder.pdf(a);
    gate.complete();
    await old;
    expect(await fresh, [2]);
    expect(await builder.pdf(a), [2]);
  });

  test('a failure is not remembered', () async {
    var fail = true;
    builder = CatalogBuilder(store, make: (_) async => fail ? throw StateError('x') : Uint8List(1));
    await expectLater(builder.pdf(a), throwsStateError);
    fail = false;
    expect(await builder.pdf(a), hasLength(1));
  });

  test('keeps only the last three', () async {
    for (final t in CatalogTemplate.values.take(4)) {
      await builder.pdf(t);
    }
    await builder.pdf(CatalogTemplate.values[3]);
    expect(built.length, 4);
    await builder.pdf(CatalogTemplate.values[0]);
    expect(built.length, 5);
  });

  test('counts the pages of a PDF', () async {
    for (final n in [1, 5]) {
      final pdf = await buildCatalogPdf(
          brand: Brand(), products: [for (var i = 0; i < n; i++) Product(id: '$i', name: 'a', price: 1)],
          template: CatalogTemplate.showcase);
      expect(countPages(pdf), n + 1);
    }
  });
}
