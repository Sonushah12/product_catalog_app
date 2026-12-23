# App redesign: design

Status: approved by the owner on 2026-12-24. Items marked **(call)** were decided by the designer, not the owner.

## Why
Small shop owners, many not comfortable with phones, should get from product photos to a professional catalog on WhatsApp in under five minutes without help. Today's app looks like a generic AI template, hides key actions and feels slow.

## Goals
- Screens that look like a real product: clean, plain, easy for non-technical people.
- English and Hindi. Asked during onboarding, changeable in Settings.
- Onboarding that collects what a professional catalog needs.
- A shop profile kept only on the phone, in Hive. No login, Firebase or server.
- New app icon, animated splash, animated catalog generation.
- Google rating pop-up. AdMob ads: a banner on Products and a full-screen ad after sharing.
- Fast: see Speed targets.

## Non-goals
Accounts, cloud sync, backup files, iOS, more languages, paid ad-free version, analytics, changing the four new PDF designs' style.

## Anti-goals
- Purple, lavender backgrounds, pill buttons, a rounded box around everything, gradients in the app's screens.
- Animation that makes anyone wait. Ads while someone is adding, editing or designing.
- Claiming "no data collected": AdMob collects data such as the advertising ID.

## Approaches
| | What | Trade-off |
|---|---|---|
| **A. Shop shelf (chosen)** | Products as big photos; tabs Products, Catalog, Settings | Familiar and quick daily; needs guidance the first time, which onboarding gives |
| B. Step by step | Photos, prices, design, send, every time | Easiest first time, tedious for changing one price |
| C. Catalog is the app | Tap products on the real page to edit | Impressive; slower, small tap targets |

The owner confirmed A by approving this document.

## Look
- White background, near-black text, one deep green (`#0B5D4B`) for the main action only, red only for delete. **(call)**
- Square-cornered photos, thin divider lines, no cards or shadows. Buttons are rectangles with slightly rounded corners, full width, at least 52 high.
- One type family covering English and Hindi: Hind. Body text at least 16; layouts must survive 1.3x system font size. **(call)**
- Every icon has a word beside it. One main button per screen.

## Screens

### First open
1. Splash.
2. Language: two large buttons, "English" and "हिन्दी". Neither is preselected.
3. Your shop: shop name and WhatsApp number (both required).
4. More details (Skip available): address, email, logo, brand colour. A small live catalog cover updates as they fill it in. **(call)**
5. Products, empty, with one action: "Add your first photo".

Existing users who already have a shop name see only the language step, with their details kept.
Validation: number needs 10 digits, or a country code and 8-15 digits in total. Email is checked only if filled in.

### Products (home)
```
 Riya Home
 [ banner ad ]
 photo      photo
 Red Mug    Blue Vase
 ₹1,299     ₹899
 [     + Add product     ]
 Products | Catalog | Settings
```
Two-column photo grid. Tap a product to edit. The banner sits at the top, away from buttons, so nobody taps it by accident; its space is reserved so the page never jumps. It is hidden when there are no products or no ad.

### Add / edit product
1. Adding opens the photo choice at once: Take photo, Choose from gallery, No photo.
2. Large photo, then "Clean background" (with Undo).
3. Name and price. "More details" opens MRP and description; it starts open if either is filled.
4. Save. Going back with unsaved changes asks: Save, Don't save.
5. When editing, a visible Delete button. After deleting, "Deleted. Undo" shows for 5 seconds. Photo files are removed only after that.

### Catalog
Small pictures of the seven designs in a row, a large preview below, then "Share catalog". The last design used is remembered. With no products, it says so and offers Add product. The thumbnails are drawn sample products we own, not the owner's stock templates. **(call)**

### Settings
Shop profile (all onboarding fields), Language, Rate this app, Privacy, App version.

