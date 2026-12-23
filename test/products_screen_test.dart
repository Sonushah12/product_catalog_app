import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:product_catalog_app/data/models.dart';
import 'package:product_catalog_app/features/products/products_screen.dart';

import 'helpers.dart';

void main() {
  useStore();

  Future<void> add(int n, {String name = 'Mug'}) async {
    for (var i = 0; i < n; i++) {
      await store.saveProduct(Product(id: '$i', name: '$name $i', price: 1299.0 + i));
    }
  }

  testWidgets('empty shop shows one thing to do and no ad', (tester) async {
    await openApp(tester);
    expect(find.text('Riya Home'), findsOneWidget);
    expect(find.text('Add your first photo'), findsOneWidget);
    expect(find.text('Add product'), findsNothing);
  });

  testWidgets('the ad space appears with the first product', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: ProductsScreen(banner: Text('AD')))));
    expect(find.text('AD'), findsNothing);
    await add(1);
    await tester.pump();
    expect(find.text('AD'), findsOneWidget);
  });

  testWidgets('products show name and price', (tester) async {
    await add(3);
    await openApp(tester);
    expect(find.text('Mug 0'), findsOneWidget);
    expect(find.text('₹1,299'), findsOneWidget);
    expect(find.text('Mug 1'), findsOneWidget);
    expect(find.text('Add product'), findsOneWidget);
  });

  for (final language in ['en', 'hi']) {
    testWidgets('large text fits a small phone in $language', (tester) async {
      await store.setLanguage(language);
      await openApp(tester, textScale: 1.3);
      expect(tester.takeException(), isNull);
      await add(3, name: 'हाथ से बना मिट्टी का बर्तन with a very long name to wrap over');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('back from another tab returns to products', (tester) async {
    await add(1);
    await openApp(tester);
    await tapText(tester, 'Settings');
    expect(find.text('Mug 0'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Mug 0'), findsOneWidget);
  });
}
