/// Application-wide string constants.
/// Centralizing prevents magic strings scattered across the codebase.
abstract class AppStrings {
  // App

  // cfut_eDqVtCMkxMbqyQpw8Z8dr5lsoybQq0TEZ3kn2RFuf9515ce1
  static const String appName = 'AI Catalog';
  static const String appTagline = 'Transform products into stunning catalog images';

  // Home Screen
  static const String uploadTitle = 'Upload Product Image';
  static const String uploadSubtitle = 'Pick from gallery or capture with camera';
  static const String galleryOption = 'Gallery';
  static const String cameraOption = 'Camera';
  static const String promptTitle = 'Describe Your Style';
  static const String promptHint = 'E.g. luxury product on marble, studio lighting...';
  static const String promptLabel = 'Generation Prompt';
  static const String generateButton = 'Generate Catalog Images';
  static const String generating = 'Generating...';
  static const String changeImage = 'Change Image';

  // Predefined Prompts (Chips)
  static const List<String> predefinedPrompts = [
    'E-commerce white background',
    'Luxury product shoot',
    'Instagram ad style',
    'Minimalist flat lay',
    'Dark moody editorial',
  ];

  // Result Screen
  static const String resultTitle = 'Generated Results';
  static const String beforeLabel = 'Original';
  static const String afterLabel = 'Generated';
  static const String retryButton = 'Try Again';
  static const String saveButton = 'Save Image';
  static const String shareButton = 'Share';
  static const String newGenerationButton = 'New Generation';

  // Error Messages
  static const String errorGeneral = 'Something went wrong. Please try again.';
  static const String errorNetwork = 'Network error. Check your connection.';
  static const String errorNoImage = 'Please select a product image first.';
  static const String errorNoPrompt = 'Please enter a description prompt.';
  static const String errorTimeout = 'Request timed out. Please try again.';

  // Snackbar Titles
  static const String errorTitle = 'Error';
  static const String successTitle = 'Success!';
  static const String warningTitle = 'Heads up!';
}

/// Dimension constants for consistent spacing throughout the UI.
abstract class AppDimensions {
  static const double paddingXS = 4.0;
  static const double paddingSM = 8.0;
  static const double paddingMD = 16.0;
  static const double paddingLG = 24.0;
  static const double paddingXL = 32.0;
  static const double paddingXXL = 48.0;

  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 20.0;
  static const double radiusXL = 28.0;
  static const double radiusFull = 100.0;

  static const double iconSM = 18.0;
  static const double iconMD = 24.0;
  static const double iconLG = 32.0;
  static const double iconXL = 48.0;

  static const double imageUploadHeight = 240.0;
  static const double resultImageHeight = 320.0;
  static const double buttonHeight = 56.0;
}
