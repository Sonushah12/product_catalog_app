import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../view/full_screen_viewer.dart';

/// 2×2 selectable grid — tap opens fullscreen viewer.
class ResultImageGrid extends StatelessWidget {
  final List<String> imageUrls;
  final List<Uint8List?> decodedImages;
  final int selectedIndex;
  final ValueChanged<int> onImageSelected;

  const ResultImageGrid({
    super.key,
    required this.imageUrls,
    required this.decodedImages,
    required this.selectedIndex,
    required this.onImageSelected,
  });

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
                const Icon(Icons.grid_view_rounded,
                    color: AppTheme.primary, size: 20),
                const SizedBox(width: 8),
                const Text('All Generated Images',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                        fontSize: 15)),
                const Spacer(),
                const Text('Tap = select  •  Long press = fullscreen',
                    style: TextStyle(
                        color: AppTheme.textSecondary, fontSize: 10)),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.0,
              ),
              itemCount: imageUrls.length,
              itemBuilder: (ctx, i) {
                final bytes =
                i < decodedImages.length ? decodedImages[i] : null;
                return _GridTile(
                  bytes: bytes,
                  url: imageUrls[i],
                  index: i,
                  total: imageUrls.length,
                  isSelected: selectedIndex == i,
                  onTap: () => onImageSelected(i),
                  onLongPress: bytes != null
                      ? () => FullScreenImageViewer.open(
                    ctx,
                    imageBytes: bytes,
                    label: 'Generated Image',
                    indexLabel:
                    '${i + 1} / ${imageUrls.length}',
                  )
                      : null,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _GridTile extends StatelessWidget {
  final Uint8List? bytes;
  final String url;
  final int index;
  final int total;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _GridTile({
    required this.bytes,
    required this.url,
    required this.index,
    required this.total,
    required this.isSelected,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.transparent,
            width: 3,
          ),
          boxShadow: isSelected
              ? [BoxShadow(
              color: AppTheme.primary.withOpacity(0.3),
              blurRadius: 12,
              spreadRadius: 1)]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
              isSelected
                  ? AppDimensions.radiusMD - 3
                  : AppDimensions.radiusMD),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildImage(),

              // Selected tint
              if (isSelected)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.primary.withOpacity(0.15),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),

              // Index / check badge (top-left)
              Positioned(
                top: 6, left: 6,
                child: Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primary
                        : Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isSelected
                        ? const Icon(Icons.check_rounded,
                        size: 12, color: Colors.white)
                        : Text('${index + 1}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 11)),
                  ),
                ),
              ),

              // Fullscreen icon hint (bottom-right)
              if (bytes != null)
                Positioned(
                  bottom: 6, right: 6,
                  child: Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.fullscreen_rounded,
                        color: Colors.white, size: 14),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (bytes != null && bytes!.isNotEmpty) {
      return Image.memory(bytes!, fit: BoxFit.cover, gaplessPlayback: true);
    }
    if (url.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, __) => Shimmer.fromColors(
          baseColor: Colors.grey.shade200,
          highlightColor: Colors.grey.shade100,
          child: Container(color: Colors.white),
        ),
        errorWidget: (_, __, ___) => Container(
          color: Colors.grey.shade100,
          child: const Icon(Icons.broken_image_rounded,
              color: AppTheme.textSecondary),
        ),
      );
    }
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade100,
      child: Container(color: Colors.white),
    );
  }
}