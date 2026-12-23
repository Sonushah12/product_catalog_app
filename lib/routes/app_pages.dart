import 'package:get/get.dart';

import '../features/brand/brand_screen.dart';
import '../features/product_edit/product_edit_screen.dart';
import '../features/shell/home_shell.dart';
import 'app_routes.dart';

abstract class AppPages {
  static final List<GetPage> pages = [
    GetPage(name: AppRoutes.home, page: () => const HomeShell()),
    GetPage(name: AppRoutes.brand, page: () => const BrandScreen()),
    GetPage(name: AppRoutes.product, page: () => const ProductEditScreen()),
  ];
}
