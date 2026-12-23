# App Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the working catalog app into a clean, bilingual, offline product with onboarding, a shop profile, correct Hindi PDFs, motion, rating and ads.

**Architecture:** `CatalogStore` (GetX service) stays the single owner of data, now backed by Hive boxes instead of JSON. Screens sit in a three-tab shell; onboarding and Settings share one shop form. A `CatalogBuilder` service turns store data into cached PDFs in an isolate; Hindi words are rasterised by Flutter first and placed inline.

**Tech Stack:** Flutter 3.47, GetX 4.6 (state, routes, translations), hive_ce 2.26, pdf 3.13, printing 5.15, ML Kit subject segmentation, in_app_review 2.0, google_mobile_ads 9.3.

**Spec:** `docs/superpowers/specs/2026-12-24-app-redesign-design.md`

**Change from the spec:** `hive_ce_flutter` is not needed. `Hive.init(path)` with the folder from `path_provider` does the same job, so three packages are added, not four.

## Global Constraints
- Android only, minSdk 24. No server, Firebase, login or analytics.
- Colours: white background, near-black text `#1A1A1A`, main action `#0B5D4B`, red only for delete. No purple, lavender, gradients, pills, cards or shadows in app screens.
- Main buttons: full width, at least 52 high, corner radius 6. One per screen. Every icon has a word beside it.
- Hind font, body text at least 16. Screens must work at 1.3x system font size.
- Every visible string goes through `.tr` with English and Hindi. PDF fixed words stay English.
- No artificial waiting, except the splash (at most 1 second, cold start only).
- Never use live ad IDs in debug builds.
- After every task: `flutter analyze` is clean, `flutter test` passes, one commit ending with the session's `Co-Authored-By` line.

## Review Focus
1. Updating from today's version when a product's photo file is missing: the product survives with a placeholder. (Task 1)
2. Numbers pasted as `+91 98765-43210` or `098765 43210`: accepted, and the WhatsApp link is right. (Task 1)
3. Double-tapping Save or Share: one product, one share sheet. (Tasks 5, 9)
4. Closing the app halfway through onboarding: it resumes at the right step with what was saved. (Task 6)
5. A product edited while its catalog is being built: the old PDF is never shown or shared afterwards. (Task 9)

## File map
| File | Responsibility |
|---|---|
| `lib/data/models.dart` | `Brand` (+address, email), `Product`, `formatPrice`, `normalizePhone` |
| `lib/data/catalog_store.dart` | Hive boxes, migration, photos, settings |
| `lib/core/constants/app_theme.dart` | Rewritten theme |
| `lib/core/translations.dart` | `AppTranslations` |
| `lib/features/shell/home_shell.dart` | Three tabs |
| `lib/features/products/products_screen.dart` | Photo grid |
| `lib/features/product_edit/product_edit_screen.dart` | Add / edit |
| `lib/features/shop/shop_form.dart` | Fields shared by onboarding and Settings |
| `lib/features/onboarding/onboarding_screen.dart` | Language, shop, details |
| `lib/features/settings/settings_screen.dart` | Settings |
| `lib/features/catalog/hindi_text.dart` | Devanagari words as images |
| `lib/features/catalog/catalog_builder.dart` | Build and cache PDFs |
| `lib/features/catalog/building_animation.dart` | Pages assembling |
| `lib/features/splash/splash_overlay.dart` | Opening animation |
| `lib/services/share_follow_up.dart`, `lib/services/ads.dart` | Rating and ad rules, AdMob |
| Deleted | `lib/features/brand/brand_screen.dart` |

---

### Task 1: Hive storage and migration
**Files:** modify `pubspec.yaml` (`hive_ce: ^2.26.2`), `lib/data/models.dart`, `lib/data/catalog_store.dart`, `lib/main.dart`, callers of `store.save()`, `android/app/src/main/AndroidManifest.xml`; test `test/catalog_store_test.dart`, `test/phone_test.dart`.

