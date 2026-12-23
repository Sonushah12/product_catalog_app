import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_theme.dart';
import '../../core/form_check.dart';
import '../../core/photo_picker.dart';
import '../../core/unsaved_guard.dart';
import '../../data/catalog_store.dart';
import '../../services/background_remover.dart';

/// Add a product (no argument, or the path of a photo already taken) or edit
/// one (argument: the [Product]).
class ProductEditScreen extends StatefulWidget {
  const ProductEditScreen({super.key});

  @override
  State<ProductEditScreen> createState() => _ProductEditScreenState();
}

class _ProductEditScreenState extends State<ProductEditScreen> {
  final store = Get.find<CatalogStore>();
  final Product? existing = Get.arguments is Product ? Get.arguments : null;
  final String? takenPhoto = Get.arguments is String ? Get.arguments : null;
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: existing?.name);
  late final price = TextEditingController(text: _plain(existing?.price));
  late final mrp = TextEditingController(text: _plain(existing?.mrp));
  late final desc = TextEditingController(text: existing?.description);
  late String? image = existing?.imagePath ?? takenPhoto;
  late String? original = existing?.originalPath ?? takenPhoto;
  late bool moreDetails = mrp.text.isNotEmpty || desc.text.isNotEmpty;
  late final before = _entered;
  bool cleaning = false;
  bool leaving = false;

  static String _plain(double? v) => v == null ? '' : v.toStringAsFixed(v % 1 == 0 ? 0 : 2);

  static double? _amount(String? s) => double.tryParse((s ?? '').trim().replaceAll(',', ''));

  (String, String, String, String, String?) get _entered => (name.text, price.text, mrp.text, desc.text, image);

  bool get isCleaned => image != null && original != null && image != original;

  @override
  void initState() {
    super.initState();
    before; // remember what was there on opening
    if (existing == null && takenPhoto == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _choosePhoto(first: true));
    }
  }

  @override
  void dispose() {
    for (final c in [name, price, mrp, desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _choosePhoto({bool first = false}) async {
    final path = await pickPhoto(context, noPhoto: first);
    if (path != null && mounted) setState(() => image = original = path);
  }

  Future<void> _clean() async {
    setState(() => cleaning = true);
    try {
      final path = await removeBackground(original ?? image!, store.dir);
      if (mounted) setState(() => image = path);
    } catch (e) {
      debugPrint('removeBackground failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text((e is CleanError ? e.message : 'clean_failed').tr)));
      }
    } finally {
      if (mounted) setState(() => cleaning = false);
    }
  }

  Future<void> _save() async {
    if (leaving || cleaning || !checkForm(formKey)) return;
    leaving = true; // a second tap must not add it twice
    final saved = await trySave(
        context,
        () => store.saveProduct(Product(
              id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
              name: name.text.trim(),
              price: _amount(price.text)!,
              mrp: _amount(mrp.text),
              description: desc.text.trim(),
              imagePath: image,
              originalPath: original,
            )));
    leaving = saved;
    if (saved && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (leaving) return;
    leaving = true;
    final p = existing!;
    final messenger = ScaffoldMessenger.of(context);
    leaving = await trySave(context, () => store.deleteProduct(p));
    if (!leaving) return;
    if (mounted) Navigator.pop(context);
    messenger.hideCurrentSnackBar();
    final closed = await messenger
        .showSnackBar(SnackBar(
          content: Text('deleted'.trParams({'name': p.name}), maxLines: 2, overflow: TextOverflow.ellipsis),
          duration: const Duration(seconds: 5),
          persist: false,
          action: SnackBarAction(label: 'undo'.tr, onPressed: () => store.saveProduct(p)),
        ))
        .closed;
    if (closed != SnackBarClosedReason.action) store.removePhotos(p);
  }

  @override
  Widget build(BuildContext context) {
    return UnsavedGuard(
      changed: () => _entered != before,
      save: _save,
      child: Scaffold(
        appBar: AppBar(title: Text((existing == null ? 'add_product' : 'edit_product').tr)),
        body: Form(
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          key: formKey,
          // Not a ListView: that drops off-screen fields, and they'd go unchecked.
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _photo(),
                const SizedBox(height: 24),
                TextFormField(
                  controller: name,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: 'product_name'.tr),
                  validator: (v) => v == null || v.trim().isEmpty ? 'error_name'.tr : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: 'price'.tr, prefixText: '₹ '),
                  validator: (v) {
                    final n = _amount(v);
                    return n == null || !n.isFinite || n < 0 ? 'error_price'.tr : null;
                  },
                ),
                const SizedBox(height: 16),
                if (moreDetails)
                  ..._details()
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() => moreDetails = true),
                      icon: const Icon(Icons.expand_more),
                      label: Text('more_details'.tr),
                    ),
                  ),
                if (existing != null) ...[
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                    onPressed: cleaning ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: Text('delete_product'.tr),
                  ),
                ],
              ])),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: cleaning ? null : _save, child: Text('save'.tr)),
        ),
      ),
    );
  }

  Widget _photo() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          onTap: cleaning ? null : _choosePhoto,
          child: AspectRatio(
            aspectRatio: image == null ? 1.6 : 1,
            child: ColoredBox(
              color: AppTheme.blank,
              child: Stack(fit: StackFit.expand, children: [
                if (image == null)
                  Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.add_a_photo_outlined, size: 40, color: AppTheme.grey),
                      const SizedBox(height: 8),
                      Text('add_photo'.tr),
                    ]),
                  )
                else
                  Image.file(File(image!),
                      fit: BoxFit.contain, errorBuilder: (_, __, ___) => Center(child: Text('photo_missing'.tr))),
                if (cleaning)
                  ColoredBox(
                    color: const Color(0xCCFFFFFF),
                    child: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text('cleaning'.tr),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        if (image != null) ...[
          const SizedBox(height: 4),
          Wrap(alignment: WrapAlignment.spaceBetween, children: [
            TextButton.icon(
              onPressed: cleaning ? null : _choosePhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text('change_photo'.tr),
            ),
            if (isCleaned)
              TextButton.icon(
                onPressed: () => setState(() => image = original),
                icon: const Icon(Icons.undo),
                label: Text('undo_clean'.tr),
              )
            else
              TextButton.icon(
                onPressed: cleaning ? null : _clean,
                icon: const Icon(Icons.auto_fix_high_outlined),
                label: Text('clean_background'.tr),
              ),
          ]),
        ],
      ]);

  List<Widget> _details() => [
        TextFormField(
          controller: mrp,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'mrp'.tr, prefixText: '₹ ', helperText: 'mrp_help'.tr),
          validator: (v) {
            if ((v ?? '').trim().isEmpty) return null;
            final n = _amount(v), p = _amount(price.text);
            if (n == null || !n.isFinite) return 'error_price'.tr;
            return p != null && n <= p ? 'error_mrp'.tr : null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: desc,
          maxLines: 3,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: 'description'.tr, hintText: 'description_hint'.tr),
        ),
      ];
}
