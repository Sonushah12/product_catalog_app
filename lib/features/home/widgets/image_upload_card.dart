import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../controller/home_controller.dart';

/// Card widget for uploading/displaying the source product image.
/// Uses Image.memory(bytes) — works on web, mobile, and desktop.
/// Image.file() is NOT used because it crashes on Flutter Web.
class ImageUploadCard extends StatelessWidget {
  final HomeController controller;

  const ImageUploadCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          icon: Icons.image_outlined,
          title: AppStrings.uploadTitle,
          subtitle: AppStrings.uploadSubtitle,
        ),
        const SizedBox(height: AppDimensions.paddingSM),
        Obx(() => AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: animation, child: child),
          ),
          child: controller.hasImage
              ? _ImagePreview(
            key: const ValueKey('preview'),
            controller: controller,
          )
              : _UploadPlaceholder(
            key: const ValueKey('placeholder'),
            controller: controller,
          ),
        )),
      ],
    );
  }
}

/// Upload placeholder shown when no image is selected.
class _UploadPlaceholder extends StatelessWidget {
  final HomeController controller;

  const _UploadPlaceholder({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => controller.showImageSourceSheet(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: AppDimensions.imageUploadHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLG),
          border: Border.all(
            color: AppTheme.primary.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primary.withOpacity(0.15),
                    AppTheme.primaryLight.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_photo_alternate_outlined,
                size: 32,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tap to add product image',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'JPEG, PNG up to 10MB',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _QuickActionChip(
                  icon: Icons.photo_library_rounded,
                  label: 'Gallery',
                  onTap: controller.pickFromGallery,
                ),
                const SizedBox(width: 12),
                _QuickActionChip(
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  onTap: controller.pickFromCamera,
                  color: AppTheme.secondary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Image preview shown after the user selects/captures a photo.
///
/// KEY FIX: Uses Image.memory(selectedBytes) instead of Image.file(selectedImage).
/// - selectedImage (dart:io File) does NOT exist in HomeController anymore
/// - selectedBytes (Uint8List) is the correct field — works on all platforms
class _ImagePreview extends StatelessWidget {
  final HomeController controller;

  const _ImagePreview({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    // Read bytes from controller — this is the ONLY image field now
    final Uint8List? bytes = controller.selectedBytes.value;

    if (bytes == null) return const SizedBox.shrink();

    return Stack(
      children: [
        // ── Image.memory works on web + mobile + desktop ─────────────────
        ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLG),
          child: Image.memory(
            bytes,                              // ← Uint8List, not File
            width: double.infinity,
            height: AppDimensions.imageUploadHeight,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        ),

        // ── Bottom gradient overlay ──────────────────────────────────────
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            height: 80,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppDimensions.radiusLG),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.6),
                ],
              ),
            ),
          ),
        ),

        // ── Change image button ──────────────────────────────────────────
        Positioned(
          bottom: 12,
          right: 12,
          child: GestureDetector(
            onTap: () => controller.showImageSourceSheet(context),
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swap_horiz_rounded,
                      size: 16, color: AppTheme.primary),
                  SizedBox(width: 4),
                  Text(
                    AppStrings.changeImage,
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── "Image Ready" badge ──────────────────────────────────────────
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.success,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 12, color: Colors.white),
                SizedBox(width: 4),
                Text(
                  'Image Ready',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppTheme.primary,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable section title widget with an icon and subtitle.
class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }
}