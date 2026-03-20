import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Catalog Layout Options
// ─────────────────────────────────────────────────────────────────────────────

enum CatalogLayout {
  bottomBanner,   // Dark gradient banner at bottom with title + price
  topBadge,       // Brand badge at top-left + title at bottom
  sideBySideText, // Image left, text panel right (landscape)
  minimal,        // Small title only, very clean
  luxury,         // Centered title overlay, elegant typography
}

class CatalogTextConfig {
  final String productName;
  final String? brandName;
  final String? tagline;
  final String? price;
  final CatalogLayout layout;

  const CatalogTextConfig({
    required this.productName,
    this.brandName,
    this.tagline,
    this.price,
    this.layout = CatalogLayout.bottomBanner,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// CatalogImageComposer
//
// Composites text/labels onto the AI-generated image using Flutter Canvas.
// Returns a new Uint8List PNG with the text baked in.
// ─────────────────────────────────────────────────────────────────────────────

class CatalogImageComposer {
  /// Draws catalog text overlay onto [imageBytes] and returns new PNG bytes.
  static Future<Uint8List> compose({
    required Uint8List imageBytes,
    required CatalogTextConfig config,
  }) async {
    // Decode the source image
    final codec = await ui.instantiateImageCodec(imageBytes);
    final frame = await codec.getNextFrame();
    final srcImage = frame.image;

    final width  = srcImage.width.toDouble();
    final height = srcImage.height.toDouble();

    // Create a canvas to draw on
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder,
        Rect.fromLTWH(0, 0, width, height));

    // Draw the original image
    canvas.drawImage(srcImage, Offset.zero, Paint());

    // Draw the text overlay based on layout
    switch (config.layout) {
      case CatalogLayout.bottomBanner:
        _drawBottomBanner(canvas, width, height, config);
        break;
      case CatalogLayout.topBadge:
        _drawTopBadge(canvas, width, height, config);
        break;
      case CatalogLayout.minimal:
        _drawMinimal(canvas, width, height, config);
        break;
      case CatalogLayout.luxury:
        _drawLuxury(canvas, width, height, config);
        break;
      case CatalogLayout.sideBySideText:
        _drawSideBySideText(canvas, width, height, config);
        break;
    }

    // Rasterize to image
    final picture   = recorder.endRecording();
    final finalImg  = await picture.toImage(
        srcImage.width, srcImage.height);
    final byteData  = await finalImg.toByteData(
        format: ui.ImageByteFormat.png);

    srcImage.dispose();
    finalImg.dispose();

    return byteData!.buffer.asUint8List();
  }

  // ── Layout: Bottom Banner ─────────────────────────────────────────────────
  // Dark gradient at bottom with brand, product name, price

  static void _drawBottomBanner(
      Canvas canvas, double w, double h, CatalogTextConfig c) {
    final bannerHeight = h * 0.28;

    // Gradient overlay
    final gradientRect = Rect.fromLTWH(0, h - bannerHeight, w, bannerHeight);
    final gradient = ui.Gradient.linear(
      Offset(0, h - bannerHeight),
      Offset(0, h),
      [Colors.transparent, Colors.black.withOpacity(0.85)],
    );
    canvas.drawRect(gradientRect, Paint()..shader = gradient);

    double y = h - bannerHeight + 16;

    // Brand name (small, uppercase, letter-spaced)
    if (c.brandName != null) {
      _drawText(
        canvas,
        text: c.brandName!.toUpperCase(),
        x: 20, y: y,
        fontSize: w * 0.04,
        color: Colors.white70,
        fontWeight: FontWeight.w300,
        letterSpacing: 3.0,
      );
      y += w * 0.055;
    }

    // Product name (large, bold)
    _drawText(
      canvas,
      text: c.productName,
      x: 20, y: y,
      fontSize: w * 0.072,
      color: Colors.white,
      fontWeight: FontWeight.w700,
      maxWidth: c.price != null ? w * 0.65 : w - 40,
    );

    // Price (right-aligned)
    if (c.price != null) {
      _drawText(
        canvas,
        text: c.price!,
        x: w - 20, y: y + 4,
        fontSize: w * 0.065,
        color: Colors.white,
        fontWeight: FontWeight.w800,
        align: TextAlign.right,
      );
    }

    y += w * 0.09;

    // Tagline
    if (c.tagline != null) {
      _drawText(
        canvas,
        text: c.tagline!,
        x: 20, y: y,
        fontSize: w * 0.038,
        color: Colors.white60,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
      );
    }
  }

  // ── Layout: Top Badge ─────────────────────────────────────────────────────
  // Brand pill badge at top-left, title at bottom

  static void _drawTopBadge(
      Canvas canvas, double w, double h, CatalogTextConfig c) {
    // Brand badge pill
    if (c.brandName != null) {
      final badgePad = w * 0.03;
      final badgeH = w * 0.08;

      // Measure text width
      final tp = _buildTextPainter(
        c.brandName!.toUpperCase(),
        fontSize: w * 0.038,
        color: Colors.white,
        fontWeight: FontWeight.w600,
        letterSpacing: 2.0,
      );
      tp.layout();

      final badgeW = tp.width + badgePad * 2;

      // Pill background
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(16, 16, badgeW, badgeH),
          Radius.circular(badgeH / 2),
        ),
        Paint()..color = AppTheme.primary.withOpacity(0.9),
      );

      // Brand text in pill
      tp.paint(canvas, Offset(16 + badgePad, 16 + (badgeH - tp.height) / 2));
    }

    // Bottom title block
    final bottomH = h * 0.18;
    final gradRect = Rect.fromLTWH(0, h - bottomH, w, bottomH);
    canvas.drawRect(
      gradRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, h - bottomH),
          Offset(0, h),
          [Colors.transparent, Colors.black.withOpacity(0.8)],
        ),
    );

    // Product name
    _drawText(
      canvas,
      text: c.productName,
      x: 20, y: h - bottomH + 12,
      fontSize: w * 0.068,
      color: Colors.white,
      fontWeight: FontWeight.w700,
      maxWidth: w - 40,
    );

    // Price line
    if (c.price != null) {
      _drawText(
        canvas,
        text: c.price!,
        x: 20, y: h - bottomH + 12 + w * 0.085,
        fontSize: w * 0.045,
        color: const Color(0xFFFFD700), // gold
        fontWeight: FontWeight.w700,
      );
    }
  }

  // ── Layout: Minimal ───────────────────────────────────────────────────────
  // Very clean — small semi-transparent bar at very bottom

  static void _drawMinimal(
      Canvas canvas, double w, double h, CatalogTextConfig c) {
    final barH = h * 0.10;

    // Subtle frosted bar
    canvas.drawRect(
      Rect.fromLTWH(0, h - barH, w, barH),
      Paint()..color = Colors.black.withOpacity(0.55),
    );

    // Thin top border line
    canvas.drawLine(
      Offset(0, h - barH),
      Offset(w, h - barH),
      Paint()
        ..color = Colors.white.withOpacity(0.15)
        ..strokeWidth = 1,
    );

    // Product name centered
    _drawText(
      canvas,
      text: c.productName,
      x: w / 2, y: h - barH + (barH - w * 0.05) / 2,
      fontSize: w * 0.048,
      color: Colors.white,
      fontWeight: FontWeight.w600,
      align: TextAlign.center,
      maxWidth: w - 40,
    );

    // Price right-aligned
    if (c.price != null) {
      _drawText(
        canvas,
        text: c.price!,
        x: w - 16, y: h - barH + (barH - w * 0.045) / 2,
        fontSize: w * 0.045,
        color: Colors.white,
        fontWeight: FontWeight.w700,
        align: TextAlign.right,
      );
    }
  }

  // ── Layout: Luxury ────────────────────────────────────────────────────────
  // Centered title with elegant thin lines, gold accents

  static void _drawLuxury(
      Canvas canvas, double w, double h, CatalogTextConfig c) {
    // Bottom panel
    final panelH = h * 0.22;
    canvas.drawRect(
      Rect.fromLTWH(0, h - panelH, w, panelH),
      Paint()..color = Colors.black.withOpacity(0.75),
    );

    // Decorative top line
    canvas.drawLine(
      Offset(w * 0.2, h - panelH),
      Offset(w * 0.8, h - panelH),
      Paint()
        ..color = const Color(0xFFD4AF37) // gold
        ..strokeWidth = 1.5,
    );

    double y = h - panelH + 14;

    // Brand name — thin, spaced
    if (c.brandName != null) {
      _drawText(
        canvas,
        text: c.brandName!.toUpperCase(),
        x: w / 2, y: y,
        fontSize: w * 0.032,
        color: const Color(0xFFD4AF37),
        fontWeight: FontWeight.w300,
        letterSpacing: 5.0,
        align: TextAlign.center,
        maxWidth: w - 40,
      );
      y += w * 0.05;
    }

    // Product name
    _drawText(
      canvas,
      text: c.productName.toUpperCase(),
      x: w / 2, y: y,
      fontSize: w * 0.058,
      color: Colors.white,
      fontWeight: FontWeight.w700,
      letterSpacing: 2.0,
      align: TextAlign.center,
      maxWidth: w - 40,
    );
    y += w * 0.075;

    // Decorative line
    canvas.drawLine(
      Offset(w * 0.35, y),
      Offset(w * 0.65, y),
      Paint()
        ..color = Colors.white30
        ..strokeWidth = 0.8,
    );
    y += 10;

    // Tagline or price
    if (c.tagline != null) {
      _drawText(
        canvas,
        text: c.tagline!,
        x: w / 2, y: y,
        fontSize: w * 0.032,
        color: Colors.white60,
        fontWeight: FontWeight.w300,
        letterSpacing: 1.5,
        align: TextAlign.center,
        maxWidth: w - 60,
      );
    } else if (c.price != null) {
      _drawText(
        canvas,
        text: c.price!,
        x: w / 2, y: y,
        fontSize: w * 0.040,
        color: const Color(0xFFD4AF37),
        fontWeight: FontWeight.w600,
        align: TextAlign.center,
      );
    }
  }

  // ── Layout: Side by Side Text ──────────────────────────────────────────────

  static void _drawSideBySideText(
      Canvas canvas, double w, double h, CatalogTextConfig c) {
    // Right panel background (40% width)
    final panelX = w * 0.6;
    canvas.drawRect(
      Rect.fromLTWH(panelX, 0, w * 0.4, h),
      Paint()..color = Colors.white.withOpacity(0.92),
    );

    double y = h * 0.2;
    final textX = panelX + 16;
    final maxW = w * 0.4 - 32;

    if (c.brandName != null) {
      _drawText(canvas,
        text: c.brandName!.toUpperCase(),
        x: textX, y: y,
        fontSize: w * 0.028,
        color: AppTheme.primary,
        fontWeight: FontWeight.w600,
        letterSpacing: 2.0,
        maxWidth: maxW,
      );
      y += w * 0.045;
    }

    _drawText(canvas,
      text: c.productName,
      x: textX, y: y,
      fontSize: w * 0.055,
      color: Colors.black87,
      fontWeight: FontWeight.w800,
      maxWidth: maxW,
    );
    y += w * 0.075;

    if (c.tagline != null) {
      _drawText(canvas,
        text: c.tagline!,
        x: textX, y: y,
        fontSize: w * 0.032,
        color: Colors.black54,
        fontWeight: FontWeight.w400,
        maxWidth: maxW,
      );
      y += w * 0.06;
    }

    if (c.price != null) {
      _drawText(canvas,
        text: c.price!,
        x: textX, y: y,
        fontSize: w * 0.048,
        color: AppTheme.primary,
        fontWeight: FontWeight.w800,
        maxWidth: maxW,
      );
    }
  }

  // ── Text Drawing Helpers ──────────────────────────────────────────────────

  static void _drawText(
      Canvas canvas, {
        required String text,
        required double x,
        required double y,
        required double fontSize,
        required Color color,
        required FontWeight fontWeight,
        TextAlign align = TextAlign.left,
        double? maxWidth,
        double letterSpacing = 0,
      }) {
    final tp = _buildTextPainter(
      text,
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
    );

    tp.layout(maxWidth: maxWidth ?? double.infinity);

    double dx = x;
    if (align == TextAlign.center) {
      dx = x - tp.width / 2;
    } else if (align == TextAlign.right) {
      dx = x - tp.width;
    }

    tp.paint(canvas, Offset(dx, y));
  }

  static TextPainter _buildTextPainter(
      String text, {
        required double fontSize,
        required Color color,
        required FontWeight fontWeight,
        double letterSpacing = 0,
      }) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          color: color,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          // Shadow for readability on any background
          shadows: [
            Shadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 4,
              offset: const Offset(1, 1),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CatalogComposerWidget
//
// UI widget that lets users pick layout and enter catalog text,
// then composites it onto the generated image.
// ─────────────────────────────────────────────────────────────────────────────

class CatalogComposerSheet extends StatefulWidget {
  final Uint8List imageBytes;
  final void Function(Uint8List composedBytes) onComposed;

  const CatalogComposerSheet({
    super.key,
    required this.imageBytes,
    required this.onComposed,
  });

  static Future<void> show(
      BuildContext context, {
        required Uint8List imageBytes,
        required void Function(Uint8List) onComposed,
      }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CatalogComposerSheet(
        imageBytes: imageBytes,
        onComposed: onComposed,
      ),
    );
  }

  @override
  State<CatalogComposerSheet> createState() => _CatalogComposerSheetState();
}

