import 'package:get/get.dart';

import '../features/brand/brand_screen.dart';
import '../features/catalog/catalog_screen.dart';
import '../features/product_edit/product_edit_screen.dart';
import '../features/products/products_screen.dart';
import 'app_routes.dart';

abstract class AppPages {
  static final List<GetPage> pages = [
    GetPage(name: AppRoutes.home, page: () => const ProductsScreen()),
    GetPage(name: AppRoutes.brand, page: () => const BrandScreen()),
    GetPage(name: AppRoutes.product, page: () => const ProductEditScreen()),
    GetPage(name: AppRoutes.catalog, page: () => const CatalogScreen()),
  ];
}
