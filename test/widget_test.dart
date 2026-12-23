import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:product_catalog_app/data/catalog_store.dart';
import 'package:product_catalog_app/main.dart';

void main() {
  late CatalogStore store;
  setUp(() async {
    store = CatalogStore(Directory.systemTemp, inMemory: true);
    await store.load();
  });

  testWidgets('app opens on an empty product list', (tester) async {
    Get.put(store);
    await tester.pumpWidget(const CatalogApp());
    await tester.pumpAndSettle();

    expect(find.text('No products yet'), findsOneWidget);
    expect(find.text('Make catalog (0)'), findsOneWidget);
  });
}
