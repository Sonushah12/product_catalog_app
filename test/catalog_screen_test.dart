import 'package:flutter/services.dart';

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
            return true;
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
    await tester.pump(const Duration(seconds: 1)); // let it finish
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

  testWidgets('a product brought back with Undo is in the catalog shown and shared', (tester) async {
    final mug = Product(id: '1', name: 'Mug', price: 1);
    var n = 0;
    Get.delete<CatalogBuilder>(force: true);
    Get.put(CatalogBuilder(store, make: (_) async => Uint8List.fromList('v${++n}'.codeUnits)));
    await store.saveProduct(mug);
    await store.saveProduct(Product(id: '2', name: 'Cup', price: 1));
    await store.deleteProduct(mug);
    await open(tester);
    expect(find.text('PDF v1'), findsOneWidget);
    await store.saveProduct(mug);
    await tester.pumpAndSettle();
    expect(find.text('PDF v2'), findsOneWidget);
  });

  group('the real share sheet', () {
    void go(WidgetTester tester, List<AppLifecycleState> states) {
      for (final s in states) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
    }

    const away = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
    const back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

    Future<void> tapShare(WidgetTester tester) async {
      CatalogScreen.now = tester.binding.clock.now;
      addTearDown(() => CatalogScreen.now = DateTime.now);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('net.nfet.printing'), (call) async => 1);
      await store.saveProduct(Product(id: '1', name: 'Mug', price: 1));
      await tester.pumpWidget(GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en'),
        home: Scaffold(body: CatalogScreen(preview: (_) => const SizedBox())),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share catalog'));
      await tester.pump();
    }

    testWidgets('that never opens is reported', (tester) async {
      await tapShare(tester);
      await tester.pump(const Duration(seconds: 9));
      await tester.pump();
      expect(find.textContaining('Could not share'), findsOneWidget);
      expect(store.shareCount, 0);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('counts only once the seller is back, and soon', (tester) async {
      await tapShare(tester);
      go(tester, away);
      await tester.pump(const Duration(minutes: 3));
      expect(store.shareCount, 0);
      go(tester, back);
      await tester.pump();
      expect(store.shareCount, 0); // back after a long chat: no ad, no rating

      await tester.pumpAndSettle();
      await tester.tap(find.text('Share catalog'));
      await tester.pump();
      go(tester, away);
      go(tester, back);
      await tester.pump();
      expect(store.shareCount, 1);
    });
  });
}
