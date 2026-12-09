import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/catalog_store.dart';
import '../../routes/app_routes.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Get.find<CatalogStore>();
    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(store.brand.value.name.isEmpty ? 'My Products' : store.brand.value.name)),
        actions: [
          TextButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.brand),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Brand'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add product',
        onPressed: () => Get.toNamed(AppRoutes.product),
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
      body: Obx(() {
        if (store.products.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No products yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                SizedBox(height: 8),
                Text('Tap + to add your first product', textAlign: TextAlign.center),
              ]),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          itemCount: store.products.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final p = store.products[i];
            return Dismissible(
              key: ValueKey(p.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                color: Colors.red.shade400,
                child: const Icon(Icons.delete_outline, color: Colors.white),
              ),
              confirmDismiss: (_) => Get.dialog<bool>(AlertDialog(
                title: Text('Delete "${p.name}"?'),
                actions: [
                  TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
                  TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete')),
                ],
              )),
              onDismissed: (_) {
                store.products.remove(p);
                store.save();
              },
              child: Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(8),
                  leading: PhotoThumb(path: p.imagePath, size: 56),
                  title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(formatPrice(p.price)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(AppRoutes.product, arguments: p),
                ),
              ),
            );
          },
        );
      }),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Obx(() => FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: store.products.isEmpty ? null : () => Get.toNamed(AppRoutes.catalog),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text('Make catalog (${store.products.length})'),
              )),
        ),
      ),
    );
  }
}

/// Square photo thumbnail with a placeholder when there is no photo.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({super.key, required this.path, required this.size});
  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image_outlined, color: Colors.grey),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: path == null
          ? placeholder
          : Image.file(File(path!), width: size, height: size, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder),
    );
  }
}
