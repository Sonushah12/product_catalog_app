import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/data/models.dart';
import 'package:product_catalog_app/features/catalog/catalog_fonts.dart';
import 'package:product_catalog_app/features/catalog/catalog_pdf.dart';
import 'package:product_catalog_app/features/catalog/hindi_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final hind = FontLoader('Hind');
    for (final w in ['Regular', 'Bold']) {
      hind.addFont(rootBundle.load('assets/fonts/Hind-$w.ttf'));
    }
    await hind.load();
  });

  final brand = Brand(name: 'हिन्दी कैटलॉग', phone: '9876543210');
  final product = Product(id: '1', name: 'श्री लक्ष्मी Silk साड़ी 2-pack', price: 899, description: 'शुद्ध सिल्क, फ़्री साइज़');

  test('spots Hindi', () {
    expect(hasDevanagari('Silk साड़ी'), isTrue);
    expect(hasDevanagari('Silk ₹899'), isFalse);
  });

  test('draws each word once, and nothing for English', () async {
    final words = await HindiWords.render(bold: ['लाल साड़ी', 'नीली साड़ी', 'Red Mug'], regular: []);
    expect(words.bold.keys, unorderedEquals(['लाल', 'साड़ी', 'नीली']));
    expect(words.regular, isEmpty);
    final word = words.bold['साड़ी']!;
    expect(word.alpha.length, word.width * word.height);
    expect(word.alpha.any((a) => a > 200), isTrue);

    final english = await hindiFor(Brand(name: 'Riya'), [Product(id: '1', name: 'Mug', price: 1)]);
    expect(english.bold, isEmpty);
    expect(english.regular, isEmpty);
  });

  test('long text keeps to its line limit', () async {
    final long = 'यह साड़ी बहुत अच्छी है और हर मौसम में आराम देती है ' * 4;
    final text = CatalogText(await HindiWords.render(bold: [], regular: [long]));
    final lines = text.wrap(long, size: 10, bold: false, width: 120, maxLines: 3);
    expect(lines.length, 3);
    expect(lines.first.length, greaterThan(1));
    expect(text.wrap('यह', size: 10, bold: false, width: 120, maxLines: 3).length, 1);
    // Room without limits, as inside a FittedBox.
    expect(text.wrap(long, size: 10, bold: false, width: double.infinity, maxLines: 3).length, 1);
  });

  test('every design builds with Hindi names, using only drawn words', () async {
    final words = await hindiFor(brand, [product]);
    for (final t in CatalogTemplate.values) {
      final missing = <String>[];
      final pdf = await buildCatalogPdf(
        brand: brand,
        products: [product],
        template: t,
        fonts: await loadCatalogFonts(t),
        hindi: words,
        onMissingWord: missing.add,
      );
      expect(pdf.length, greaterThan(1000));
      expect(missing, isEmpty, reason: t.name);
    }
  });
}
