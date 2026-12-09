# Catalog Maker — Design

## Why
Small Indian sellers (garments, jewelry, gifts) share products on WhatsApp with messy photos and no branding. Sellers told the owner their photos look bad. Goal: a seller makes a branded PDF catalog in under 5 minutes and sends it on WhatsApp. This is the MVP for the 90-day plan (₹299–499/month, 60–100 payers).

## Goals
- Save the shop's brand once: shop name, WhatsApp number, logo, brand colour.
- Add products: photo (camera or gallery), name, price, optional one-line description.
- "Clean background" on a product photo: cut out the product and put it on white. **The product pixels are never changed.** The original photo is kept, so the seller can undo.
- Choose one of 3 templates and export a PDF:
  - **Grid**: 4 products per page (2×2).
  - **List**: 1 product per row, with the description.
  - **Showcase**: 1 large product per page.
- Every PDF has a cover (logo, shop name, WhatsApp number) and the brand colour on headers and prices. Prices show ₹.
- Share the PDF through the Android share sheet (WhatsApp included).

## Non-goals (v1)
Login, payments, cloud sync, free tier with a watermark, AI-written descriptions, Hindi UI, iOS/web, product categories, reordering products.

## Anti-goals
- Any feature that makes a product look different from the real item.
- Any API key inside the app.

## Approaches considered
- **A. Rework this repo** (chosen): keep the GetX structure, theme, constants and image-picking pattern. Delete the AI repaint feature. Fastest path.
- B. Fresh project: clean history, but it rebuilds working screens (about a week more).
- C. Web app: no install needed, but on-device background removal doesn't work in a browser, so it would need a paid server API.

## How (decided)
- Flutter, Android only, GetX (already in use).
- Data stays on the phone: one JSON file in the app documents folder, with product images copied into that folder. No Firebase in v1, because it needs the owner's own Google project and the plan says to skip accounts.
- Background removal: Google ML Kit Subject Segmentation, which runs on the device and is free. It needs minSdk 24 and downloads its model through Play services the first time.
- PDF: the `pdf` package builds the pages. `printing` shows the preview and shares the file, so `share_plus` isn't needed.
- ₹ font: Noto Sans, loaded through `printing`'s Google Fonts helper and cached after the first download. If the phone is offline, fall back to the built-in font and write "Rs.".

## Screens
1. **Products** (home): list of products with thumbnail, name and price; + button; tap to edit; swipe to delete. App bar has Brand and an "Make catalog" button.
2. **Brand**: name, WhatsApp number, logo picker, 8 colour swatches.
3. **Product edit**: photo, "Clean background" / "Undo", name, price, description, Save.
4. **Catalog**: template picker (3 chips) above a live PDF preview; Share button.

## Removed
Cloudflare service (both `api_service.dart` files, including the leaked token), the result screen, before/after, full-screen viewer, prompt input, generate button, catalog_composer, duplicate theme and routes, and the packages dio, cached_network_image, shimmer, lottie and gal.

## Left to the builder
Exact spacing and fonts on screens, colour swatch values, thumbnail sizes, PDF margins.
