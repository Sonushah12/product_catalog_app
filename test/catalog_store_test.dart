import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:product_catalog_app/data/catalog_store.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('catalog_test'));
  tearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  test('formatPrice uses Indian grouping', () {
    expect(formatPrice(1299), '₹1,299');
    expect(formatPrice(129999), '₹1,29,999');
    expect(formatPrice(12345678), '₹1,23,45,678');
    expect(formatPrice(999), '₹999');
    expect(formatPrice(99.5), '₹99.50');
    expect(formatPrice(99.999), '₹100');
    expect(formatPrice(1299, rupee: false), 'Rs. 1,299');
  });

  /// A fresh launch of the app on the same folder.
  Future<CatalogStore> launch() async {
    await Hive.close();
    final store = CatalogStore(dir);
    await store.load();
    return store;
  }

  File file(String name) => File('${dir.path}/$name');

  test('round trip', () async {
    final photo = file('img_1.jpg')..writeAsBytesSync([1]);
    var store = await launch();
    expect(store.products, isEmpty);
    expect(store.language.value, '');
    final before = store.revision.value;
    await store.saveBrand(Brand(
        name: 'Riya Sarees', phone: '9876543210', colorValue: 0xFFB71C1C, address: '12 MG Road', email: 'a@b.in'));
    await store.saveProduct(
        Product(id: '1', name: 'Red Saree', price: 899, mrp: 1199, description: 'Silk', imagePath: photo.path));
    expect(store.revision.value, before + 2);
    await store.setLanguage('hi');
    store.onboarded = true;
    store.shareCount = 3;
    store.lastTemplate = 'wave';

    store = await launch();
    expect(store.brand.value.name, 'Riya Sarees');
    expect(store.brand.value.colorValue, 0xFFB71C1C);
    expect(store.brand.value.address, '12 MG Road');
    expect(store.brand.value.email, 'a@b.in');
    expect(store.products.single.name, 'Red Saree');
    expect(store.products.single.percentOff, 25);
    expect(File(store.products.single.imagePath!).existsSync(), isTrue);
    expect(store.language.value, 'hi');
    expect(store.onboarded, isTrue);
    expect(store.shareCount, 3);
    expect(store.lastTemplate, 'wave');
  });

  test('saving an existing product updates it', () async {
    final store = await launch();
    final p = Product(id: '1', name: 'Mug', price: 1);
    await store.saveProduct(p);
    await store.saveProduct(p..name = 'Cup');
    expect(store.products.single.name, 'Cup');
    expect((await launch()).products.single.name, 'Cup');
  });

  String oldFile() {
    file('img_2.jpg').writeAsBytesSync([1]);
    return jsonEncode({
      'brand': {'name': 'Old Shop', 'phone': '9876543210', 'logoPath': null, 'colorValue': 0xFF1565C0},
      'products': [
        {'id': '1', 'name': 'No photo left', 'price': 5, 'imagePath': '${dir.path}/img_gone.jpg'},
        {'id': '2', 'name': 'Mug', 'price': 10.5, 'imagePath': '${dir.path}/img_2.jpg'},
      ],
    });
  }

  test('migrates catalog.json once', () async {
    file('catalog.json').writeAsStringSync(oldFile());
    var store = await launch();
    expect(store.products.map((p) => p.name), ['No photo left', 'Mug']);
    expect(store.brand.value.name, 'Old Shop');
    expect(store.onboarded, isFalse);
    expect(file('catalog.json').existsSync(), isFalse);
    expect(file('catalog.json.migrated').existsSync(), isTrue);

    store = await launch();
    expect(store.products.length, 2);
    expect(store.products.last.price, 10.5);
  });

  test('corrupt catalog.json starts empty and is kept', () async {
    file('catalog.json').writeAsStringSync('{not json');
    final store = await launch();
    expect(store.products, isEmpty);
    expect(store.brand.value.name, '');
    expect(file('catalog.json.bad').readAsStringSync(), '{not json');
  });

  test('delete then save again keeps the order', () async {
    final store = await launch();
    for (final id in ['1', '2', '3']) {
      await store.saveProduct(Product(id: id, name: id, price: 1));
    }
    final first = store.products.first;
    await store.deleteProduct(first);
    expect(store.products.map((p) => p.id), ['2', '3']);
    await store.saveProduct(first);
    expect(store.products.map((p) => p.id), ['1', '2', '3']);
  });

  test('removes stray photos only', () async {
    final old = DateTime.now().subtract(const Duration(days: 2));
    for (final n in ['img_used.jpg', 'img_stray.jpg', 'clean_stray.png', 'font_old.ttf', 'img_logo.png', 'notes.txt']) {
      file(n)
        ..writeAsBytesSync([1])
        ..setLastModifiedSync(old);
    }
    file('img_new.jpg').writeAsBytesSync([1]);
    final store = await launch();
    // First launch had no products, so put the used one back before relaunching.
    file('img_used.jpg')
      ..writeAsBytesSync([1])
      ..setLastModifiedSync(old);
    file('img_logo.png')
      ..writeAsBytesSync([1])
      ..setLastModifiedSync(old);
    await store.saveProduct(Product(id: '1', name: 'a', price: 1, imagePath: file('img_used.jpg').path));
    await store.saveBrand(Brand(name: 'x', logoPath: file('img_logo.png').path));
    await launch();
    expect(file('img_used.jpg').existsSync(), isTrue);
    expect(file('img_logo.png').existsSync(), isTrue);
    expect(file('img_new.jpg').existsSync(), isTrue);
    expect(file('notes.txt').existsSync(), isTrue);
    expect(file('img_stray.jpg').existsSync(), isFalse);
    expect(file('clean_stray.png').existsSync(), isFalse);
    expect(file('font_old.ttf').existsSync(), isFalse);
  });

  test('importImage copies the file into the store folder', () async {
    final src = File('${Directory.systemTemp.path}/src_${DateTime.now().microsecondsSinceEpoch}.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    final path = await CatalogStore(dir).importImage(src.path);
    expect(path.startsWith(dir.path), isTrue);
    expect(File(path).readAsBytesSync(), [1, 2, 3]);
    src.deleteSync();
  });

  group('when the old catalog could not be brought over', () {
    void oldPhoto(String name) => file(name)
      ..writeAsBytesSync([1])
      ..setLastModifiedSync(DateTime.now().subtract(const Duration(days: 2)));

    test('its photos are kept, and what was typed since is not overwritten', () async {
      final json = oldFile(); // too long a key makes Hive refuse, like a full phone would
      file('catalog.json').writeAsStringSync(json.replaceFirst('"id":"1"', '"id":"${'x' * 300}"'));
      oldPhoto('img_2.jpg');
      var store = await launch();
      expect(store.products, isEmpty);
      expect(file('img_2.jpg').existsSync(), isTrue);
      await store.saveBrand(Brand(name: 'Typed since'));

      file('catalog.json').writeAsStringSync(json);
      store = await launch();
      expect(store.products.length, 2);
      expect(File(store.products.last.imagePath!).existsSync(), isTrue);
      expect(store.brand.value.name, 'Typed since');
    });

    test('photos are kept beside an unreadable file', () async {
      file('catalog.json').writeAsStringSync('{not json');
      oldPhoto('img_2.jpg');
      await launch();
      await launch();
      expect(file('img_2.jpg').existsSync(), isTrue);
    });
  });

  test('a save that fails changes nothing on screen', () async {
    final store = await launch();
    final p = Product(id: '1', name: 'Mug', price: 1);
    await store.saveProduct(p);
    await Hive.close(); // every write now fails
    await expectLater(store.saveProduct(Product(id: '2', name: 'Cup', price: 1)), throwsA(anything));
    await expectLater(store.deleteProduct(p), throwsA(anything));
    await expectLater(store.saveBrand(Brand(name: 'New')), throwsA(anything));
    expect(store.products.single.name, 'Mug');
    expect(store.brand.value.name, '');
  });
}
