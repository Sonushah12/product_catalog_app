import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/data/models.dart';
import 'package:product_catalog_app/routes/app_pages.dart';
import 'package:product_catalog_app/routes/app_routes.dart';

import 'helpers.dart';

void main() {
  useStore();

  setUp(() async {
    // As on a new phone.
    await store.setLanguage('');
    await store.saveBrand(Brand());
    store.onboarded = false;
  });

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('new shop: language, shop, details, products', (tester) async {
    expect(firstRoute(store), AppRoutes.onboarding);
    await openApp(tester);
    expect(find.text('English'), findsOneWidget);
    await tapText(tester, 'हिन्दी');
    expect(find.text('आपकी दुकान'), findsOneWidget);
    await back(tester);
    await tapText(tester, 'English');
    expect(find.text('Your shop'), findsOneWidget);

    await tapText(tester, 'Continue');
    expect(find.text('Enter your shop name'), findsOneWidget);
    await tester.enterText(field('Shop name'), 'Riya Home');
    await tester.pump();
    expect(find.text('Enter your shop name'), findsNothing); // gone as soon as it is right
    await tester.enterText(field('WhatsApp number'), '12345');
    await tapText(tester, 'Continue');
    expect(find.textContaining('Enter a 10-digit number'), findsOneWidget);
    await tester.enterText(field('WhatsApp number'), '098765 43210');
    await tapText(tester, 'Continue');
    expect(store.brand.value.name, 'Riya Home');
    expect(store.onboarded, isFalse);

    await tester.enterText(field('Email (optional)'), 'abc');
    await tapText(tester, 'Finish');
    expect(find.text('Check the email address'), findsOneWidget);
    await tester.enterText(field('Email (optional)'), '');
    await tester.enterText(field('Address (optional)'), '12 MG Road, Pune');
    await tapText(tester, 'Finish');
    expect(find.text('Add your first photo'), findsOneWidget);
    expect(store.brand.value.address, '12 MG Road, Pune');
    expect(store.brand.value.name, 'Riya Home');
    expect(firstRoute(store), AppRoutes.home);
  });

  testWidgets('closed halfway, it resumes where it was; details can be skipped', (tester) async {
    await store.setLanguage('en');
    await openApp(tester);
    expect(find.text('Your shop'), findsOneWidget);

    await store.saveBrand(Brand(name: 'Riya Home', phone: '9876543210'));
    await tester.pumpWidget(const SizedBox());
    await openApp(tester);
    expect(find.text('Make it look professional'), findsOneWidget);
    await tapText(tester, 'Skip');
    expect(find.text('Add your first photo'), findsOneWidget);
    expect(store.onboarded, isTrue);
  });

  testWidgets('someone updating the app is only asked for the language', (tester) async {
    await store.saveBrand(Brand(name: 'Old Shop', phone: '9876543210'));
    await openApp(tester);
    await tapText(tester, 'English');
    expect(find.text('Old Shop'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(store.onboarded, isTrue);
  });

  for (final language in ['en', 'hi']) {
    testWidgets('large text fits in $language', (tester) async {
      await store.setLanguage(language);
      await openApp(tester, textScale: 1.3);
      expect(tester.takeException(), isNull);
      await store.saveBrand(Brand(name: 'Riya Home', phone: '9876543210'));
      await tester.pumpWidget(const SizedBox());
      await openApp(tester, textScale: 1.3);
      expect(tester.takeException(), isNull);
    });
  }
}