**Produces:**
- `Brand` gains `String address, email` (default `''`).
- `String? normalizePhone(String input)`: digits with country code, or null if invalid.
- `CatalogStore(Directory dir)`: `Rx<Brand> brand`, `RxList<Product> products`, `RxString language` (`''` until chosen), `RxInt revision`; `Future<void> load()`, `saveBrand(Brand)`, `saveProduct(Product)` (insert or update), `deleteProduct(Product)`, `restoreProduct(Product)`, `removePhotos(Product)`, `setLanguage(String)`, `Future<String> importImage(String)`; getters/setters `String lastTemplate`, `int shareCount`, `bool onboarded`.
- `revision` rises by one on every brand or product change.

- [ ] **Step 1: Failing phone test**
```dart
test('normalizePhone', () {
  expect(normalizePhone('98765 43210'), '919876543210');
  expect(normalizePhone('098765 43210'), '919876543210');
  expect(normalizePhone('+91 98765-43210'), '919876543210');
  expect(normalizePhone('+971 50 123 4567'), '971501234567');
  expect(normalizePhone('12345'), isNull);
  expect(normalizePhone(''), isNull);
});
```
- [ ] **Step 2: Failing store tests**, each on a temp folder, closing Hive between "launches":
  - `round trip`: brand with address and email, a product with MRP, language `hi`, all equal after reload.
  - `migrates catalog.json`: an old file with a brand and 2 products, one pointing at a missing photo → both products load in order, `catalog.json.migrated` exists, `catalog.json` does not, `onboarded` is false, brand name kept.
  - `corrupt catalog.json`: starts empty, the file is kept as `catalog.json.bad`.
  - `second load does not duplicate`: still 2 products.
  - `delete then restore keeps order`: delete the first of 3, restore, order unchanged.
  - `removes stray photos`: an unreferenced `img_1.jpg` dated 2 days ago is deleted; a referenced one and a fresh one stay.
- [ ] **Step 3:** Run `flutter test test/phone_test.dart test/catalog_store_test.dart`. Expected: FAIL.
- [ ] **Step 4: Implement.** Boxes `settings`, `shop`, `products`; products keyed by `id` and sorted by it (IDs are timestamps, so this is creation order). Store photo file names, join with `dir` on load. Write all migrated records and check the count before renaming the old file; on any error leave it and retry next launch. Stray photo cleanup covers only `img_*` and `clean_*` files older than a day, after a successful load. Replace the designer's `_waLink` number handling with `normalizePhone`. Set `android:allowBackup="false"`.
- [ ] **Step 5:** Run all tests: PASS. Commit "Store the catalog in Hive".

### Task 2: Bundled fonts and new theme
**Files:** create `assets/fonts/` (12 catalog fonts used by `catalog_fonts.dart`, Hind Regular/SemiBold/Bold, `OFL.txt`); modify `pubspec.yaml`, `lib/features/catalog/catalog_fonts.dart`, `lib/core/constants/app_theme.dart`, `lib/main.dart`; test `test/catalog_fonts_test.dart`.

**Produces:** `Future<CatalogFonts> loadCatalogFonts(CatalogTemplate template)` (never null); `AppTheme.light`, `AppTheme.green`, `AppTheme.ink`, `AppTheme.danger`.

- [ ] **Step 1: Failing test:** for every template, all four fonts are `pw.TtfFont`; `buildCatalogPdf` with `fonts` prints no missing-glyph warning for `₹`.
- [ ] **Step 2: Implement.** Take fonts from Google Fonts. Load with `rootBundle`. Delete `_DiskFontCache` and, once at launch, leftover `font_*.ttf` files in the app folder. Register `OFL.txt` with `LicenseRegistry`. Remove `darkTheme`. Keep the INTERNET permission, needed for ads; correct its comment.
- [ ] **Step 3:** Tests PASS. Commit "Bundle fonts and replace the theme".

### Task 3: English and Hindi
**Files:** create `lib/core/translations.dart`; modify `lib/main.dart`; test `test/translations_test.dart`.

**Produces:** `class AppTranslations extends Translations` with `en` and `hi`; `Locale localeFor(String language)`. Keys are snake_case, such as `add_product`, `share_catalog`.

