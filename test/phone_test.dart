import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/data/models.dart';

void main() {
  test('normalizePhone', () {
    expect(normalizePhone('98765 43210'), '919876543210');
    expect(normalizePhone('098765 43210'), '919876543210');
    expect(normalizePhone('+91 98765-43210'), '919876543210');
    expect(normalizePhone('+971 50 123 4567'), '971501234567');
    expect(normalizePhone('12345'), isNull);
    expect(normalizePhone(''), isNull);
  });
}
