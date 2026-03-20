import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../widgets/catalog_composer.dart';
import '../widgets/result_image_grid.dart';
import '../widgets/before_after_comparison.dart';
import 'full_screen_viewer.dart';


class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  List<String> outputUrls = [];
  Uint8List? imageBytes;
  String prompt = '';
  bool _hasValidData = false;

  List<Uint8List?> decodedImages = [];

  // Tracks which images have had text composed onto them
  // key = index, value = composed Uint8List
  final Map<int, Uint8List> _composedImages = {};

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  int _selectedImageIndex = 0;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic));

    _loadArguments();
    _animController.forward();
  }

  void _loadArguments() {
    try {
      final args = Get.arguments;
      if (args == null) { _hasValidData = false; return; }

      final map = args as Map<String, dynamic>;
      outputUrls = List<String>.from(map['outputUrls'] ?? []);
      imageBytes = map['imageBytes'] as Uint8List?;
      prompt     = (map['prompt'] as String?) ?? '';

      decodedImages = outputUrls.map(_decodeUrl).toList();
      _hasValidData = decodedImages.isNotEmpty &&
          decodedImages.any((b) => b != null) &&
          imageBytes != null;

      debugPrint('[Result] outputUrls=${outputUrls.length} '
          'decoded=${decodedImages.where((b) => b != null).length}');
    } catch (e) {
      debugPrint('[Result] args error: $e');
      _hasValidData = false;
    }
  }

  Uint8List? _decodeUrl(String url) {
    try {
      if (url.startsWith('data:')) {
        final comma = url.indexOf(',');
        if (comma == -1) return null;
        return base64Decode(url.substring(comma + 1));
      }
      return null;
    } catch (e) {
      debugPrint('[Result] decode error: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // Returns the bytes to display for the current index:
  // composed version if text was added, otherwise decoded AI image
  Uint8List? _displayBytes(int index) {
    return _composedImages[index] ?? decodedImages[index];
  }

  // Opens the catalog text composer for the selected image
  void _openComposer(int index) {
    final bytes = _displayBytes(index);
    if (bytes == null) return;

    CatalogComposerSheet.show(
      context,
      imageBytes: bytes,
      onComposed: (composed) {
        setState(() => _composedImages[index] = composed);
        debugPrint('[Result] Text composed for image $index '
            '— ${composed.length} bytes');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasValidData) return _buildErrorState();

    final theme = Theme.of(context);
    final selectedBytes = _displayBytes(_selectedImageIndex);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _buildHeader(theme)),
                SliverToBoxAdapter(child: _buildSuccessBadge()),

                // Before / After comparison
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.paddingMD),
                    child: BeforeAfterComparison(
                      originalBytes: imageBytes!,
                      generatedBytes: selectedBytes,
                      generatedUrl: selectedBytes == null &&
                          _selectedImageIndex < outputUrls.length
                          ? outputUrls[_selectedImageIndex]
                          : null,
                    ),
                  ),
                ),

                const SliverToBoxAdapter(
                    child: SizedBox(height: AppDimensions.paddingMD)),

                // ── Add Text to Image button ────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.paddingMD),
                    child: _buildTextOverlayButton(selectedBytes),
                  ),
                ),

                const SliverToBoxAdapter(
                    child: SizedBox(height: AppDimensions.paddingMD)),

                // Generated images grid
                if (decodedImages.length > 1)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.paddingMD),
                      child: ResultImageGrid(
                        imageUrls: outputUrls,
                        decodedImages: List.generate(
                          decodedImages.length,
                              (i) => _displayBytes(i),
                        ),
                        selectedIndex: _selectedImageIndex,
                        onImageSelected: (i) =>
                            setState(() => _selectedImageIndex = i),
                      ),
                    ),
                  ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.paddingMD),
                    child: _buildPromptCard(theme),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppDimensions.paddingMD,
                        0,
                        AppDimensions.paddingMD,
                        AppDimensions.paddingXL),
                    child: _buildActionButtons(selectedBytes),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Add Text to Image button ────────────────────────────────────────────

  Widget _buildTextOverlayButton(Uint8List? bytes) {
    final hasComposed =
    _composedImages.containsKey(_selectedImageIndex);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withOpacity(0.08),
            AppTheme.primaryLight.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: bytes != null ? () => _openComposer(_selectedImageIndex) : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    hasComposed
                        ? Icons.edit_rounded
                        : Icons.text_fields_rounded,
                    color: AppTheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasComposed
                            ? 'Edit Catalog Text'
                            : 'Add Catalog Text & Title',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        hasComposed
                            ? 'Tap to change product name, brand, price'
                            : 'Add product name, brand, price overlay',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                // "Added" badge
                if (hasComposed)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppTheme.success.withOpacity(0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_rounded,
                            size: 12, color: AppTheme.success),
                        SizedBox(width: 4),
                        Text('Added',
                            style: TextStyle(
                                color: AppTheme.success,
                                fontWeight: FontWeight.w600,
                                fontSize: 11)),
                      ],
                    ),
                  )
                else
                  const Icon(Icons.chevron_right_rounded,
                      color: AppTheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.error.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.image_not_supported_outlined,
                      color: AppTheme.error, size: 36),
                ),
                const SizedBox(height: 24),
                const Text('No Results Found',
                    style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 20)),
                const SizedBox(height: 8),
                const Text(
                  'Something went wrong loading the generated images.\n'
                      'Please go back and try generating again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                      height: 1.5),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: AppDimensions.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () => Get.offAllNamed(AppRoutes.home),
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    label: const Text('Back to Home'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.paddingMD),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.divider),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 18, color: AppTheme.textPrimary),
            ),
          ),
          const SizedBox(width: 12),
          Text(AppStrings.resultTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.5)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.success.withOpacity(0.3)),
            ),
            child: Text('${outputUrls.length} images',
                style: const TextStyle(
                    color: AppTheme.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessBadge() {
    return Container(
      margin: const EdgeInsets.fromLTRB(AppDimensions.paddingMD, 0,
          AppDimensions.paddingMD, AppDimensions.paddingMD),
      padding: const EdgeInsets.all(AppDimensions.paddingMD),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppTheme.success.withOpacity(0.08),
          AppTheme.primary.withOpacity(0.05),
        ]),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        border: Border.all(color: AppTheme.success.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.15),
                shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded,
                color: AppTheme.success, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Generation Complete!',
                    style: TextStyle(
                        color: AppTheme.success,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
                Text(
                  '${outputUrls.length} catalog images generated',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingMD),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.auto_awesome_outlined,
                size: 14, color: AppTheme.primary),
            SizedBox(width: 6),
            Text('Style Prompt Used',
                style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    letterSpacing: 0.5)),
          ]),
          const SizedBox(height: 6),
          Text(prompt.isNotEmpty ? prompt : 'No prompt specified',
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Widget _buildActionButtons(Uint8List? selectedBytes) {
    return Column(
      children: [
        // View fullscreen
        if (selectedBytes != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => FullScreenImageViewer.open(
                  context,
                  imageBytes: selectedBytes,
                  label: 'Catalog Image',
                  indexLabel: '${_selectedImageIndex + 1} / ${outputUrls.length}',
                ),
                icon: const Icon(Icons.fullscreen_rounded, size: 18),
                label: const Text('View Fullscreen'),
              ),
            ),
          ),

        // New generation
        SizedBox(
          width: double.infinity,
          height: AppDimensions.buttonHeight,
          child: ElevatedButton.icon(
            onPressed: () => Get.offAllNamed(AppRoutes.home),
            icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
            label: const Text(AppStrings.newGenerationButton),
          ),
        ),
      ],
    );
  }
}