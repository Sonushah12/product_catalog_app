import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/features/catalog/catalog_pages.dart';

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

void main() {
  late StreamController<Uint8List> drawing;
  late int drawn;
  setUp(() {
    drawing = StreamController();
    drawn = 0;
  });

  Widget pages(Uint8List pdf) => MaterialApp(
        home: Scaffold(
          body: CatalogPages(
            key: ObjectKey(pdf),
            pdf: pdf,
            loading: const Text('making'),
            failed: const Text('failed'),
            draw: (_, __) {
              drawn++;
              return drawing.stream;
            },
          ),
        ),
      );
  final page = find.byType(Image);

  void tallScreen(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 1200); // room for two pages
    addTearDown(tester.view.reset);
  }

  testWidgets('shows the making view until the first page, then each page as it comes', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(pages(Uint8List(1)));
    expect(find.text('making'), findsOneWidget);
    drawing.add(_png);
    await tester.pump();
    await tester.pump();
    expect(find.text('making'), findsNothing);
    expect(page, findsOneWidget);
    drawing.add(_png);
    await tester.pump();
    await tester.pump();
    expect(page, findsNWidgets(2));
  });

  testWidgets('coming back to a catalog shows its pages at once, without drawing again', (tester) async {
    tallScreen(tester);
    final pdf = Uint8List(1);
    await tester.pumpWidget(pages(pdf));
    drawing.add(_png);
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    drawing.add(_png); // keeps going while away
    await tester.pump();
    await tester.pumpWidget(pages(pdf));
    expect(page, findsNWidgets(2));
    expect(drawn, 1);
  });

  testWidgets('a failure says so, and is tried again next time', (tester) async {
    final pdf = Uint8List(1);
    await tester.pumpWidget(pages(pdf));
    drawing.addError(StateError('x'));
    await tester.pump();
    await tester.pump();
    expect(find.text('failed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    drawing = StreamController();
    await tester.pumpWidget(pages(pdf));
    expect(drawn, 2);
  });

  testWidgets('tapping a page opens it to zoom', (tester) async {
    await tester.pumpWidget(pages(Uint8List(1)));
    drawing.add(_png);
    await tester.pump();
    await tester.pump();
    await tester.tap(page);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}
