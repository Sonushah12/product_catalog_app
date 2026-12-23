import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';

import '../data/catalog_store.dart';
import 'ads.dart';

enum FollowUp { none, rating, ad }

/// The second share asks for a rating, with no ad beside it. Any other may
/// show an ad, at most one every three minutes.
FollowUp followUp(
    {required int shareCount, required DateTime? lastAd, required DateTime now, required bool adReady}) {
  if (shareCount == 2) return FollowUp.rating;
  final rested = lastAd == null || now.difference(lastAd) >= const Duration(minutes: 3);
  return adReady && rested ? FollowUp.ad : FollowUp.none;
}

/// Runs once the seller is back from the share sheet. Android doesn't say
/// whether the catalog was really sent.
Future<void> afterShare(CatalogStore store) async {
  store.shareCount++;
  final ads = Get.isRegistered<Ads>() ? Get.find<Ads>() : null;
  final next = followUp(
      shareCount: store.shareCount, lastAd: ads?.lastFullScreen, now: DateTime.now(), adReady: ads?.ready ?? false);
  try {
    switch (next) {
      case FollowUp.rating:
        // Google decides whether its rating box really appears.
        if (await InAppReview.instance.isAvailable()) await InAppReview.instance.requestReview();
      case FollowUp.ad:
        await ads!.showAfterShare();
      case FollowUp.none:
    }
  } catch (e) {
    debugPrint('After share: $e');
  }
  ads?.prepare();
}