- [ ] **Step 1: Failing test:** both languages have identical key sets, no value is empty, `@placeholders` match, and every `'key'.tr` found in `lib/` exists.
- [ ] **Step 2: Implement.** Later tasks add their own keys. Hindi is everyday spoken Hindi, keeping familiar English words: "Add product" → "सामान जोड़ें", "Share catalog" → "कैटलॉग भेजें", "Clean background" → "बैकग्राउंड साफ़ करें", "Settings" → "सेटिंग". Add `flutter_localizations` (SDK) so system widgets are Hindi too.
- [ ] **Step 3:** Tests PASS. Commit "Add English and Hindi".

### Task 4: Tabs and product grid
**Files:** create `lib/features/shell/home_shell.dart`; rewrite `lib/features/products/products_screen.dart`; modify `lib/routes/*`; test `test/products_screen_test.dart`; replace `test/widget_test.dart`.

**Produces:** `HomeShell` with `static void openTab(int index)` (0 Products, 1 Catalog, 2 Settings); `ProductPhoto({String? path, BoxFit fit})`; `ProductsScreen` with a `Widget? banner` slot.

- [ ] **Step 1: Failing widget tests:** empty state shows "Add your first photo" and no banner; 3 products show names and prices; at 1.3x text and 360x640 there is no overflow in either language, including a 60-character name; Back on another tab returns to Products.
- [ ] **Step 2: Implement.** `IndexedStack` with `NavigationBar`, labels always shown. Grid: 2 columns, square photos, `cacheWidth` set to the drawn width in pixels, name up to 2 lines. "Add product" is fixed above the tabs. The banner slot sits under the shop name.
- [ ] **Step 3:** Tests PASS. Commit "Add tabs and the product grid".

### Task 5: Add and edit product
**Files:** rewrite `lib/features/product_edit/product_edit_screen.dart`; test `test/product_edit_test.dart`.

**Consumes:** store methods from Task 1.

- [ ] **Step 1: Failing widget tests:** MRP hidden for a new product and shown when set; save with an empty name shows the error; two quick taps on Save give one product; Back after a change asks Save / Don't save; Delete shows Undo, and Undo restores the product with its photo file still there; after 5 seconds the photo files are gone.
- [ ] **Step 2: Implement.** New product opens the photo sheet at once (Take photo, Choose from gallery, No photo). Lost camera results are recovered with `ImagePicker().retrieveLostData()`. Keep today's background cleaning, its messages and MRP rules. When offline before the first clean, say "Connect to the internet once to set up this tool". Delete saves immediately, returns to Products, and shows a 5-second Undo bar.
- [ ] **Step 3:** Tests PASS. Commit "Redesign adding and editing products".

### Task 6: Shop profile, Settings and onboarding
**Files:** create `lib/features/shop/shop_form.dart`, `lib/features/settings/settings_screen.dart`, `lib/features/onboarding/onboarding_screen.dart`; delete `lib/features/brand/brand_screen.dart`; modify `lib/main.dart`, `lib/routes/*`; test `test/onboarding_test.dart`, `test/settings_test.dart`.

**Produces:** `ShopForm({required Brand initial, required ShopFormPart part, required ValueChanged<Brand> onSaved})`, `enum ShopFormPart { required, details, all }`; `String firstRoute(CatalogStore store)`.

- [ ] **Step 1: Failing tests:**
```dart
// firstRoute
// language ''                        -> onboarding, language step
// language 'hi', no shop name        -> onboarding, shop step
// language 'hi', name, not onboarded -> onboarding, details step
// onboarded                          -> home
```
  Also: choosing हिन्दी changes the screen at once; a number of `12345` shows an error; an email of `abc` shows an error but an empty one is fine; Skip finishes; an existing shop name (updating user) goes from language straight to home; Back moves one step back; changing language in Settings updates every tab.
