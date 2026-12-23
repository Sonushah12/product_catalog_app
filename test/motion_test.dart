import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/features/catalog/building_animation.dart';
import 'package:product_catalog_app/features/splash/splash_overlay.dart';

void main() {
  Widget app(Widget child, {bool still = false}) => MediaQuery(
        data: MediaQueryData(size: const Size(360, 640), disableAnimations: still),
        child: Directionality(textDirection: TextDirection.ltr, child: child),
      );
  final splash = find.byKey(const Key('splash'));

  testWidgets('the opening animation is over within a second, with the app ready under it', (tester) async {
    await tester.pumpWidget(app(const SplashOverlay(child: Text('app'))));
    expect(splash, findsOneWidget);
    expect(find.text('app'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(splash, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(splash, findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('no opening animation when the phone removes animations', (tester) async {
    await tester.pumpWidget(app(const SplashOverlay(child: Text('app')), still: true));
    await tester.pump();
    expect(splash, findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the making animation needs no photos, and stops when removed', (tester) async {
    await tester.pumpWidget(app(const BuildingAnimation(photos: [])));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(app(const SizedBox()));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the making animation is still when animations are off', (tester) async {
    await tester.pumpWidget(app(const BuildingAnimation(photos: ['/no/such.jpg']), still: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
