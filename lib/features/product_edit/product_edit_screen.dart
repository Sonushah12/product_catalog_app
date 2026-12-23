import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/catalog_store.dart';
import '../../services/background_remover.dart';

/// Add a product (no argument) or edit one (argument: the [Product]).
class ProductEditScreen extends StatefulWidget {
  const ProductEditScreen({super.key});

  @override
  State<ProductEditScreen> createState() => _ProductEditScreenState();
}

class _ProductEditScreenState extends State<ProductEditScreen> {
  final store = Get.find<CatalogStore>();
  final existing = Get.arguments as Product?;
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: existing?.name);
  late final price = TextEditingController(text: _plain(existing?.price));
  late final mrp = TextEditingController(text: _plain(existing?.mrp));
  late final desc = TextEditingController(text: existing?.description);
  late String? image = existing?.imagePath;
  late String? original = existing?.originalPath;
  bool cleaning = false;

  static String _plain(double? v) => v == null ? '' : v.toStringAsFixed(v % 1 == 0 ? 0 : 2);

  static double? _amount(String? s) => double.tryParse((s ?? '').trim().replaceAll(',', ''));

  bool get isCleaned => image != null && original != null && image != original;

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    mrp.dispose();
    desc.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    Get.back(); // close the source sheet
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 90);
    if (x == null) return;
    final path = await store.importImage(x.path);
    if (mounted) setState(() => image = original = path);
  }

  void _choosePhoto() => Get.bottomSheet(
        SafeArea(
          child: Wrap(children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () => _pick(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => _pick(ImageSource.gallery),
            ),
          ]),
        ),
        backgroundColor: Colors.white,
      );

  Future<void> _clean() async {
    setState(() => cleaning = true);
    try {
      final path = await removeBackground(original ?? image!, store.dir);
      if (mounted) setState(() => image = path);
    } catch (e) {
      debugPrint('removeBackground failed: $e');
      // Our own Exceptions carry a seller-friendly message; platform errors don't.
      final msg = e is Exception && e.toString().startsWith('Exception: ')
          ? e.toString().substring('Exception: '.length)
          : 'Could not clean this photo. Try another photo.';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => cleaning = false);
    }
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    final p = existing ?? Product(id: DateTime.now().microsecondsSinceEpoch.toString(), name: '', price: 0);
    p
      ..name = name.text.trim()
      ..price = _amount(price.text)!
      ..mrp = _amount(mrp.text)
      ..description = desc.text.trim()
      ..imagePath = image
      ..originalPath = original;
    if (existing == null) {
      store.products.add(p);
    } else {
      store.products.refresh();
    }
    await store.save();
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(existing == null ? 'Add product' : 'Edit product')),
      body: Form(
        key: formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          GestureDetector(
            onTap: cleaning ? null : _choosePhoto,
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: isCleaned ? Colors.white : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(fit: StackFit.expand, children: [
                  if (image == null)
                    const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.add_a_photo_outlined, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('Tap to add photo'),
                    ])
                  else
                    Image.file(File(image!), fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(child: Text('Photo missing'))),
                  if (cleaning)
                    const ColoredBox(
                      color: Colors.black38,
                      child: Center(child: CircularProgressIndicator(color: Colors.white)),
                    ),
                ]),
              ),
            ),
          ),
          if (image != null) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: cleaning || isCleaned ? null : _clean,
                  icon: const Icon(Icons.auto_fix_high_outlined),
                  label: Text(isCleaned ? 'Background cleaned' : 'Clean background'),
                ),
              ),
              if (isCleaned) ...[
                const SizedBox(width: 12),
                TextButton(onPressed: () => setState(() => image = original), child: const Text('Undo')),
              ],
            ]),
          ],
          const SizedBox(height: 20),
          TextFormField(
            controller: name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Product name'),
            validator: (v) => v == null || v.trim().isEmpty ? 'Enter a name' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Price', prefixText: '₹ '),
            validator: (v) {
              final n = _amount(v);
              return n == null || !n.isFinite || n < 0 ? 'Enter a price, like 899' : null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: mrp,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: 'MRP (optional)', prefixText: '₹ ', helperText: 'Shows a discount in the catalog'),
            validator: (v) {
              if ((v ?? '').trim().isEmpty) return null;
              final n = _amount(v), p = _amount(price.text);
              if (n == null || !n.isFinite) return 'Enter a price, like 1299';
              return p != null && n <= p ? 'MRP must be more than the price' : null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: desc,
            maxLines: 3,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Description (optional)', hintText: 'Pure silk, free size'),
          ),
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: cleaning ? null : _save,
            child: const Text('Save product'),
          ),
        ),
      ),
    );
  }
}
