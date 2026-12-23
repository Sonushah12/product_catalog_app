import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/features/settings/settings_screen.dart';

import 'helpers.dart';

void main() {
  useStore();

  test('the version shown is the real one', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+'));
  });

  testWidgets('changing the language changes every tab', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Settings');
    await tapText(tester, 'Language');
    await tapText(tester, 'हिन्दी');
    expect(store.language.value, 'hi');
    expect(find.text('सेटिंग'), findsWidgets);
    await tapText(tester, 'सामान');
    expect(find.text('पहली फ़ोटो जोड़ें'), findsOneWidget);
  });

  testWidgets('the shop profile can be changed', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Settings');
    await tapText(tester, 'Shop profile');
    await tester.enterText(find.widgetWithText(TextFormField, 'Shop name'), 'New Name');
    await tapText(tester, 'Save');
    expect(store.brand.value.name, 'New Name');
    expect(store.brand.value.phone, '919876543210');
    expect(find.text('New Name'), findsOneWidget);
  });

  testWidgets('privacy tells the truth about ads', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Settings');
    await tapText(tester, 'Privacy');
    expect(find.textContaining('advertising ID'), findsOneWidget);
  });
}