- [ ] **Step 2: Implement.** Save after each step. The details step shows a small cover drawn in Flutter with name, logo and colour (not a real PDF, so it is instant). Settings: Shop profile, Language, Rate this app, Privacy, App version. Privacy text states exactly what stays on the phone and that Google's ads collect data such as the advertising ID.
- [ ] **Step 3:** Tests PASS. Commit "Add onboarding, shop profile and Settings".

### Task 7: Correct Hindi in PDFs
**Files:** create `lib/features/catalog/hindi_text.dart`; modify `catalog_pdf.dart`, `catalog_designs.dart`; test `test/hindi_text_test.dart`.

**Produces:**
- `bool hasDevanagari(String s)`
- `class HindiWords` (plain typed data, so it can be sent to an isolate); `static Future<HindiWords> render(Iterable<String> texts)`, UI isolate only.
- `pw.Widget catalogText(String s, {required pw.TextStyle style, required HindiWords words, int? maxLines, pw.TextAlign align})`
- `buildCatalogPdf` gains `HindiWords words` and, for tests, `bool compress = true`.

**Approach:** if a string has any Devanagari, draw every word of it (Latin ones too) with `TextPainter` in Hind, in regular and bold, at 120 px, and keep only the alpha channel. In the isolate, tint the mask to the text colour as a `pw.RawImage` and place each word as a `pw.WidgetSpan` with normal spaces between, scaled to the font size and aligned to the baseline. The library wraps these itself but allows one extra line for widget spans, so pass `maxLines - 1`. Reuse one image per word, weight and colour.

- [ ] **Step 1: Failing tests:** `hasDevanagari('Silk साड़ी')` true, `('Silk')` false; `render` covers each distinct word once; a 200-character Hindi description limited to 3 lines is no taller than 3 lines; every template builds with name `श्री लक्ष्मी Silk साड़ी 2-pack`, shop `हिन्दी कैटलॉग`; English-only catalogs contain no word images.
- [ ] **Step 2: Implement**, routing every text helper in both PDF files through `catalogText`.
- [ ] **Step 3: Look at it.** Render all seven templates to images with Hindi names. Check that joined letters are right, and that baseline, size and colour match the English pages.
- [ ] **Step 4:** Tests PASS. Commit "Print Hindi correctly in catalogs".

### Task 8: Contact details in PDFs
**Files:** modify `catalog_designs.dart`, `catalog_pdf.dart`; test `test/catalog_pdf_test.dart`.

- [ ] **Step 1: Failing test:** with `compress: false`, built-in fonts and an address and email set, each template's bytes contain the email exactly once; with both empty, page counts are unchanged from today's test.
- [ ] **Step 2: Implement** on the last page of each new design and the cover of simple ones. Email is a `mailto:` link; the address gets at most 2 lines. Positions: Magazine, the footer grows upward from y 786; Studio, in the black band under the order line, or under the order line on a one-page catalog; Bold, in the black band; Wave, the bottom-left block, 190 wide.
- [ ] **Step 3:** Render 1, 4 and 9 products with a 120-character address and check for overlaps. Commit "Show address and email in catalogs".

### Task 9: Catalog tab with instant designs
**Files:** create `lib/features/catalog/catalog_builder.dart`, `assets/designs/*.webp` (7 thumbnails); rewrite `catalog_screen.dart`; test `test/catalog_builder_test.dart`, `test/catalog_screen_test.dart`.

**Produces:** `class CatalogBuilder extends GetxService { Future<Uint8List> pdf(CatalogTemplate t); }`

- [ ] **Step 1: Failing tests:** the same template twice builds once; a revision change builds again; an edit during a build makes that result unused by the next call; a failed build is not cached; at most 3 PDFs are kept. Screen: no products shows Add product; the last design is preselected; two quick taps on Share open one sheet; a failed build shows a plain message and "Try again".
- [ ] **Step 2: Implement.** Key the cache by template and revision, storing the `Future`. Fetch fonts and `HindiWords` on the UI isolate, then build in `Isolate.run`. Make the thumbnails by running our own engine on products we draw ourselves; no stock photos. Share stays disabled until the PDF is ready.
- [ ] **Step 3:** Tests PASS. Commit "Redesign the catalog tab".

