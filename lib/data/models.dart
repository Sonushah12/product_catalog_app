class Brand {
  String name;
  String phone;
  String address;
  String email;
  String? logoPath;
  int colorValue;

  Brand({
    this.name = '',
    this.phone = '',
    this.address = '',
    this.email = '',
    this.logoPath,
    this.colorValue = 0xFF0B5D4B,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'address': address,
        'email': email,
        'logoPath': logoPath,
        'colorValue': colorValue,
      };

  factory Brand.fromJson(Map<String, dynamic> j) => Brand(
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        address: j['address'] ?? '',
        email: j['email'] ?? '',
        logoPath: j['logoPath'],
        colorValue: j['colorValue'] ?? 0xFF0B5D4B,
      );
}

class Product {
  String id;
  String name;
  double price;

  /// Price before discount, if the seller gave one.
  double? mrp;
  String description;

  /// Photo shown in the catalog (may be the cleaned-up version).
  String? imagePath;

  /// The seller's untouched photo, kept so "Undo" can restore it.
  String? originalPath;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.mrp,
    this.description = '',
    this.imagePath,
    this.originalPath,
  });

  int get percentOff => mrp == null || mrp! <= price ? 0 : ((mrp! - price) / mrp! * 100).floor();

  bool get hasCleanBackground => imagePath != null && originalPath != null && imagePath != originalPath;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'mrp': mrp,
        'description': description,
        'imagePath': imagePath,
        'originalPath': originalPath,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        name: j['name'] ?? '',
        price: (j['price'] as num?)?.toDouble() ?? 0,
        mrp: (j['mrp'] as num?)?.toDouble(),
        description: j['description'] ?? '',
        imagePath: j['imagePath'],
        originalPath: j['originalPath'],
      );
}

/// Digits with country code, as wa.me needs, or null if this can't be a phone
/// number. A number without + or 00 has to be Indian: anything else would give
/// an order link that reaches nobody.
String? normalizePhone(String input) {
  final hasCode = input.trim().startsWith('+') || input.trim().startsWith('00');
  final digits = input.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '');
  if (!hasCode && digits.length == 10) return '91$digits';
  if (digits.startsWith('91')) {
    final local = digits.substring(2).replaceFirst(RegExp(r'^0+'), '');
    return local.length == 10 ? '91$local' : null;
  }
  return hasCode && digits.length >= 8 && digits.length <= 15 ? digits : null;
}

/// 1299 → ₹1,299 ; 129999 → ₹1,29,999 (Indian lakh grouping).
String formatPrice(double price, {bool rupee = true}) {
  final total = (price * 100).round(); // round first, so 99.999 is 100 and not 99.100
  final whole = total ~/ 100;
  final paise = total % 100;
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
