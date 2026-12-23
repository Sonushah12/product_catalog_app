import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';

import 'models.dart';

export 'models.dart';

/// Owns everything the app remembers. It all stays on this phone: records in
/// Hive boxes and photos as files, both inside [dir].
class CatalogStore extends GetxService {
  CatalogStore(this.dir, {this.inMemory = false});

  final Directory dir;

  /// Tests only: widget tests can't wait for real files.
  final bool inMemory;

  final brand = Brand().obs;
  final products = <Product>[].obs;

  /// 'en', 'hi', or empty until the person has chosen.
  final language = ''.obs;

  /// Rises on every change that alters the catalog, so old PDFs can be dropped.
  final revision = 0.obs;

  late Box _settings, _shop, _products;

  bool get onboarded => _settings.get('onboarded', defaultValue: false);
  set onboarded(bool v) => _settings.put('onboarded', v);

  int get shareCount => _settings.get('shareCount', defaultValue: 0);
  set shareCount(int v) => _settings.put('shareCount', v);

  String get lastTemplate => _settings.get('lastTemplate', defaultValue: '');
  set lastTemplate(String v) => _settings.put('lastTemplate', v);

  Future<Box> _open(String name) => Hive.openBox(name, bytes: inMemory ? Uint8List(0) : null);

  Future<void> load() async {
    if (!inMemory) Hive.init(dir.path);
    _settings = await _open('settings');
    _shop = await _open('shop');
    _products = await _open('products');
    if (!inMemory) await _migrate();

    language.value = _settings.get('language', defaultValue: '');
    brand.value = Brand.fromJson(_withPaths(_shop.get('brand') ?? {}));
    products.assignAll([for (final r in _products.values) Product.fromJson(_withPaths(r))]);
    _sort();
    if (!inMemory) await _removeStrayPhotos();
  }

  Future<void> setLanguage(String code) {
    language.value = code;
    return _settings.put('language', code);
  }

  Future<void> saveBrand(Brand b) async {
    await _shop.put('brand', _withNames(b.toJson()));
    brand.value = b;
    revision.value++;
  }

  /// Adds [p], or replaces the product with the same id. Like every save here,
  /// it reaches the phone's storage first, so a failure leaves nothing changed.
  Future<void> saveProduct(Product p) async {
    await _products.put(p.id, _withNames(p.toJson()));
    products
      ..removeWhere((old) => old.id == p.id)
      ..add(p);
    _sort();
    revision.value++;
  }

  /// Leaves the photo files, so the product can be saved again to undo this.
  Future<void> deleteProduct(Product p) async {
    await _products.delete(p.id);
    products.removeWhere((old) => old.id == p.id);
    revision.value++;
  }

  void removePhotos(Product p) {
    for (final path in {p.imagePath, p.originalPath}.nonNulls) {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    }
  }

  /// Copies a picked photo into app storage (picker temp files can vanish).
  Future<String> importImage(String srcPath) async {
    final name = srcPath.split(RegExp(r'[/\\]')).last;
    final ext = name.contains('.') ? name.substring(name.lastIndexOf('.')) : '.jpg';
    final dest = '${dir.path}/img_${DateTime.now().microsecondsSinceEpoch}$ext';
    await File(srcPath).copy(dest);
    return dest;
  }

  /// IDs are creation times, so this is the order products were added.
  void _sort() => products.sort((a, b) => a.id.compareTo(b.id));

  // Hive holds photo file names; the app folder's full path can change.
  static const _photoKeys = ['logoPath', 'imagePath', 'originalPath'];

  Map<String, dynamic> _withNames(Map<String, dynamic> j) => {
        for (final e in j.entries)
          e.key: _photoKeys.contains(e.key) ? (e.value as String?)?.split(RegExp(r'[/\\]')).last : e.value,
      };

  Map<String, dynamic> _withPaths(Map j) => {
        for (final e in j.entries)
          e.key as String: _photoKeys.contains(e.key) && e.value != null ? '${dir.path}/${e.value}' : e.value,
      };

  /// Brings over the catalog.json used before Hive. The old file is only
  /// renamed once every record is safely stored, so a failure retries next time.
  Future<void> _migrate() async {
    final old = File('${dir.path}/catalog.json');
    if (!await old.exists()) return;
    final Brand oldBrand;
    final List<Product> oldProducts;
    try {
      final j = jsonDecode(await old.readAsString()) as Map<String, dynamic>;
      oldBrand = Brand.fromJson(j['brand'] ?? {});
      oldProducts = [for (final p in j['products'] ?? []) Product.fromJson(p)];
    } catch (e) {
      debugPrint('catalog.json unreadable: $e');
      await old.rename('${old.path}.bad');
      return;
    }
    try {
      // On a retry, what was typed since the failure wins over the old file.
      if (!_shop.containsKey('brand')) await _shop.put('brand', _withNames(oldBrand.toJson()));
      await _products.putAll({
        for (final p in oldProducts)
          if (!_products.containsKey(p.id)) p.id: _withNames(p.toJson()),
      });
      await _shop.flush();
      await _products.flush();
      if (oldProducts.every((p) => _products.containsKey(p.id))) await old.rename('${old.path}.migrated');
    } catch (e) {
      debugPrint('Moving catalog.json failed, will retry: $e');
    }
  }

  /// Photos left behind by cancelled edits or an app closed before Undo ended.
  Future<void> _removeStrayPhotos() async {
    // An old catalog that could not be brought over still needs its photos.
    for (final old in ['catalog.json', 'catalog.json.bad']) {
      if (await File('${dir.path}/$old').exists()) return;
    }
    final used = {
      brand.value.logoPath,
      for (final p in products) ...[p.imagePath, p.originalPath],
    }.nonNulls.map((p) => p.split(RegExp(r'[/\\]')).last).toSet();
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    await for (final f in dir.list()) {
      if (f is! File) continue;
      final name = f.path.split(RegExp(r'[/\\]')).last;
      if (name.startsWith('font_')) await f.delete(); // downloaded by versions before fonts were built in
      if (!name.startsWith('img_') && !name.startsWith('clean_') || used.contains(name)) continue;
      if ((await f.lastModified()).isBefore(cutoff)) await f.delete();
    }
  }
}
