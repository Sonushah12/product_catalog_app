import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:product_catalog_app/data/catalog_store.dart';
import 'package:product_catalog_app/features/shell/home_shell.dart';
import 'package:product_catalog_app/main.dart';

late CatalogStore store;
late Directory dir;

/// A fresh in-memory store for each test, already through onboarding.
void useStore() {
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('widgets');
    store = CatalogStore(dir, inMemory: true);
    await store.load();
    await store.setLanguage('en');
    await store.saveBrand(Brand(name: 'Riya Home', phone: '919876543210'));
    store.onboarded = true;
    Get.put(store);
    HomeShell.openTab(0);
  });
  tearDown(() async {
    Get.reset();
    await Hive.close();
    dir.deleteSync(recursive: true);
  });
}

/// Opens the app on a small phone.
Future<void> openApp(WidgetTester tester, {double textScale = 1}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 640);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(const CatalogApp());
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}
