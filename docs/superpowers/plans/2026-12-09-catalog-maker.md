# Catalog Maker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the AI photo app into an on-phone catalog maker: brand + products → 3-template PDF → share on WhatsApp.

**Architecture:** One GetX service (`CatalogStore`) owns the brand and products and saves them as JSON plus image files in the app documents folder. Screens read from and write to it. `buildCatalogPdf` is a pure function (data in, PDF bytes out) so it can be unit-tested. `BackgroundRemover` wraps ML Kit.

**Tech Stack:** Flutter 3.47, GetX, image_picker, pdf 3.13, printing 5.15, google_mlkit_subject_segmentation 0.3, path_provider.

**Spec:** `docs/superpowers/specs/2026-12-09-catalog-maker-design.md`

## Global Constraints
- Android only; minSdk 24 (needed by ML Kit).
- No API keys or network services in app code, apart from the font download in `printing`.
- Product pixels are never altered; background cleanup keeps `originalPath`.
- Prices are shown as `₹1,299` (Indian grouping) when the Noto font loads, otherwise as `Rs. 1,299`.
- Templates: `grid` (4 per page, 2×2), `list` (rows with description), `showcase` (1 per page). Page 1 is always the cover.

## Review Focus
1. A product with no photo, or with a deleted image file: the PDF still builds and shows a grey placeholder. Test: `pdf builds when image file missing`.
2. Zero products: the "Make catalog" button is disabled. A PDF with only a cover would be useless.
3. Brand not set up: the cover shows "My Shop", and the PDF still builds. Test: `pdf builds with empty brand`.
4. Long product names: wrap to 2 lines, never overflow. A pdf overflow throws, so the test uses an 80-character name.
5. Corrupt or missing JSON on first launch: the app starts empty instead of crashing. Test: `store loads empty when file missing or corrupt`.

---

### Task 1: Clean out the AI app and add dependencies
**Files:** delete `lib/core/api/`, `lib/core/services/`, `lib/core/routes/`, `lib/app_theme.dart`, `lib/features/home/`, `lib/features/result/`; modify `pubspec.yaml` (remove dio, cached_network_image, shimmer, lottie, gal; add pdf, printing, google_mlkit_subject_segmentation, path_provider; drop the asset folders if empty), `android/app/build.gradle.kts` (minSdk = 24).
- [ ] `flutter pub get` succeeds.

### Task 2: Models and store
**Files:** create `lib/data/models.dart`, `lib/data/catalog_store.dart`; test `test/catalog_store_test.dart`.
**Produces:**
- `class Brand { String name; String phone; String? logoPath; int colorValue; toJson/fromJson }`
- `class Product { String id; String name; double price; String description; String? imagePath; String? originalPath; toJson/fromJson }`
- `class CatalogStore extends GetxService { CatalogStore(Directory dir); Rx<Brand> brand; RxList<Product> products; Future<void> load(); Future<void> save(); Future<String> importImage(String srcPath); }`
- `String formatPrice(double p, {bool rupee = true})`: `1299 → '₹1,299'`, `129999 → '₹1,29,999'`, `99.5 → '₹99.50'`.
- [ ] Tests: JSON round-trip; `store loads empty when file missing or corrupt`; formatPrice cases. Run `flutter test`.

### Task 3: PDF builder
**Files:** create `lib/features/catalog/catalog_pdf.dart`; test `test/catalog_pdf_test.dart`.
**Produces:** `enum CatalogTemplate { grid, list, showcase }`, `Future<Uint8List> buildCatalogPdf({required Brand brand, required List<Product> products, required CatalogTemplate template, pw.Font? font})`. If `font` is null, use the built-in font and `rupee: false`.
- [ ] Tests (font null): 5 products: grid → 3 pages (cover + 2), showcase → 6, list builds; `pdf builds when image file missing`; `pdf builds with empty brand`; 80-character name doesn't throw. Count pages by counting `/Type /Page\b` in the bytes.

### Task 4: Background remover
**Files:** create `lib/services/background_remover.dart`.
**Produces:** `Future<String> removeBackground(String imagePath, Directory outDir)`: runs ML Kit subject segmentation (foreground bitmap), composites it on white, writes a PNG and returns its path. Throws on failure; the UI shows the message. Device-only, so it's checked manually in Task 6.

### Task 5: Screens and routes
**Files:** rewrite `lib/main.dart`, `lib/routes/app_routes.dart`, `lib/routes/app_pages.dart`, `lib/core/constants/app_constants.dart` (strings); create `lib/features/products/products_screen.dart`, `lib/features/brand/brand_screen.dart`, `lib/features/product_edit/product_edit_screen.dart`, `lib/features/catalog/catalog_screen.dart`; rewrite `test/widget_test.dart` (app starts on Products with the empty-state text).
- `main()` gets the documents dir, `Get.put(CatalogStore(dir))`, awaits `load()`.
- Routes: `/` products, `/brand`, `/product` (argument: `Product?`), `/catalog`.
- The catalog screen uses `PdfPreview(build: …)` with `PdfGoogleFonts.notoSansRegular()` in a try/catch (null on failure), and `Printing.sharePdf(bytes, filename: '<shop>-catalog.pdf')`.
- [ ] `flutter analyze` clean, `flutter test` passes.

### Task 6: Device check
- [ ] `flutter build apk --debug` succeeds. On a device or emulator: set up the brand, add 2 products, clean one background, export each template and open the share sheet.
