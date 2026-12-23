import 'package:flutter/foundation.dart';

/// To turn on real ads, fill in the two IDs below AND the AdMob app ID in
/// android/app/src/main/AndroidManifest.xml. While empty, release builds show
/// no ads. Debug builds always use Google's test ads: clicking your own live
/// ads can get an AdMob account closed.
abstract class AdConfig {
  static const _liveBanner = '';
  static const _liveFullScreen = '';

  static const banner = kDebugMode ? 'ca-app-pub-3940256099942544/9214589741' : _liveBanner;
  static const fullScreen = kDebugMode ? 'ca-app-pub-3940256099942544/1033173712' : _liveFullScreen;
}
