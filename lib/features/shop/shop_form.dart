import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_theme.dart';
import '../../core/form_check.dart';
import '../../core/photo_picker.dart';
import '../../core/unsaved_guard.dart';
import '../../data/catalog_store.dart';

/// Which shop fields to ask for: onboarding asks in two steps, Settings shows all.
enum ShopFormPart { required, details, all }

class ShopForm extends StatefulWidget {
  const ShopForm({super.key, required this.initial, required this.part, required this.onSaved, this.onSkip});
  final Brand initial;
  final ShopFormPart part;
  final VoidCallback onSaved;
  final VoidCallback? onSkip;

  @override
  State<ShopForm> createState() => _ShopFormState();
}

class _ShopFormState extends State<ShopForm> {
  static const _colours = [
    0xFF0B5D4B, 0xFF1565C0, 0xFF283593, 0xFF212121, //
    0xFFB71C1C, 0xFFAD1457, 0xFFD84315, 0xFF6D4C41,
  ];

  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.initial.name);
  late final phone = TextEditingController(text: widget.initial.phone);
  late final address = TextEditingController(text: widget.initial.address);
  late final email = TextEditingController(text: widget.initial.email);
  late String? logo = widget.initial.logoPath;
  late int colour = widget.initial.colorValue;

  Brand get _brand => Brand(
        name: name.text.trim(),
        phone: phone.text.trim(),
        address: address.text.trim(),
        email: email.text.trim(),
        logoPath: logo,
        colorValue: colour,
      );

  bool get _changed => _brand.toJson().toString() != widget.initial.toJson().toString();

  @override
  void dispose() {
    for (final c in [name, phone, address, email]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _saving = false;

  Future<void> _save() async {
    if (_saving || !checkForm(formKey)) return;
    _saving = true;
    final saved = await trySave(context, () => Get.find<CatalogStore>().saveBrand(_brand));
    _saving = false;
    if (saved && mounted) widget.onSaved();
  }

  Future<void> _pickLogo() async {
    final path = await pickPhoto(context);
    if (path != null && mounted) setState(() => logo = path);
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.part == ShopFormPart.all;
    final form = Column(children: [
      Expanded(
        child: Form(
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          key: formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
              if (widget.part == ShopFormPart.details)
                Center(child: _Cover(name: name.text, logo: logo, colour: Color(colour))),
              if (widget.part != ShopFormPart.details) ..._required(),
              if (widget.part != ShopFormPart.required) ..._details(),
            ]),
          ),
        ),
      ),
      SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          FilledButton(
            onPressed: _save,
            child: Text(switch (widget.part) {
              ShopFormPart.required => 'continue'.tr,
              ShopFormPart.details => 'finish'.tr,
              ShopFormPart.all => 'save'.tr,
            }),
          ),
          if (widget.onSkip != null) TextButton(onPressed: widget.onSkip, child: Text('skip'.tr)),
        ]),
      ),
    ]);
    return all ? UnsavedGuard(changed: () => _changed, save: _save, child: form) : form;
  }

  List<Widget> _required() => [
        TextFormField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: 'shop_name'.tr),
          validator: (v) => (v ?? '').trim().isEmpty ? 'error_shop_name'.tr : null,
        ),
        TextFormField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: 'whatsapp_number'.tr, helperText: 'whatsapp_help'.tr),
          validator: (v) => normalizePhone(v ?? '') == null ? 'error_phone'.tr : null,
        ),
      ];

  List<Widget> _details() => [
        TextFormField(
          controller: address,
          minLines: 1,
          maxLines: 3,
          maxLength: 120,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: 'address'.tr, counterText: ''),
        ),
        TextFormField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: InputDecoration(labelText: 'email'.tr),
          validator: (v) {
            final s = (v ?? '').trim();
            return s.isEmpty || RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s) ? null : 'error_email'.tr;
          },
        ),
        Row(children: [
          if (logo != null) ...[
            Image.file(File(logo!), width: 64, height: 64, fit: BoxFit.contain, cacheWidth: 256,
                errorBuilder: (_, __, ___) => const SizedBox()),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Wrap(children: [
              TextButton.icon(
                onPressed: _pickLogo,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text((logo == null ? 'add_logo' : 'change_logo').tr),
              ),
              if (logo != null)
                TextButton.icon(
                  onPressed: () => setState(() => logo = null),
                  icon: const Icon(Icons.close),
                  label: Text('remove_logo'.tr),
                ),
            ]),
          ),
        ]),
        Text('catalog_colour'.tr, style: Theme.of(context).textTheme.titleMedium),
        Wrap(spacing: 12, runSpacing: 12, children: [
          // A colour picked in an older version stays available.
          for (final c in {widget.initial.colorValue, ..._colours})
            Semantics(
              button: true,
              selected: c == colour,
              label: 'catalog_colour'.tr,
              child: InkWell(
                onTap: () => setState(() => colour = c),
                child: Container(
                  width: 52,
                  height: 52,
                  color: Color(c),
                  child: c == colour ? const Icon(Icons.check, color: Colors.white, size: 28) : null,
                ),
              ),
            ),
        ]),
      ];
}

/// A small picture of the catalog's front page, so each choice shows at once.
class _Cover extends StatelessWidget {
  const _Cover({required this.name, required this.logo, required this.colour});
  final String name;
  final String? logo;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 187, // A4
      child: MediaQuery.withNoTextScaling(
        child: Column(children: [
          Expanded(
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border.all(color: AppTheme.line)),
              child: logo == null
                  ? Icon(Icons.storefront_outlined, size: 44, color: colour)
                  : Image.file(File(logo!), width: 76, height: 76, fit: BoxFit.contain, cacheWidth: 304,
                      errorBuilder: (_, __, ___) => const SizedBox()),
            ),
          ),
          Container(
            width: double.infinity,
            height: 72,
            color: colour,
            padding: const EdgeInsets.all(8),
            alignment: Alignment.centerLeft,
            child: Text(name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.25, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }
}
