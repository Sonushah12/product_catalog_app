import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';

import '../../core/translations.dart';
import '../../data/catalog_store.dart';
import '../../services/ads.dart';
import '../shop/shop_form.dart';

/// Kept equal to pubspec.yaml by a test.
const appVersion = '1.0.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Get.find<CatalogStore>();
    final titles = Theme.of(context).textTheme;

    Widget row(IconData icon, String label, VoidCallback onTap, {String? value}) => ListTile(
          minTileHeight: 68,
          leading: Icon(icon),
          title: Text(label, style: titles.titleMedium),
          subtitle: value == null ? null : Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: onTap,
        );

    return ListView(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Text('settings'.tr, style: titles.headlineSmall),
      ),
      Obx(() => row(Icons.storefront_outlined, 'shop_profile'.tr, () => Get.to(() => const _ShopProfile()),
          value: store.brand.value.name)),
      const Divider(),
      Obx(() => row(Icons.translate, 'language'.tr, () => _chooseLanguage(context, store),
          value: languages.firstWhere((l) => l.$1 == store.language.value, orElse: () => languages.first).$2)),
      const Divider(),
      row(Icons.star_outline, 'rate_app'.tr, () => _rate(context)),
      const Divider(),
      row(Icons.lock_outline, 'privacy'.tr, () => Get.to(() => const _Privacy())),
      const Divider(),
      row(Icons.info_outline, 'version'.trParams({'version': appVersion}),
          () => showLicensePage(context: context, applicationName: 'Catalog Maker', applicationVersion: appVersion)),
    ]);
  }

  Future<void> _rate(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await InAppReview.instance.openStoreListing();
    } catch (e) {
      debugPrint('openStoreListing failed: $e');
      messenger.showSnackBar(SnackBar(content: Text('store_failed'.tr)));
    }
  }

  Future<void> _chooseLanguage(BuildContext context, CatalogStore store) async {
    final code = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (code, label) in languages)
            ListTile(
              minTileHeight: 64,
              title: Text(label, style: Theme.of(context).textTheme.titleMedium),
              trailing: code == store.language.value ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, code),
            ),
        ]),
      ),
    );
    if (code == null) return;
    await store.setLanguage(code);
    showLanguage(code);
  }
}

class _ShopProfile extends StatelessWidget {
  const _ShopProfile();

  @override
  Widget build(BuildContext context) {
    final store = Get.find<CatalogStore>();
    return Scaffold(
      appBar: AppBar(title: Text('shop_profile'.tr)),
      body: ShopForm(
        initial: store.brand.value,
        part: ShopFormPart.all,
        onSaved: (brand) async {
          final messenger = ScaffoldMessenger.of(context);
          Navigator.pop(context);
          await store.saveBrand(brand);
          messenger.showSnackBar(SnackBar(content: Text('saved'.tr), duration: const Duration(seconds: 2)));
        },
      ),
    );
  }
}

class _Privacy extends StatelessWidget {
  const _Privacy();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('privacy'.tr)),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
            Text('privacy_text'.tr, style: Theme.of(context).textTheme.bodyLarge),
            if (Get.isRegistered<Ads>())
              FutureBuilder(
                future: Get.find<Ads>().hasChoices,
                builder: (_, needed) => needed.data == true
                    ? TextButton(onPressed: Get.find<Ads>().showChoices, child: Text('ad_choices'.tr))
                    : const SizedBox(),
              ),
          ]),
        ),
      );
}
