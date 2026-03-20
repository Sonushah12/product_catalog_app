import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../view/full_screen_viewer.dart';

class BeforeAfterComparison extends StatefulWidget {
  final Uint8List originalBytes;
  final Uint8List? generatedBytes;
  final String? generatedUrl;

  const BeforeAfterComparison({
    super.key,
    required this.originalBytes,
    this.generatedBytes,
    this.generatedUrl,
  });

  @override
  State<BeforeAfterComparison> createState() => _BeforeAfterComparisonState();
}

class _BeforeAfterComparisonState extends State<BeforeAfterComparison>
    with SingleTickerProviderStateMixin {
  bool _showingSideBySide = true;
  late AnimationController _switchAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _switchAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300))
      ..forward();
    _fadeAnim = CurvedAnimation(parent: _switchAnim, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _switchAnim.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _showingSideBySide = !_showingSideBySide);
    _switchAnim.reset();
    _switchAnim.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.compare_rounded,
                    color: AppTheme.primary, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Before & After',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                          fontSize: 15)),
                ),
                // Tap hint
                const Text('Tap image to fullscreen',
                    style: TextStyle(
                        color: AppTheme.textSecondary, fontSize: 11)),
                const SizedBox(width: 8),
                _ViewModeToggle(
                    isSideBySide: _showingSideBySide, onToggle: _toggle),
              ],
            ),
            const SizedBox(height: 12),
            FadeTransition(
              opacity: _fadeAnim,
              child: _showingSideBySide
                  ? _SideBySide(
                originalBytes: widget.originalBytes,
                generatedBytes: widget.generatedBytes,
                generatedUrl: widget.generatedUrl,
              )
                  : _Stacked(
                originalBytes: widget.originalBytes,
                generatedBytes: widget.generatedBytes,
                generatedUrl: widget.generatedUrl,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Side by side ────────────────────────────────────────────────────────────

class _SideBySide extends StatelessWidget {
  final Uint8List originalBytes;
  final Uint8List? generatedBytes;
  final String? generatedUrl;
  const _SideBySide(
      {required this.originalBytes, this.generatedBytes, this.generatedUrl});

  @override
  Widget build(BuildContext context) {
    const h = AppDimensions.resultImageHeight * 0.65;
    return Row(
      children: [
        Expanded(
          child: _Panel(
            label: AppStrings.beforeLabel,
            labelColor: AppTheme.textSecondary,
            onTap: () => FullScreenImageViewer.open(context,
                imageBytes: originalBytes, label: 'Original Product'),
            child: _MemoryImg(bytes: originalBytes, height: h),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(
                color: AppTheme.primary.withOpacity(0.3), blurRadius: 8)],
          ),
          child: const Icon(Icons.arrow_forward_rounded,
              color: Colors.white, size: 14),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _Panel(
            label: AppStrings.afterLabel,
            labelColor: AppTheme.primary,
            onTap: generatedBytes != null
                ? () => FullScreenImageViewer.open(context,
                imageBytes: generatedBytes!,
                label: 'AI Generated Catalog')
                : null,
            child: _GeneratedImg(
                bytes: generatedBytes, url: generatedUrl, height: h),
          ),
        ),
      ],
    );
  }
}

// ── Stacked ─────────────────────────────────────────────────────────────────

class _Stacked extends StatelessWidget {
  final Uint8List originalBytes;
  final Uint8List? generatedBytes;
  final String? generatedUrl;
  const _Stacked(
      {required this.originalBytes, this.generatedBytes, this.generatedUrl});

  @override
  Widget build(BuildContext context) {
    const h = AppDimensions.resultImageHeight * 0.6;
    return Column(
      children: [
        _Panel(
          label: AppStrings.beforeLabel,
          labelColor: AppTheme.textSecondary,
          onTap: () => FullScreenImageViewer.open(context,
              imageBytes: originalBytes, label: 'Original Product'),
          child: _MemoryImg(bytes: originalBytes, height: h),
        ),
        const SizedBox(height: 8),
        Container(
          height: 30,
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.auto_awesome, size: 13, color: AppTheme.primary),
              SizedBox(width: 6),
              Text('AI Generated',
                  style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12)),
              SizedBox(width: 6),
              Icon(Icons.arrow_downward_rounded,
                  size: 13, color: AppTheme.primary),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _Panel(
          label: AppStrings.afterLabel,
          labelColor: AppTheme.primary,
          onTap: generatedBytes != null
              ? () => FullScreenImageViewer.open(context,
              imageBytes: generatedBytes!,
              label: 'AI Generated Catalog')
              : null,
          child: _GeneratedImg(
              bytes: generatedBytes, url: generatedUrl, height: h),
        ),
      ],
    );
  }
}

// ── Panel with tap-to-fullscreen ─────────────────────────────────────────────

class _Panel extends StatelessWidget {
  final String label;
  final Color labelColor;
  final Widget child;
  final VoidCallback? onTap;

  const _Panel({
    required this.label,
    required this.labelColor,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
              child: child),
          // Label badge
          Positioned(
            top: 8, left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11)),
            ),
          ),
          // Fullscreen icon hint
          if (onTap != null)
            Positioned(
              bottom: 8, right: 8,
              child: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.fullscreen_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Image widgets ────────────────────────────────────────────────────────────

class _MemoryImg extends StatelessWidget {
  final Uint8List bytes;
  final double height;
  const _MemoryImg({required this.bytes, required this.height});

  @override
  Widget build(BuildContext context) => Image.memory(
    bytes,
    width: double.infinity,
    height: height,
    fit: BoxFit.cover,
    gaplessPlayback: true,
  );
}

class _GeneratedImg extends StatelessWidget {
  final Uint8List? bytes;
  final String? url;
  final double height;
  const _GeneratedImg({this.bytes, this.url, required this.height});

  @override
  Widget build(BuildContext context) {
    if (bytes != null && bytes!.isNotEmpty) {
      return Image.memory(bytes!,
          width: double.infinity,
          height: height,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => _ErrorBox(height: height));
    }
    if (url != null && url!.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: url!,
        width: double.infinity,
        height: height,
        fit: BoxFit.cover,
        placeholder: (_, __) => _Shimmer(height: height),
        errorWidget: (_, __, ___) => _ErrorBox(height: height),
      );
    }
    return _Shimmer(height: height);
  }
}

class _Shimmer extends StatelessWidget {
  final double height;
  const _Shimmer({required this.height});
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: Colors.grey.shade200,
    highlightColor: Colors.grey.shade100,
    child: Container(
        width: double.infinity, height: height, color: Colors.white),
  );
}

class _ErrorBox extends StatelessWidget {
  final double height;
  const _ErrorBox({required this.height});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: height,
    color: Colors.grey.shade100,
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.broken_image_rounded,
            color: AppTheme.textSecondary, size: 28),
        SizedBox(height: 6),
        Text('Could not load',
            style:
            TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
      ],
    ),
  );
}

class _ViewModeToggle extends StatelessWidget {
  final bool isSideBySide;
  final VoidCallback onToggle;
  const _ViewModeToggle(
      {required this.isSideBySide, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSideBySide
                  ? Icons.view_column_rounded
                  : Icons.view_stream_rounded,
              size: 14,
              color: AppTheme.primary,
            ),
            const SizedBox(width: 4),
            Text(isSideBySide ? 'Split' : 'Stack',
                style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }
}