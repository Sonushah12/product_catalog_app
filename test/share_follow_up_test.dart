import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/core/ad_config.dart';
import 'package:product_catalog_app/services/share_follow_up.dart';

void main() {
  test('what happens after a share', () {
    final now = DateTime(2027);
    FollowUp f(int n, {int? minutesAgo, bool ready = true}) => followUp(
        shareCount: n,
        now: now,
        adReady: ready,
        lastAd: minutesAgo == null ? null : now.subtract(Duration(minutes: minutesAgo)));
    expect(f(1), FollowUp.ad);
    expect(f(2), FollowUp.rating);
    expect(f(3, minutesAgo: 2), FollowUp.none);
    expect(f(3, minutesAgo: 3), FollowUp.ad);
    expect(f(1, ready: false), FollowUp.none);
  });

  test('debug builds only ever use Google\'s test ads', () {
    expect(AdConfig.banner, 'ca-app-pub-3940256099942544/9214589741');
    expect(AdConfig.fullScreen, 'ca-app-pub-3940256099942544/1033173712');
  });
}
