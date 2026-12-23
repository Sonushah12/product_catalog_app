import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'models.dart';

export 'models.dart';

/// Holds the brand and products and saves them to [dir] as catalog.json,
/// with product photos copied into the same folder.
class CatalogStore extends GetxService {
  CatalogStore(this.dir);

  final Directory dir;
  final brand = Brand().obs;
  final products = <Product>[].obs;

  File get _file => File('${dir.path}/catalog.json');

  Future<void> load() async {
    try {
      final j = jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
      brand.value = Brand.fromJson(j['brand'] ?? {});
      products.assignAll([for (final p in j['products'] ?? []) Product.fromJson(p)]);
    } catch (e) {
      // Missing on first launch, or corrupt: start empty rather than crash.
      debugPrint('catalog.json not loaded: $e');
      // Keep an unreadable file, or the next save would overwrite it for good.
      if (_file.existsSync()) _file.renameSync('${_file.path}.bad');
      brand.value = Brand();
      products.clear();
    }
  }

  Future<void> save() async {
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode({
      'brand': brand.value.toJson(),
      'products': [for (final p in products) p.toJson()],
    }));
    await tmp.rename(_file.path); // atomic replace, so a crash mid-write can't wipe the catalog
  }

  /// Copies a picked photo into app storage (picker temp files can vanish).
  Future<String> importImage(String srcPath) async {
    final ext = srcPath.contains('.') ? srcPath.substring(srcPath.lastIndexOf('.')) : '.jpg';
    final dest = '${dir.path}/img_${DateTime.now().microsecondsSinceEpoch}$ext';
    await File(srcPath).copy(dest);
    return dest;
  }
}
