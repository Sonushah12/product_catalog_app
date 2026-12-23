import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:product_catalog_app/core/constants/app_theme.dart';
import 'package:product_catalog_app/core/translations.dart';
import 'package:product_catalog_app/data/models.dart';
import 'package:product_catalog_app/features/catalog/catalog_builder.dart';
import 'package:product_catalog_app/features/catalog/catalog_screen.dart';

import 'helpers.dart';

void main() {
  useStore();
  var fail = false;
  late List<String> shared;

  setUp(() {
    fail = false;
    shared = [];
    Get.put(CatalogBuilder(store, make: (t) async => fail ? throw StateError('x') : Uint8List.fromList(t.name.codeUnits)));
  });

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 560);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.light,
      translations: AppTranslations(),
      locale: const Locale('en'),
      home: Scaffold(
        body: CatalogScreen(
          preview: (pdf) => Text('PDF ${String.fromCharCodes(pdf)}'),
          share: (pdf, name) async {
            shared.add(name);
            await Future.delayed(const Duration(milliseconds: 300));
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('with no products it offers to add one', (tester) async {
    await open(tester);
    expect(find.text('Add product'), findsOneWidget);
    expect(find.text('Share catalog'), findsNothing);
  });

  testWidgets('opens on the last design used, and remembers a new one', (tester) async {
    await store.saveProduct(Product(id: '1', name: 'Mug', price: 1));
    store.lastTemplate = 'studio';
    await open(tester);
    expect(find.text('PDF studio'), findsOneWidget);
    await tapText(tester, 'Bold');
    expect(find.text('PDF bold'), findsOneWidget);
    expect(store.lastTemplate, 'bold');
  });

  testWidgets('two quick taps share once', (tester) async {
    await store.saveProduct(Product(id: '1', name: 'Mug', price: 1));
    await store.saveBrand(Brand(name: 'रिया / Home'));
    await open(tester);
    await tester.tap(find.text('Share catalog'));
    await tester.tap(find.text('Share catalog'));
    await tester.pumpAndSettle();
    expect(shared, ['रिया-Home-catalog.pdf']);
    await tapText(tester, 'Share catalog');
    expect(shared.length, 2);
  });

  testWidgets('a failure says so and can be tried again', (tester) async {
    await store.saveProduct(Product(id: '1', name: 'Mug', price: 1));
    fail = true;
    await open(tester);
    expect(find.text('Could not make the catalog.'), findsOneWidget);
    await tapText(tester, 'Share catalog');
    expect(shared, isEmpty);
    fail = false;
    await tapText(tester, 'Try again');
    expect(find.text('PDF magazine'), findsOneWidget);
  });

  testWidgets('large text fits', (tester) async {
    await store.saveProduct(Product(id: '1', name: 'Mug', price: 1));
    await open(tester, textScale: 1.3);
    expect(tester.takeException(), isNull);
  });
}
