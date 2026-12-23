# Catalog Maker

Android app for small sellers: enter your shop's details, add products with photos, and share a branded PDF catalog on WhatsApp. English and Hindi. Everything stays on the phone (no server, no login); only Google's ads use the internet.

    flutter run
    flutter test
    flutter build apk --release

## Before publishing

- **Ads:** put your AdMob banner and full-screen IDs in `lib/core/ad_config.dart` and your AdMob app ID in `android/app/src/main/AndroidManifest.xml`. While the IDs are empty, release builds show no ads. Debug builds always show Google's test ads.
- **App ID and signing:** change `com.example.product_catalog_app` and add your signing key in `android/app/build.gradle.kts`.
- **Privacy policy:** Google Play needs one at a public address. Draft: [docs/privacy-policy.md](docs/privacy-policy.md)

Design: [docs/superpowers/specs/2026-12-24-app-redesign-design.md](docs/superpowers/specs/2026-12-24-app-redesign-design.md)
