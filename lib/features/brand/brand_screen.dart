import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/catalog_store.dart';
import '../products/products_screen.dart';

const brandColors = [
  0xFF6C63FF, 0xFFB71C1C, 0xFFAD1457, 0xFFE65100,
  0xFF2E7D32, 0xFF00695C, 0xFF1565C0, 0xFF212121,
];

class BrandScreen extends StatefulWidget {
  const BrandScreen({super.key});

  @override
  State<BrandScreen> createState() => _BrandScreenState();
}

class _BrandScreenState extends State<BrandScreen> {
  final store = Get.find<CatalogStore>();
  late final name = TextEditingController(text: store.brand.value.name);
  late final phone = TextEditingController(text: store.brand.value.phone);
  late String? logo = store.brand.value.logoPath;
  late int color = store.brand.value.colorValue;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (x == null) return;
    final path = await store.importImage(x.path);
    if (mounted) setState(() => logo = path);
  }

  Future<void> _save() async {
    await store.saveBrand(Brand(name: name.text.trim(), phone: phone.text.trim(), logoPath: logo, colorValue: color));
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your brand')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Shop name'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'WhatsApp number', hintText: '98765 43210'),
        ),
        const SizedBox(height: 24),
        const Text('Logo', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: [
          SizedBox.square(dimension: 80, child: ProductPhoto(path: logo)),
          const SizedBox(width: 16),
          Expanded(child: OutlinedButton(onPressed: _pickLogo, child: Text(logo == null ? 'Choose logo' : 'Change logo'))),
          if (logo != null)
            IconButton(
              tooltip: 'Remove logo',
              onPressed: () => setState(() => logo = null),
              icon: const Icon(Icons.close),
            ),
        ]),
        const SizedBox(height: 24),
        const Text('Brand colour', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final c in brandColors)
            Semantics(
              label: 'Colour ${brandColors.indexOf(c) + 1}',
              selected: c == color,
              button: true,
              child: GestureDetector(
                onTap: () => setState(() => color = c),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(c),
                  child: c == color ? const Icon(Icons.check, color: Colors.white) : null,
                ),
              ),
            ),
        ]),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _save,
            child: const Text('Save'),
          ),
        ),
      ),
    );
  }
}
