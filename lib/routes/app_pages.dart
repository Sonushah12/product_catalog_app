import 'package:get/get.dart';

import '../data/catalog_store.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/product_edit/product_edit_screen.dart';
import '../features/shell/home_shell.dart';
import 'app_routes.dart';

String firstRoute(CatalogStore store) => store.onboarded ? AppRoutes.home : AppRoutes.onboarding;

abstract class AppPages {
  static final List<GetPage> pages = [
    GetPage(name: AppRoutes.home, page: () => const HomeShell()),
    GetPage(name: AppRoutes.onboarding, page: () => const OnboardingScreen()),
    GetPage(name: AppRoutes.product, page: () => const ProductEditScreen()),
  ];
}
