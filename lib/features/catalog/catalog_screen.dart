import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';

import '../../core/constants/app_theme.dart';
import '../../data/catalog_store.dart';
import '../../routes/app_routes.dart';
import '../../services/ads.dart';
import '../../services/share_follow_up.dart';
import 'building_animation.dart';
import 'catalog_builder.dart';
import 'catalog_pages.dart';
import 'catalog_pdf.dart';

/// Pick a design by its picture, see the real catalog, share it.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.preview, this.share = _shareSheet});

  final Widget Function(Uint8List pdf)? preview; // tests can't draw PDFs

  /// True once the seller is back, if it was soon enough to ask or show anything.
  final Future<bool> Function(Uint8List pdf, String filename) share;

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  /// Opens the share sheet and waits until the seller is back in the app.
  static Future<bool> _shareSheet(Uint8List pdf, String filename) async {
    final opened = Completer<void>(), back = Completer<void>();
    final listener = AppLifecycleListener(onInactive: () {
      if (!opened.isCompleted) opened.complete();
    }, onResume: () {
      if (opened.isCompleted && !back.isCompleted) back.complete();
    });
    try {
      await Printing.sharePdf(bytes: pdf, filename: filename);
      // The package reports success even when no sheet could open.
      await opened.future.timeout(const Duration(seconds: 8));
      final since = now();
      await back.future;
      return now().difference(since) < const Duration(minutes: 2);
    } finally {
      listener.dispose();
    }
  }

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final store = Get.find<CatalogStore>();
  final builder = Get.find<CatalogBuilder>();
  late var template =
      CatalogTemplate.values.firstWhere((t) => t.name == store.lastTemplate, orElse: () => CatalogTemplate.magazine);
  late Future<Uint8List> pdf = builder.pdf(template);
  static bool sharing = false; // static, as switching tabs makes a new state
  late final Worker _changes;
  // The same animation runs on from building the PDF to drawing its first page.
  final _makingKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<Ads>()) Get.find<Ads>().prepare();
    // Undo can bring a product back while this tab is open.
    _changes = ever(store.revision, (_) => _choose(template));
  }

  @override
  void dispose() {
    _changes.dispose();
    super.dispose();
  }

  void _choose(CatalogTemplate t) {
    store.lastTemplate = t.name;
    setState(() {
      template = t;
      pdf = builder.pdf(t);
    });
  }

  String get _filename {
    final shop = store.brand.value.name.trim().replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '-');
    // Android's limit is 255 bytes, and one Hindi letter with its signs can take 12.
    return '${shop.isEmpty ? 'My-Shop' : shop.characters.take(20)}-catalog.pdf';
  }

  Future<void> _share(Uint8List bytes) async {
    if (sharing) return;
    sharing = true; // a second tap must not open a second share sheet
    final messenger = ScaffoldMessenger.of(context);
    var back = false;
    try {
      back = await widget.share(bytes, _filename);
    } catch (e) {
      debugPrint('share failed: $e');
      messenger.showSnackBar(SnackBar(content: Text('share_failed'.tr)));
    } finally {
      sharing = false;
    }
    // Outside the guard: a rating box that never answers must not block Share.
    if (back && mounted) await afterShare(store);
  }

  @override
  Widget build(BuildContext context) {
    if (store.products.isEmpty) return _empty();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _designs(),
      Expanded(
        child: FutureBuilder(
          future: pdf,
          builder: (context, made) {
            final loading = made.connectionState != ConnectionState.done;
            final bytes = loading ? null : made.data;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: Stack(fit: StackFit.expand, children: [
                  if (loading)
                    _making()
                  else if (bytes == null)
                    _failed(() => _choose(template))
                  else
                    widget.preview?.call(bytes) ??
                        CatalogPages(key: ObjectKey(bytes), pdf: bytes, loading: _making(), failed: _failed),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: FilledButton.icon(
                  onPressed: bytes == null ? null : () => _share(bytes),
                  icon: const Icon(Icons.share_outlined),
                  label: Text('share_catalog'.tr),
                ),
              ),
            ]);
          },
        ),
      ),
    ]);
  }

  Widget _designs() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        child: Row(spacing: 12, children: [
          for (final t in CatalogTemplate.values)
            Semantics(
              button: true,
              selected: t == template,
              child: InkWell(
                onTap: () => _choose(t),
                child: Column(children: [
                  Container(
                    width: 72,
                    height: 102,
                    foregroundDecoration: BoxDecoration(
                        border: Border.all(
                            color: t == template ? AppTheme.green : AppTheme.line, width: t == template ? 3 : 1)),
                    child: Image.asset('assets/designs/${t.name}.webp', fit: BoxFit.cover, excludeFromSemantics: true),
                  ),
                  const SizedBox(height: 4),
                  Text(templateLabels[t]!,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: t == template ? FontWeight.w700 : FontWeight.w400,
                          color: t == template ? AppTheme.green : AppTheme.ink)),
                ]),
              ),
            ),
        ]),
      );

  Widget _making() => TweenAnimationBuilder(
        key: _makingKey,
        // Stays hidden for a moment, so designs already built don't flash it.
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: const Interval(.4, 1),
        builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(spacing: 8, children: [
              BuildingAnimation(photos: store.products.map((p) => p.imagePath).nonNulls.take(4).toList()),
              Text('making_catalog'.tr, style: Theme.of(context).textTheme.titleMedium),
            ]),
          ),
        ),
      );

  Widget _failed(VoidCallback retry) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Text('catalog_failed'.tr, textAlign: TextAlign.center),
            TextButton(onPressed: retry, child: Text('try_again'.tr)),
          ]),
        ),
      );

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('catalog_empty'.tr, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.product),
              icon: const Icon(Icons.add),
              label: Text('add_product'.tr),
            ),
          ]),
        ),
      );
}
