import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/catalog_store.dart';
import 'catalog_pdf.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final store = Get.find<CatalogStore>();
  var template = CatalogTemplate.grid;
  late final Future<List<pw.Font>?> fonts = _loadFonts();

  /// Noto Sans has the ₹ glyph. Downloaded once, then cached by `printing`.
  static Future<List<pw.Font>?> _loadFonts() async {
    try {
      return await Future.wait([PdfGoogleFonts.notoSansRegular(), PdfGoogleFonts.notoSansBold()])
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      return null; // offline: catalog falls back to "Rs."
    }
  }

  Future<Uint8List> _build() async {
    final f = await fonts;
    return buildCatalogPdf(
      brand: store.brand.value,
      products: store.products.toList(),
      template: template,
      font: f?[0],
      boldFont: f?[1],
    );
  }

  Future<void> _share() async {
    final name = store.brand.value.name.trim().isEmpty ? 'My Shop' : store.brand.value.name.trim();
    await Printing.sharePdf(bytes: await _build(), filename: '${name.replaceAll(RegExp(r'[^\w]+'), '-')}-catalog.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your catalog')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(spacing: 8, children: [
            for (final t in CatalogTemplate.values)
              ChoiceChip(
                label: Text(templateLabels[t]!),
                selected: t == template,
                onSelected: (_) => setState(() => template = t),
              ),
          ]),
        ),
        Expanded(
          child: PdfPreview(
            key: ValueKey(template), // rebuild the preview when the template changes
            build: (_) => _build(),
            useActions: false,
            canDebug: false,
          ),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
            label: const Text('Share on WhatsApp'),
          ),
        ),
      ),
    );
  }
}
