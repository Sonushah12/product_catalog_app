import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/catalog_store.dart';
import '../../routes/app_routes.dart';
import '../../services/ads.dart';
import '../catalog/catalog_screen.dart';
import '../products/products_screen.dart';
import '../settings/settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static final _tab = 0.obs;

  /// 0 Products, 1 Catalog, 2 Settings.
  static void openTab(int index) => _tab.value = index;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    _recoverPhoto();
    if (Get.isRegistered<Ads>()) Get.find<Ads>().start();
  }

  /// Low on memory, Android can close the app while the camera is open. The
  /// photo is handed over on the next start.
  Future<void> _recoverPhoto() async {
    try {
      final file = (await ImagePicker().retrieveLostData()).file;
      if (file == null) return;
      final path = await Get.find<CatalogStore>().importImage(file.path);
      Get.toNamed(AppRoutes.product, arguments: path);
    } catch (e) {
      debugPrint('No photo to recover: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tab = HomeShell._tab.value;
      return PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) HomeShell.openTab(0);
        },
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            // Products stays alive to keep its scroll position. The others are
            // built when opened, so no catalog is made that nobody looks at.
            child: IndexedStack(index: tab, children: [
              ProductsScreen(banner: Get.isRegistered<Ads>() ? const AdBanner() : null),
              if (tab == 1) const CatalogScreen() else const SizedBox(),
              if (tab == 2) const SettingsScreen() else const SizedBox(),
            ]),
          ),
          bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
            const Divider(),
            NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: HomeShell.openTab,
              destinations: [
                NavigationDestination(icon: const Icon(Icons.grid_view_outlined), label: 'products'.tr),
                NavigationDestination(icon: const Icon(Icons.menu_book_outlined), label: 'catalog'.tr),
                NavigationDestination(icon: const Icon(Icons.settings_outlined), label: 'settings'.tr),
              ],
            ),
          ]),
        ),
      );
    });
  }
}
