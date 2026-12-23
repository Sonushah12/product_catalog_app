import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/data/catalog_store.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('catalog_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('formatPrice uses Indian grouping', () {
    expect(formatPrice(1299), '₹1,299');
    expect(formatPrice(129999), '₹1,29,999');
    expect(formatPrice(12345678), '₹1,23,45,678');
    expect(formatPrice(999), '₹999');
    expect(formatPrice(99.5), '₹99.50');
    expect(formatPrice(99.999), '₹100');
    expect(formatPrice(1299, rupee: false), 'Rs. 1,299');
  });

  test('save and load round-trips brand and products', () async {
    final store = CatalogStore(dir);
    store.brand.value = Brand(name: 'Riya Sarees', phone: '9876543210', colorValue: 0xFFB71C1C);
    store.products.add(Product(id: '1', name: 'Red Saree', price: 899, mrp: 1199, description: 'Silk'));
    await store.save();

    final again = CatalogStore(dir);
    await again.load();
    expect(again.brand.value.name, 'Riya Sarees');
    expect(again.brand.value.colorValue, 0xFFB71C1C);
    expect(again.products.single.name, 'Red Saree');
    expect(again.products.single.price, 899);
    expect(again.products.single.percentOff, 25);
  });

  test('store loads empty when file missing or corrupt', () async {
    final store = CatalogStore(dir);
    await store.load();
    expect(store.products, isEmpty);

    File('${dir.path}/catalog.json').writeAsStringSync('{not json');
    await store.load();
    expect(store.products, isEmpty);
    expect(store.brand.value.name, '');
    expect(File('${dir.path}/catalog.json.bad').readAsStringSync(), '{not json');
  });

  test('importImage copies the file into the store folder', () async {
    final src = File('${Directory.systemTemp.path}/src_${DateTime.now().microsecondsSinceEpoch}.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    final path = await CatalogStore(dir).importImage(src.path);
    expect(path.startsWith(dir.path), isTrue);
    expect(File(path).readAsBytesSync(), [1, 2, 3]);
    src.deleteSync();
  });
}
