import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/features/catalog/catalog_pages.dart';

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

/// Only what the page counter looks for.
Uint8List pdfOf(int pages) => ascii.encode('/Type/Pages ${'/Type/Page/Parent ' * pages}');

void main() {
  late List<int> drawn;
  var fail = false;
  setUp(() {
    drawn = [];
    fail = false;
  });

  Widget viewer(Uint8List pdf) => MaterialApp(
        home: Scaffold(
          body: CatalogPages(
            key: ObjectKey(pdf),
            pdf: pdf,
            loading: const Text('making'),
            failed: (retry) => TextButton(onPressed: retry, child: const Text('failed')),
            draw: (_, page, __) async {
              drawn.add(page);
              await Future.delayed(const Duration(milliseconds: 50));
              return fail ? throw StateError('x') : _png;
            },
          ),
        ),
      );
  final page = find.byType(Image);

  void phone(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
  }

  testWidgets('shows the making view until the first page is drawn', (tester) async {
    phone(tester);
    await tester.pumpWidget(viewer(pdfOf(2)));
    expect(find.text('making'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('making'), findsNothing);
    expect(page, findsWidgets);
  });

  testWidgets('a long catalog is drawn only where the seller is looking', (tester) async {
    phone(tester);
    await tester.pumpWidget(viewer(pdfOf(200)));
    await tester.pumpAndSettle();
    expect(drawn.length, lessThan(5));
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(drawn, containsAll([2, 3]));
    expect(drawn.length, lessThan(8));
    expect(drawn.toSet().length, drawn.length); // none drawn twice
  });

  testWidgets('coming back to a catalog shows it at once', (tester) async {
    phone(tester);
    final pdf = pdfOf(1);
    await tester.pumpWidget(viewer(pdf));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(viewer(pdf));
    expect(page, findsOneWidget);
    expect(drawn, [0]);
    await tester.pumpAndSettle();
  });

  testWidgets('a failure says so and can be tried again', (tester) async {
    phone(tester);
    fail = true;
    await tester.pumpWidget(viewer(pdfOf(1)));
    await tester.pumpAndSettle();
    fail = false;
    await tester.tap(find.text('failed'));
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
  });

  testWidgets('tapping a page opens it to zoom', (tester) async {
    phone(tester);
    await tester.pumpWidget(viewer(pdfOf(1)));
    await tester.pumpAndSettle();
    await tester.tap(page);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}
