import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/ad_config.dart';

enum AdState { waiting, on, off }

/// Google's ads. Every failure is silent: the app works the same without them.
class Ads extends GetxService {
  final state = (AdConfig.banner.isEmpty && AdConfig.fullScreen.isEmpty ? AdState.off : AdState.waiting).obs;
  bool _started = false;

  InterstitialAd? _full;
  DateTime _loadedAt = DateTime(0);
  bool _loading = false;
  DateTime? lastFullScreen;

  /// Google drops ads an hour after they load.
  bool get ready => _full != null && DateTime.now().difference(_loadedAt) < const Duration(minutes: 55);

  Future<void> start() async {
    if (_started || state.value == AdState.off) return;
    _started = true;
    try {
      await _askConsent();
      if (!await ConsentInformation.instance.canRequestAds()) throw StateError('no consent');
      await MobileAds.instance.initialize();
      state.value = AdState.on;
    } catch (e) {
      debugPrint('Ads off: $e');
      state.value = AdState.off;
    }
  }

  /// Shows Google's consent form in the countries that require one.
  Future<void> _askConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => done.complete()),
      (_) => done.complete(),
    );
    return done.future;
  }

  Future<bool> get hasChoices async {
    if (state.value == AdState.off) return false;
    return await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  }

  void showChoices() => ConsentForm.showPrivacyOptionsForm((_) {});

  /// Loads the full-screen ad ahead of time, so sharing never waits for it.
  void prepare() {
    if (state.value != AdState.on || AdConfig.fullScreen.isEmpty || _loading || ready) return;
    _full?.dispose();
    _full = null;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.fullScreen,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _loadedAt = DateTime.now();
          _full = ad;
        },
        onAdFailedToLoad: (e) {
          _loading = false;
          debugPrint('Full-screen ad: $e');
        },
      ),
    );
  }

  Future<void> showAfterShare() async {
    final ad = _full;
    if (ad == null) return;
    _full = null;
    lastFullScreen = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => ad.dispose(),
      onAdFailedToShowFullScreenContent: (ad, _) => ad.dispose(),
    );
    await ad.show();
  }
}

/// A 320x50 ad. Its space is held while it loads, so nothing jumps under a
/// finger, and given back if no ad comes.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  final ads = Get.find<Ads>();
  late final Worker _worker;
  BannerAd? _ad;
  bool loaded = false, gone = false;

  @override
  void initState() {
    super.initState();
    _worker = ever(ads.state, (_) => _load());
    _load();
  }

  void _load() {
    if (ads.state.value == AdState.off || AdConfig.banner.isEmpty) {
      if (mounted) setState(() => gone = true);
    } else if (ads.state.value == AdState.on && _ad == null) {
      _ad = BannerAd(
        adUnitId: AdConfig.banner,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => loaded = true);
          },
          onAdFailedToLoad: (ad, e) {
            debugPrint('Banner ad: $e');
            ad.dispose();
            _ad = null;
            if (mounted) setState(() => gone = true);
          },
        ),
      )..load();
    }
  }

  @override
  void dispose() {
    _worker.dispose();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => gone
      ? const SizedBox()
      : Container(
          height: 50,
          margin: const EdgeInsets.only(bottom: 12),
          alignment: Alignment.center,
          child: loaded ? SizedBox(width: 320, child: AdWidget(ad: _ad!)) : null,
        );
}
