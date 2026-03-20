import 'package:get/get.dart';

import '../../features/home/controller/home_controller.dart';
import '../../features/home/view/home_screen.dart';
import '../../features/result/view/result_screen.dart';
import 'app_routes.dart';
import 'app_routes.dart';

/// Registers all GetX pages (routes + their bindings/controllers).
/// Using GetPage ensures controllers are created and disposed automatically.
abstract class AppPages {
  static final List<GetPage> pages = [
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut<HomeController>(() => HomeController());
      }),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: AppRoutes.result,
      page: () => const ResultScreen(),
      transition: Transition.rightToLeftWithFade,
    ),
  ];
}