## Catalog PDFs
- **Hindi text must be correct.** Tested: the PDF library splits joined letters and misplaces vowel signs ("श्री", "हिन्दी"). Any text containing Devanagari is therefore drawn by Flutter's own text engine at high resolution and placed as an image. It must be drawn before the PDF work moves off the UI thread, with a size, line limit and colour matching the design. Trade-off: that text can't be selected in the PDF.
- Address and email appear in a contact area on the last page of each new design, and on the cover of the simple ones.
- Fixed words ("Product Catalog", "DISCOUNT") stay English; what the seller types prints as typed. **(call)**
- All fonts ship inside the app, so ₹ and all designs work offline from the first launch. This replaces the font download and its disk cache.

## Motion
- **Splash:** system splash with the icon, which then opens into a catalog page. About 1 second, on cold start only. Data loads during it.
- **Generating:** the seller's own photos drop onto pages. It shows only while work is happening; there is no added delay.
- With the phone's "remove animations" setting on, both become a still image.
- **Icon:** a catalog page mark in white on the deep green, replacing the purple one.

## Storage
- Hive through `hive_ce` / `hive_ce_flutter`, the maintained version; the original hasn't been updated since 2022. **(call)**
- Boxes: `settings`, `shop`, `products`. Records are plain maps, no generated adapters. Photos stay as files; Hive stores file names.
- First run after updating copies `catalog.json` into Hive, checks the count, then renames the old file to `catalog.json.migrated`. If it fails, the old file is untouched and it retries next launch.
- Android's automatic backup to Google Drive is turned off to honour "nothing leaves the phone". Cost: a lost or replaced phone means a lost catalog. **(call, approved)**

## Ads
- `google_mobile_ads`. Debug builds always use Google's test ads. Real IDs live in one config file; without them, release builds show no ads.
- Full-screen ad: after the share sheet closes, at most once every 3 minutes, only if already loaded. Never before sharing. **(call)**
- Android can't tell us whether the catalog was really sent, only that the sheet closed.
- Google's consent form is shown where the law requires it.
- Ads never delay launch: they start loading after the first screen is visible.

## Rating
`in_app_review` after the second share; that time, no full-screen ad. Google decides whether the pop-up really appears. Settings has a "Rate this app" link to the store page. We never ask "do you like it?" first, because Google forbids filtering reviews.

## What still needs internet
Ads, the rating pop-up, and the first use of Clean background, which downloads Google's tool once. The app says so plainly if offline.

## Speed targets (release build)
- Cold start to a usable screen: under 2 seconds on a mid-range phone, splash included.
- Reopening an already built design: instant. Built PDFs are kept in memory until products, shop or design change.
- Smooth scrolling with 200 products: grid photos are decoded at display size.
- 50 products with photos: the screen stays responsive throughout. Measure and report the time.

## Testing
Automated: migration (good, corrupt, repeated), Hive round trip, validation, delete and undo, ad and rating timing rules, missing translations, every design at 1-9 products, Hindi names.
On the emulator: first open in both languages, an upgrade from today's version, large text, offline, every design, sharing. Then a real phone.

## Needed from the owner, before release only
- AdMob app ID, one banner unit ID and one interstitial unit ID.
- Final app ID (`com.example...` is rejected by Google Play) and a signing key.
- A web address for the privacy policy, which AdMob and Google Play require. We can draft the text.

## Build order
1. Commit the four new PDF designs, which are finished but uncommitted.
2. Hive, migration, languages, bundled fonts.
3. New look and screens, onboarding, Settings.
4. Hindi text and contact details in PDFs, saved previews.
5. Icon, splash, generating animation.
6. Rating and ads.

Keep GetX for state, navigation and translations; no new framework. Building adds four packages (`hive_ce`, `hive_ce_flutter`, `google_mobile_ads`, `in_app_review`) and font files from Google Fonts (free licence, about 3 MB).

## Left to the builder
Exact spacing, Hindi wording (the owner should read it through), icon drawing, animation details, file structure.
