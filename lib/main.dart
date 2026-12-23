import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import 'core/constants/app_theme.dart';
import 'core/translations.dart';
import 'data/catalog_store.dart';
import 'features/catalog/catalog_builder.dart';
import 'features/splash/splash_overlay.dart';
import 'routes/app_pages.dart';
import 'services/ads.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final store = CatalogStore(await getApplicationDocumentsDirectory());
  await store.load();
  Get.put(store, permanent: true);
  Get.put(CatalogBuilder(store), permanent: true);
  Get.put(Ads(), permanent: true); // starts when the products screen opens

  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Fonts'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  runApp(const CatalogApp());
}

class CatalogApp extends StatelessWidget {
  const CatalogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Catalog Maker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (_, child) => SplashOverlay(child: child!),
      translations: AppTranslations(),
      locale: localeFor(Get.find<CatalogStore>().language.value),
      fallbackLocale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      initialRoute: firstRoute(Get.find<CatalogStore>()),
      getPages: AppPages.pages,
    );
  }
}
