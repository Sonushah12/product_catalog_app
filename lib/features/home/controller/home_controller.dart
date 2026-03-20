import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../routes/app_routes.dart';

enum GenerationStatus { idle, loading, success, error }

class HomeController extends GetxController {
  final ApiService _apiService = ApiService();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController promptController = TextEditingController();

  // ── Observable state ───────────────────────────────────────────────────────

  /// Raw bytes — works on ALL platforms (web + mobile + desktop)
  final Rx<Uint8List?> selectedBytes = Rx<Uint8List?>(null);

  /// dart:io File — only non-null on mobile/desktop (null on web)
  final Rx<File?> selectedFile = Rx<File?>(null);

  final Rx<GenerationStatus> status =
  Rx<GenerationStatus>(GenerationStatus.idle);
  final RxString errorMessage = ''.obs;
  final RxString currentPrompt = ''.obs;
  final RxInt selectedChipIndex = RxInt(-1);

  // ── Computed ───────────────────────────────────────────────────────────────

  bool get isLoading => status.value == GenerationStatus.loading;
  bool get hasImage  => selectedBytes.value != null;
  bool get hasPrompt => currentPrompt.value.trim().isNotEmpty;
  bool get canGenerate => hasImage && hasPrompt && !isLoading;

  @override
  void onInit() {
    super.onInit();
    promptController.addListener(_onPromptChanged);
  }

  @override
  void onClose() {
    promptController.removeListener(_onPromptChanged);
    promptController.dispose();
    super.onClose();
  }

  // ── Image Selection ────────────────────────────────────────────────────────

  Future<void> pickFromGallery() async => _pickImage(ImageSource.gallery);
  Future<void> pickFromCamera()  async => _pickImage(ImageSource.camera);

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;

      // Always read bytes — works on web + mobile + desktop
      selectedBytes.value = await picked.readAsBytes();

      // On mobile/desktop also keep File for potential multipart upload
      selectedFile.value = kIsWeb ? null : File(picked.path);

      if (status.value == GenerationStatus.error) {
        status.value = GenerationStatus.idle;
      }
    } catch (e) {
      _showError(
        'Could not access '
            '${source == ImageSource.gallery ? 'gallery' : 'camera'}. '
            'Check permissions.',
      );
    }
  }

  // ── Prompt Management ──────────────────────────────────────────────────────

  void selectPromptChip(int index) {
    if (selectedChipIndex.value == index) {
      selectedChipIndex.value = -1;
      promptController.clear();
      currentPrompt.value = '';
    } else {
      selectedChipIndex.value = index;
      final prompt = AppStrings.predefinedPrompts[index];
      promptController.text = prompt;
      currentPrompt.value = prompt;
      promptController.selection = TextSelection.fromPosition(
        TextPosition(offset: prompt.length),
      );
    }
  }

  void _onPromptChanged() {
    currentPrompt.value = promptController.text;
    if (selectedChipIndex.value >= 0) {
      final chipText = AppStrings.predefinedPrompts[selectedChipIndex.value];
      if (promptController.text != chipText) selectedChipIndex.value = -1;
    }
  }

  // ── Generation ─────────────────────────────────────────────────────────────

  Future<void> generateCatalogImages() async {
    if (!hasImage) { _showWarning(AppStrings.errorNoImage); return; }
    if (!hasPrompt) { _showWarning(AppStrings.errorNoPrompt); return; }

    status.value = GenerationStatus.loading;
    errorMessage.value = '';

    final response = await _apiService.generateCatalogImages(
      imageFile:  selectedFile.value,
      imageBytes: selectedBytes.value,
      userPrompt: currentPrompt.value.trim(),
    );

    if (response.isSuccess) {
      status.value = GenerationStatus.success;

      // Guard: bytes must exist before navigating
      final bytes = selectedBytes.value;
      if (bytes == null) {
        status.value = GenerationStatus.error;
        errorMessage.value = 'Image data lost. Please re-select your image.';
        return;
      }

      final Map<String, dynamic> args = {
        'outputUrls': List<String>.from(response.outputUrls),
        'imageBytes': bytes,
        'prompt':     currentPrompt.value.trim(),
      };

      Get.toNamed(AppRoutes.result, arguments: args);

      Future.delayed(const Duration(milliseconds: 500), () {
        status.value = GenerationStatus.idle;
      });
    } else {
      status.value = GenerationStatus.error;
      errorMessage.value = response.error ?? AppStrings.errorGeneral;
    }
  }

  void resetError() {
    status.value = GenerationStatus.idle;
    errorMessage.value = '';
  }

  void resetAll() {
    selectedBytes.value = null;
    selectedFile.value = null;
    promptController.clear();
    currentPrompt.value = '';
    selectedChipIndex.value = -1;
    status.value = GenerationStatus.idle;
    errorMessage.value = '';
  }

  // ── UI Helpers ─────────────────────────────────────────────────────────────

  void _showError(String message) {
    Get.snackbar(AppStrings.errorTitle, message,
        backgroundColor: const Color(0xFFFF4757),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.error_outline, color: Colors.white));
  }

  void _showWarning(String message) {
    Get.snackbar(AppStrings.warningTitle, message,
        backgroundColor: const Color(0xFF2D2B5C),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.warning_amber_outlined, color: Colors.amber));
  }

  void showImageSourceSheet(BuildContext context) {
    Get.bottomSheet(
      _ImageSourceSheet(
        onGalleryTap: () { Get.back(); pickFromGallery(); },
        onCameraTap:  () { Get.back(); pickFromCamera(); },
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }
}

// ── Bottom Sheet ───────────────────────────────────────────────────────────

class _ImageSourceSheet extends StatelessWidget {
  final VoidCallback onGalleryTap;
  final VoidCallback onCameraTap;
  const _ImageSourceSheet(
      {required this.onGalleryTap, required this.onCameraTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 20),
          Text('Select Image Source',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _SourceOption(
                    icon: Icons.photo_library_rounded,
                    label: AppStrings.galleryOption,
                    onTap: onGalleryTap,
                    color: const Color(0xFF6C63FF))),
                const SizedBox(width: 16),
                Expanded(child: _SourceOption(
                    icon: Icons.camera_alt_rounded,
                    label: AppStrings.cameraOption,
                    onTap: onCameraTap,
                    color: const Color(0xFFFF6584))),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                  onPressed: () => Get.back(),
                  child: const Text('Cancel')),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  const _SourceOption(
      {required this.icon,
        required this.label,
        required this.onTap,
        required this.color});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 36),
          const SizedBox(height: 8),
          Text(label,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
      ),
    );
  }
}