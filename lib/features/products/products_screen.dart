import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_theme.dart';
import '../../data/catalog_store.dart';
import '../../routes/app_routes.dart';

/// The shop shelf: every product as a photo with its name and price.
class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key, this.banner});

  /// An ad. Sits at the top, away from every button.
  final Widget? banner;

  static const _name = TextStyle(fontSize: 16, height: 1.3);
  static const _price = TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w700);
  static const _gap = 14.0;

  void _add() => Get.toNamed(AppRoutes.product);

  @override
  Widget build(BuildContext context) {
    final store = Get.find<CatalogStore>();
    return Obx(() {
      final products = store.products;
      final shop = store.brand.value.name;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Text(shop.isEmpty ? 'my_shop'.tr : shop,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.headlineSmall),
        ),
        if (banner != null && products.isNotEmpty) banner!,
        Expanded(child: products.isEmpty ? _empty(context) : _grid(context, products)),
        if (products.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: Text('add_product'.tr)),
          ),
      ]);
    });
  }

  Widget _empty(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('empty_products'.tr, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text('empty_products_hint'.tr),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text('add_first_photo'.tr),
            ),
          ]),
        ),
      );

  Widget _grid(BuildContext context, List<Product> products) => LayoutBuilder(builder: (context, box) {
        final width = (box.maxWidth - 32 - _gap) / 2;
        final text = MediaQuery.textScalerOf(context);
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: _gap,
            mainAxisSpacing: 18,
            mainAxisExtent: width + 10 + (text.scale(16) * 2 + text.scale(17)) * 1.3,
          ),
          itemCount: products.length,
          itemBuilder: (_, i) {
            final p = products[i];
            return InkWell(
              onTap: () => Get.toNamed(AppRoutes.product, arguments: p),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox.square(dimension: width, child: ProductPhoto(path: p.imagePath, cutout: p.hasCleanBackground)),
                const SizedBox(height: 6),
                Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: _name),
                Text(formatPrice(p.price), maxLines: 1, overflow: TextOverflow.ellipsis, style: _price),
              ]),
            );
          },
        );
      });
}

/// A product's photo filling its box, or a quiet placeholder if there is none.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({super.key, required this.path, this.cutout = false});
  final String? path;

  /// Cleaned photos are trimmed to the product, so cropping would cut it off.
  final bool cutout;

  @override
  Widget build(BuildContext context) {
    const none = Center(child: Icon(Icons.image_outlined, size: 32, color: Color(0xFFA5A5A0)));
    return ColoredBox(
      color: AppTheme.blank,
      child: path == null
          ? none
          : LayoutBuilder(
              builder: (context, box) => Padding(
                padding: EdgeInsets.all(cutout ? box.maxWidth * .08 : 0),
                child: SizedBox.expand(
                  child: Image.file(
                    File(path!),
                    fit: cutout ? BoxFit.contain : BoxFit.cover,
                    // Decoded near the drawn size to keep scrolling smooth. The
                    // extra third keeps 4:3 landscape photos sharp when cropped.
                    cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context) * 4 / 3).round(),
                    errorBuilder: (_, __, ___) => none,
                  ),
                ),
              ),
            ),
    );
  }
}
