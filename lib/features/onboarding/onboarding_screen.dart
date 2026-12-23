import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/translations.dart';
import '../../data/catalog_store.dart';
import '../../routes/app_routes.dart';
import '../shop/shop_form.dart';

/// First open: language, then the shop, then optional details. Every step is
/// saved, so closing the app halfway resumes at the right place.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final store = Get.find<CatalogStore>();

  /// The shop was set up in a version from before onboarding.
  late final bool updating;

  late int step = store.language.value.isEmpty
      ? 0
      : store.brand.value.name.isEmpty
          ? 1
          : 2;

  @override
  void initState() {
    super.initState();
    updating = store.language.value.isEmpty && store.brand.value.name.isNotEmpty;
  }

  void _finish() {
    store.onboarded = true;
    Get.offAllNamed(AppRoutes.home);
  }

  Future<void> _choose(String language) async {
    await store.setLanguage(language);
    showLanguage(language);
    if (updating) return _finish();
    setState(() => step = 1);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => step--);
      },
      child: Scaffold(
        body: SafeArea(
          child: switch (step) {
            0 => _language(),
            1 => _shop('your_shop'.tr, 'your_shop_hint'.tr, ShopFormPart.required),
            _ => _shop('details_title'.tr, 'details_hint'.tr, ShopFormPart.details),
          },
        ),
      ),
    );
  }

  Widget _language() => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 14, children: [
          const Icon(Icons.translate, size: 40),
          const SizedBox(height: 10),
          for (final (code, label) in languages)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
                textStyle: const TextStyle(fontFamily: 'Hind', fontSize: 22, fontWeight: FontWeight.w600),
              ),
              onPressed: () => _choose(code),
              child: Text(label),
            ),
        ]),
      );

  Widget _shop(String title, String hint, ShopFormPart part) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              Text(hint),
            ]),
          ),
          Expanded(
            child: ShopForm(
              key: ValueKey(part),
              initial: store.brand.value,
              part: part,
              onSkip: part == ShopFormPart.details ? _finish : null,
              onSaved: (brand) async {
                await store.saveBrand(brand);
                if (part == ShopFormPart.details) return _finish();
                if (mounted) setState(() => step = 2);
              },
            ),
          ),
        ],
      );
}
