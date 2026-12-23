import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';

import '../../data/catalog_store.dart';
import 'catalog_fonts.dart';
import 'catalog_pdf.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final store = Get.find<CatalogStore>();
  var template = CatalogTemplate.magazine;

  Future<Uint8List> _build() async =>
      _buildInBackground(store.brand.value, store.products.toList(), template, await loadCatalogFonts(template, store.dir));

  // Decoding photos is slow, so it runs off the UI thread. Static, so the isolate doesn't capture the screen.
  static Future<Uint8List> _buildInBackground(
          Brand brand, List<Product> products, CatalogTemplate template, CatalogFonts? fonts) =>
      Isolate.run(() => buildCatalogPdf(brand: brand, products: products, template: template, fonts: fonts));

  Future<void> _share() async {
    final name = store.brand.value.name.trim().isEmpty ? 'My Shop' : store.brand.value.name.trim();
    await Printing.sharePdf(bytes: await _build(), filename: '${name.replaceAll(RegExp(r'[^\w]+'), '-')}-catalog.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your catalog')),
      body: Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(spacing: 8, children: [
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
