import 'dart:isolate';
import 'dart:typed_data';

import 'package:get/get.dart';

import '../../data/catalog_store.dart';
import 'catalog_fonts.dart';
import 'catalog_pdf.dart';
import 'hindi_text.dart';

/// Builds catalogs, and keeps the last few so going back to a design is instant.
class CatalogBuilder extends GetxService {
  CatalogBuilder(this.store, {Future<Uint8List> Function(CatalogTemplate)? make}) {
    this.make = make ?? _make;
  }

  final CatalogStore store;
  late final Future<Uint8List> Function(CatalogTemplate) make;

  static const _keep = 3;
  final _pdfs = <CatalogTemplate, Future<Uint8List>>{}; // oldest use first
  Future<HindiWords>? _hindi;
  int _revision = -1;

  Future<Uint8List> pdf(CatalogTemplate template) {
    if (_revision != store.revision.value) {
      _revision = store.revision.value;
      _pdfs.clear();
      _hindi = null;
    }
    final pdf = _pdfs.remove(template) ?? make(template);
    _pdfs[template] = pdf;
    if (_pdfs.length > _keep) _pdfs.remove(_pdfs.keys.first);
    pdf.catchError((_) {
      if (identical(_pdfs[template], pdf)) _pdfs.remove(template);
      _hindi = null;
      return Uint8List(0);
    });
    return pdf;
  }

  Future<Uint8List> _make(CatalogTemplate template) async {
    final brand = store.brand.value;
    final products = store.products.toList();
    final hindi = await (_hindi ??= hindiFor(brand, products));
    return _inBackground(brand, products, template, await loadCatalogFonts(template), hindi);
  }

  // Decoding photos is slow, so it runs off the UI thread. Static, so the
  // isolate isn't sent this whole object.
  static Future<Uint8List> _inBackground(
          Brand brand, List<Product> products, CatalogTemplate template, CatalogFonts fonts, HindiWords hindi) =>
      Isolate.run(
          () => buildCatalogPdf(brand: brand, products: products, template: template, fonts: fonts, hindi: hindi));
}