### Task 10: Icon, splash and generating animation
**Files:** launcher icons and `values*/styles.xml`; create `splash_overlay.dart`, `building_animation.dart`; modify `lib/main.dart`, `catalog_screen.dart`; test `test/motion_test.dart`.

**Produces:** `SplashOverlay({required Widget child})`; `BuildingAnimation({required List<String> photos})`.

- [ ] **Step 1: Failing tests:** the splash is gone after 1 second and the screen under it was already built; with `disableAnimations` both are still; `BuildingAnimation` works with no photos and leaves no running ticker when removed.
- [ ] **Step 2: Implement** with `CustomPainter` and one `AnimationController` each, no animation package. The icon is a white catalog page on `#0B5D4B`; the system splash uses the same colour and mark, so the hand-over is seamless. The splash plays on cold start only. The generating view drops up to 4 of the seller's photos onto pages, with "Making your catalog".
- [ ] **Step 3:** Check on the emulator, including the icon on the home screen. Commit "Add the new icon and animations".

### Task 11: Rating and ads
**Files:** modify `pubspec.yaml` (`in_app_review: ^2.0.12`, `google_mobile_ads: ^9.3.0`), `android/app/build.gradle.kts`, manifest, `products_screen.dart`, `catalog_screen.dart`; create `lib/services/share_follow_up.dart`, `lib/services/ads.dart`, `lib/core/ad_config.dart`; test `test/share_follow_up_test.dart`.

**Produces:** `enum FollowUp { none, rating, ad }`; `FollowUp followUp({required int shareCount, required DateTime? lastAd, required DateTime now, required bool adReady})`; `class Ads extends GetxService { void start(); bool get ready; Future<void> showAfterShare(); Widget banner(); }`.

- [ ] **Step 1: Failing test:**
```dart
final now = DateTime(2027);
FollowUp f(int n, {int? minutesAgo, bool ready = true}) => followUp(
    shareCount: n, now: now, adReady: ready,
    lastAd: minutesAgo == null ? null : now.subtract(Duration(minutes: minutesAgo)));
expect(f(1), FollowUp.ad);
expect(f(2), FollowUp.rating);
expect(f(3, minutesAgo: 2), FollowUp.none);
expect(f(3, minutesAgo: 3), FollowUp.ad);
expect(f(1, ready: false), FollowUp.none);
```
- [ ] **Step 2: Implement.** Debug uses Google's test units: banner `ca-app-pub-3940256099942544/9214589741`, interstitial `ca-app-pub-3940256099942544/1033173712`. Release reads `ad_config.dart`; empty IDs mean no ads. The manifest always needs an app ID or the app crashes at launch, so use Google's sample `ca-app-pub-3940256099942544~3347511713` until the owner's is set. Call `start()` after the first frame, run Google's consent flow, and only then load ads. Banner: adaptive size with its height reserved while loading; it closes once if no ad comes. Ad failures are silent. "Rate this app" opens the store listing.
- [ ] **Step 3:** On the emulator, see the test banner and the test full-screen ad after sharing; confirm nothing breaks offline. Commit "Add rating and ads".

### Task 12: Whole-app check
**Files:** modify `README.md`; create `docs/privacy-policy.md` (draft for the owner to host).

- [ ] **Step 1: Upgrade:** install commit `7b5c123`, add a brand and 2 products, install the new build over it. Everything is still there.
- [ ] **Step 2: Release build on the emulator:** first open in English and in Hindi; 1.3x text; airplane mode; every design; sharing. No errors in `logcat`.
- [ ] **Step 3: Speed**, against the spec's targets: cold start (`am start -W`, 5 runs, median), 200-product scroll (`dumpsys gfxinfo`), time to build 50 products with photos. Report the real numbers. Emulator results are only a guide to phones.
- [ ] **Step 4:** Commit "Finish the redesign". List for the owner: AdMob IDs, final app ID, signing key, privacy policy address, Hindi wording to read through, and a check on a real phone.
