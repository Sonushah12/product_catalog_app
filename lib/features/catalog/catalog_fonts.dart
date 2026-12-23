import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'catalog_pdf.dart';

/// Loads the fonts for [template], or null when offline and not yet on disk.
Future<CatalogFonts?> loadCatalogFonts(CatalogTemplate template, Directory dir) async {
  PdfBaseCache.defaultCache = _DiskFontCache(dir);
  final wanted = switch (template) {
    CatalogTemplate.magazine => [
        PdfGoogleFonts.notoSerifBold(),
        PdfGoogleFonts.notoSerifRegular(),
        PdfGoogleFonts.notoSerifBold(),
      ],
    CatalogTemplate.studio => [
        PdfGoogleFonts.playfairDisplayBlackItalic(),
        PdfGoogleFonts.montserratRegular(),
        PdfGoogleFonts.montserratBold(),
      ],
    CatalogTemplate.bold => [
        PdfGoogleFonts.oswaldBold(),
        PdfGoogleFonts.poppinsRegular(),
        PdfGoogleFonts.poppinsSemiBold(),
      ],
    CatalogTemplate.wave => [
        PdfGoogleFonts.oswaldBold(),
        PdfGoogleFonts.workSansRegular(),
        PdfGoogleFonts.poppinsBold(),
      ],
    _ => [
        PdfGoogleFonts.notoSansBold(),
        PdfGoogleFonts.notoSansRegular(),
        PdfGoogleFonts.notoSansBold(),
      ],
  };
  try {
    final f = await Future.wait([...wanted, PdfGoogleFonts.notoSansRegular()])
        .timeout(const Duration(seconds: 15));
    // Offline, `printing` returns Helvetica instead of throwing, and that has no ₹.
    if (f.any((font) => font is! pw.TtfFont)) return null;
    return CatalogFonts(display: f[0], regular: f[1], bold: f[2], fallback: f[3]);
  } catch (_) {
    return null;
  }
}

/// `printing` only caches in memory, so without this every launch needs internet.
class _DiskFontCache extends PdfBaseCache {
  const _DiskFontCache(this.dir);
  final Directory dir;

  File _file(String key) => File('${dir.path}/font_${key.replaceAll(RegExp(r'[^\w-]'), '_')}.ttf');

  @override
  Future<void> add(String key, Uint8List bytes) async {
    // Unique temp name: the same font can be requested twice at once.
    final tmp = File('${_file(key).path}.${identityHashCode(bytes)}.tmp');
    await tmp.writeAsBytes(bytes);
    await tmp.rename(_file(key).path);
  }

  @override
  Future<Uint8List?> get(String key) async => await contains(key) ? _file(key).readAsBytes() : null;

  @override
  Future<bool> contains(String key) => _file(key).exists();

  @override
  Future<void> remove(String key) async {
    if (await contains(key)) await _file(key).delete();
  }

  @override
  Future<void> clear() async {}
}
