class Brand {
  String name;
  String phone;
  String? logoPath;
  int colorValue;

  Brand({this.name = '', this.phone = '', this.logoPath, this.colorValue = 0xFF6C63FF});

  Map<String, dynamic> toJson() =>
      {'name': name, 'phone': phone, 'logoPath': logoPath, 'colorValue': colorValue};

  factory Brand.fromJson(Map<String, dynamic> j) => Brand(
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        logoPath: j['logoPath'],
        colorValue: j['colorValue'] ?? 0xFF6C63FF,
      );
}

class Product {
  String id;
  String name;
  double price;
  String description;

  /// Photo shown in the catalog (may be the cleaned-up version).
  String? imagePath;

  /// The seller's untouched photo, kept so "Undo" can restore it.
  String? originalPath;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.description = '',
    this.imagePath,
    this.originalPath,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'description': description,
        'imagePath': imagePath,
        'originalPath': originalPath,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        name: j['name'] ?? '',
        price: (j['price'] as num?)?.toDouble() ?? 0,
        description: j['description'] ?? '',
        imagePath: j['imagePath'],
        originalPath: j['originalPath'],
      );
}

/// 1299 → ₹1,299 ; 129999 → ₹1,29,999 (Indian lakh grouping).
String formatPrice(double price, {bool rupee = true}) {
  final whole = price.truncate();
  final paise = ((price - whole) * 100).round();
  var digits = whole.toString();
  var grouped = '';
  if (digits.length > 3) {
    grouped = ',${digits.substring(digits.length - 3)}';
    digits = digits.substring(0, digits.length - 3);
    while (digits.length > 2) {
      grouped = ',${digits.substring(digits.length - 2)}$grouped';
      digits = digits.substring(0, digits.length - 2);
    }
    grouped = '$digits$grouped';
  } else {
    grouped = digits;
  }
  final text = paise == 0 ? grouped : '$grouped.${paise.toString().padLeft(2, '0')}';
  return rupee ? '₹$text' : 'Rs. $text';
}
