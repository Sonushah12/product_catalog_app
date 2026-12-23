import 'package:product_catalog_app/data/catalog_store.dart';
import 'package:get/get.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  useStore();

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> openNew(WidgetTester tester) async {
    await openApp(tester);
    await tapText(tester, 'Add your first photo');
    await tapText(tester, 'No photo');
  }

  Future<void> openExisting(WidgetTester tester, Product p) async {
    await store.saveProduct(p);
    await openApp(tester);
    await tapText(tester, p.name);
  }

  testWidgets('adding asks for the photo first, then name and price', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Add your first photo');
    expect(find.text('Take photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    await tapText(tester, 'No photo');
    expect(field('MRP (optional)'), findsNothing);
    await tapText(tester, 'Save');
    expect(find.text('Enter a name'), findsOneWidget);
    expect(store.products, isEmpty);
  });

  testWidgets('two quick taps on Save add one product', (tester) async {
    await openNew(tester);
    await tester.enterText(field('Product name'), 'Mug');
    await tester.enterText(field('Price'), '1,299');
    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.products.single.price, 1299);
    expect(find.text('₹1,299'), findsOneWidget);
  });

  testWidgets('MRP shows when set and must be above the price', (tester) async {
    await openExisting(tester, Product(id: '1', name: 'Mug', price: 100, mrp: 150));
    await tester.ensureVisible(field('MRP (optional)'));
    await tester.enterText(field('MRP (optional)'), '90');
    await tapText(tester, 'Save');
    expect(find.text('MRP must be more than the price'), findsOneWidget);
    expect(store.products.single.mrp, 150);
  });

  testWidgets('leaving with changes asks first', (tester) async {
    await openExisting(tester, Product(id: '1', name: 'Mug', price: 100));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Products'), findsOneWidget, reason: 'nothing changed, so no question');

    await tapText(tester, 'Mug');
    await tester.enterText(field('Product name'), 'Cup');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Save your changes?'), findsOneWidget);
    await tapText(tester, 'Don\'t save');
    expect(store.products.single.name, 'Mug');

    await tapText(tester, 'Mug');
    await tester.enterText(field('Product name'), 'Cup');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Save')));
    await tester.pumpAndSettle();
    expect(store.products.single.name, 'Cup');
    expect(find.text('Products'), findsOneWidget);
  });

  testWidgets('delete can be undone, and photos go only after that', (tester) async {
    final photo = File('${dir.path}/img_1.jpg')..writeAsBytesSync([1]);
    await openExisting(tester, Product(id: '1', name: 'Mug', price: 100, imagePath: photo.path));
    Future<void> delete() async {
      await tester.ensureVisible(find.text('Delete product'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Delete product');
    }

    await delete();
    expect(store.products, isEmpty);
    expect(photo.existsSync(), isTrue);
    await tapText(tester, 'Undo');
    expect(store.products.single.name, 'Mug');
    expect(photo.existsSync(), isTrue);

    await tapText(tester, 'Mug');
    await delete();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    expect(photo.existsSync(), isFalse);
  });

  testWidgets('large text fits', (tester) async {
    await store.setLanguage('hi');
    await store.saveProduct(Product(id: '1', name: 'Mug', price: 100, mrp: 150));
    await openApp(tester, textScale: 1.3);
    await tapText(tester, 'Mug');
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed save says so, and can be tried again', (tester) async {
    final full = _FullPhone(dir);
    await full.load();
    Get.delete<CatalogStore>(force: true);
    Get.put<CatalogStore>(full);
    await openApp(tester);
    await tapText(tester, 'Add your first photo');
    await tapText(tester, 'No photo');
    await tester.enterText(find.widgetWithText(TextFormField, 'Product name'), 'Mug');
    await tester.enterText(find.widgetWithText(TextFormField, 'Price'), '10');
    await tapText(tester, 'Save');
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Mug'), findsOneWidget); // still open, nothing lost
    full.isFull = false;
    await tapText(tester, 'Save');
    expect(full.products.single.name, 'Mug');
    expect(find.text('Product name'), findsNothing);
  });

  testWidgets('a failed shop save says so and keeps what was typed', (tester) async {
    final full = _FullPhone(dir);
    await full.load();
    Get.delete<CatalogStore>(force: true);
    Get.put<CatalogStore>(full);
    await openApp(tester);
    await tapText(tester, 'Settings');
    await tapText(tester, 'Shop profile');
    await tester.enterText(find.widgetWithText(TextFormField, 'Shop name'), 'New name');
    await tapText(tester, 'Save');
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'New name'), findsOneWidget);
    full.isFull = false;
    await tester.pumpAndSettle(const Duration(seconds: 5)); // the message covers Save meanwhile
    await tapText(tester, 'Save');
    expect(full.brand.value.name, 'New name');
    expect(find.text('Shop name'), findsNothing);
  });
}

class _FullPhone extends CatalogStore {
  _FullPhone(super.dir) : super(inMemory: true);
  bool isFull = true;

  @override
  Future<void> saveProduct(Product p) async => isFull ? throw StateError('no space') : super.saveProduct(p);

  @override
  Future<void> saveBrand(Brand b) async => isFull ? throw StateError('no space') : super.saveBrand(b);
}