class _CatalogComposerSheetState extends State<CatalogComposerSheet> {
  final _productCtrl  = TextEditingController(text: 'Product Name');
  final _brandCtrl    = TextEditingController(text: 'BRAND');
  final _taglineCtrl  = TextEditingController(text: 'Premium Quality');
  final _priceCtrl    = TextEditingController(text: '\$99.99');

  CatalogLayout _layout = CatalogLayout.bottomBanner;
  bool _isComposing = false;

  // Preview of composed image
  Uint8List? _preview;

  @override
  void initState() {
    super.initState();
    _generatePreview();
  }

  @override
  void dispose() {
    _productCtrl.dispose();
    _brandCtrl.dispose();
    _taglineCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _generatePreview() async {
    if (_isComposing) return;
    setState(() => _isComposing = true);

    try {
      final composed = await CatalogImageComposer.compose(
        imageBytes: widget.imageBytes,
        config: CatalogTextConfig(
          productName: _productCtrl.text.trim().isEmpty
              ? 'Product Name'
              : _productCtrl.text.trim(),
          brandName: _brandCtrl.text.trim().isEmpty
              ? null
              : _brandCtrl.text.trim(),
          tagline: _taglineCtrl.text.trim().isEmpty
              ? null
              : _taglineCtrl.text.trim(),
          price: _priceCtrl.text.trim().isEmpty
              ? null
              : _priceCtrl.text.trim(),
          layout: _layout,
        ),
      );
      if (mounted) setState(() { _preview = composed; _isComposing = false; });
    } catch (e) {
      debugPrint('[Composer] Error: $e');
      if (mounted) setState(() => _isComposing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            const SizedBox(height: 8),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 12),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Text('Add Catalog Text',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary)),
                  const Spacer(),
                  TextButton(
                    onPressed: _generatePreview,
                    child: const Text('Preview'),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(20),
                children: [
                  // ── Preview ──────────────────────────────────────────
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _isComposing
                        ? Container(
                      height: 220,
                      color: Colors.grey.shade100,
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
                        : _preview != null
                        ? Image.memory(_preview!,
                        height: 220, fit: BoxFit.cover,
                        width: double.infinity)
                        : Container(height: 220, color: Colors.grey.shade100),
                  ),
                  const SizedBox(height: 20),

                  // ── Layout picker ─────────────────────────────────────
                  const Text('Layout Style',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: CatalogLayout.values.map((l) {
                        final selected = _layout == l;
                        return GestureDetector(
                          onTap: () {
                            setState(() => _layout = l);
                            _generatePreview();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.primary.withOpacity(0.07),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.primary.withOpacity(0.2),
                              ),
                            ),
                            child: Text(
                              _layoutLabel(l),
                              style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : AppTheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Text fields ───────────────────────────────────────
                  _Field(label: 'Product Name *',
                      controller: _productCtrl,
                      onChanged: (_) => _generatePreview()),
                  _Field(label: 'Brand Name',
                      controller: _brandCtrl,
                      onChanged: (_) => _generatePreview()),
                  _Field(label: 'Tagline',
                      controller: _taglineCtrl,
                      onChanged: (_) => _generatePreview()),
                  _Field(label: 'Price (e.g. \$99.99)',
                      controller: _priceCtrl,
                      onChanged: (_) => _generatePreview()),

                  const SizedBox(height: 24),

                  // ── Apply button ──────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _preview == null
                          ? null
                          : () {
                        widget.onComposed(_preview!);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.check_rounded, size: 20),
                      label: const Text('Apply to Image',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _layoutLabel(CatalogLayout l) {
    switch (l) {
      case CatalogLayout.bottomBanner:   return 'Bottom Banner';
      case CatalogLayout.topBadge:       return 'Top Badge';
      case CatalogLayout.minimal:        return 'Minimal';
      case CatalogLayout.luxury:         return 'Luxury';
      case CatalogLayout.sideBySideText: return 'Side Panel';
    }
  }
}

// ── Simple text field widget ──────────────────────────────────────────────

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _Field({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12)),
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}