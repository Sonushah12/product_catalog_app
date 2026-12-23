import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/core/translations.dart';

void main() {
  final en = AppTranslations().keys['en']!, hi = AppTranslations().keys['hi']!;
  Set<String> slots(String s) => RegExp(r'@\w+').allMatches(s).map((m) => m[0]!).toSet();

  test('both languages say everything', () {
    expect(hi.keys.toSet(), en.keys.toSet());
    for (final k in en.keys) {
      expect(en[k]!.trim(), isNotEmpty, reason: k);
      expect(hi[k]!.trim(), isNotEmpty, reason: k);
      expect(slots(hi[k]!), slots(en[k]!), reason: k);
    }
  });

  test('every string used in the app exists', () {
    final used = RegExp(r"'(\w+)'\s*\.tr\b|'(\w+)'\s*\.trParams\b");
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      for (final m in used.allMatches(f.readAsStringSync())) {
        expect(en, contains(m[1] ?? m[2]), reason: f.path);
      }
    }
  });

  test('locale defaults to English until chosen', () {
    expect(localeFor('').languageCode, 'en');
    expect(localeFor('hi').languageCode, 'hi');
  });
}
