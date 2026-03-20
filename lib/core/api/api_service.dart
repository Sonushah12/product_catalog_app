import 'dart:io';
import 'package:dio/dio.dart';

import '../constants/app_constants.dart';

/// Response model for the AI generation API.
/// Maps the JSON response from the image generation endpoint.
class GenerationResponse {
  final List<String> outputUrls;
  final String? error;

  const GenerationResponse({
    required this.outputUrls,
    this.error,
  });

  factory GenerationResponse.fromJson(Map<String, dynamic> json) {
    // Handles both Replicate-style { "output": [...] }
    // and generic { "images": [...] } response formats
    final output = json['output'] ?? json['images'] ?? [];
    return GenerationResponse(
      outputUrls: List<String>.from(output),
    );
  }

  factory GenerationResponse.error(String message) {
    return GenerationResponse(outputUrls: [], error: message);
  }

  bool get isSuccess => error == null && outputUrls.isNotEmpty;
}

/// Core API service for communicating with the AI image generation backend.
///
/// Integration Notes:
/// ─────────────────
/// This service is structured to work with Replicate-style APIs or any
/// REST endpoint that accepts multipart form data.
///
/// To connect to a real API:
/// 1. Replace [_baseUrl] with your actual endpoint
/// 2. Update [_apiToken] with your bearer token / API key
/// 3. Adjust [_buildFormData] if the field names differ
/// 4. Update [GenerationResponse.fromJson] to match your response schema
///
/// Replicate example: https://api.replicate.com/v1/predictions
/// Stable Diffusion example: https://stablediffusionapi.com/api/v3/img2img
class ApiService {
  static const String _baseUrl = 'https://api.replicate.com/v1';

  // TODO: Replace with your actual API token (use env vars in production)
  static const String _apiToken = 'YOUR_API_TOKEN_HERE';

  // Replicate model version for img2img (Stable Diffusion)
  // Example: stability-ai/stable-diffusion model version hash
  static const String _modelVersion =
      'db21e45d3f7023abc2a46ee38a23973f6dce16bb082a930b0cb851f9cbb1d868';

  late final Dio _dio;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 120), // AI generation is slow
        headers: {
          'Authorization': 'Token $_apiToken',
          'Content-Type': 'application/json',
        },
      ),
    );

    // Add interceptors for logging and error handling
    _dio.interceptors.add(_buildLogInterceptor());
    _dio.interceptors.add(_buildErrorInterceptor());
  }

  /// Sends an image + prompt to the AI generation API.
  ///
  /// [imageFile] - The source product image (JPEG/PNG)
  /// [prompt]    - Text description of the desired catalog style
  ///
  /// Returns [GenerationResponse] with output image URLs on success,
  /// or an error message on failure.
  Future<GenerationResponse> generateCatalogImages({
    required File imageFile,
    required String prompt,
  }) async {
    try {
      // ─── MOCK MODE ──────────────────────────────────────────────────────
      // Remove this block and uncomment the real API call below
      // when integrating with an actual endpoint.
      await Future.delayed(const Duration(seconds: 3)); // Simulate network call
      return _mockResponse(prompt);
      // ────────────────────────────────────────────────────────────────────

      // ─── REAL API CALL (Replicate img2img) ──────────────────────────────
      // Uncomment and configure when ready for production:
      //
      // Step 1: Convert image to base64
      // final bytes = await imageFile.readAsBytes();
      // final base64Image = base64Encode(bytes);
      // final dataUri = 'data:image/jpeg;base64,$base64Image';
      //
      // Step 2: Create prediction
      // final response = await _dio.post(
      //   '/predictions',
      //   data: {
      //     'version': _modelVersion,
      //     'input': {
      //       'prompt': prompt,
      //       'image': dataUri,
      //       'num_outputs': 4,
      //       'num_inference_steps': 30,
      //       'guidance_scale': 7.5,
      //       'strength': 0.75,
      //     },
      //   },
      // );
      //
      // Step 3: Poll for result (Replicate is async)
      // final predictionId = response.data['id'];
      // return await _pollForResult(predictionId);
      // ────────────────────────────────────────────────────────────────────

      // ─── ALTERNATIVE: Direct multipart form upload ───────────────────────
      // For APIs that accept multipart form data directly:
      //
      // final formData = await _buildFormData(imageFile: imageFile, prompt: prompt);
      // final response = await _dio.post('/generate', data: formData);
      // return GenerationResponse.fromJson(response.data);
      // ────────────────────────────────────────────────────────────────────
    } on DioException catch (e) {
      return GenerationResponse.error(_handleDioError(e));
    } catch (e) {
      return GenerationResponse.error(AppStrings.errorGeneral);
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Private Helpers
  // ──────────────────────────────────────────────────────────────────────────

  /// Polls the Replicate prediction endpoint until the job completes.
  /// Replicate uses an async prediction model — POST creates the job,
  /// then you poll GET /predictions/{id} until status is 'succeeded'.
  Future<GenerationResponse> _pollForResult(String predictionId) async {
    const maxAttempts = 60;
    const pollInterval = Duration(seconds: 2);

    for (int i = 0; i < maxAttempts; i++) {
      await Future.delayed(pollInterval);

      final response = await _dio.get('/predictions/$predictionId');
      final status = response.data['status'] as String;

      switch (status) {
        case 'succeeded':
          return GenerationResponse.fromJson(response.data);
        case 'failed':
          final error = response.data['error'] ?? AppStrings.errorGeneral;
          return GenerationResponse.error(error.toString());
        case 'canceled':
          return GenerationResponse.error('Generation was canceled.');
      // 'starting' and 'processing' — keep polling
      }
    }

    return GenerationResponse.error(AppStrings.errorTimeout);
  }

  /// Builds multipart form data for APIs that accept file uploads directly.
  Future<FormData> _buildFormData({
    required File imageFile,
    required String prompt,
  }) async {
    final fileName = imageFile.path.split('/').last;
    return FormData.fromMap({
      'prompt': prompt,
      'image': await MultipartFile.fromFile(
        imageFile.path,
        filename: fileName,
      ),
      'num_outputs': 4,
      'strength': 0.75,
    });
  }

  /// Converts Dio errors into human-readable messages.
  String _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AppStrings.errorTimeout;
      case DioExceptionType.connectionError:
        return AppStrings.errorNetwork;
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        if (statusCode == 401) return 'Invalid API token. Check your credentials.';
        if (statusCode == 422) return 'Invalid request parameters.';
        if (statusCode == 429) return 'Rate limit exceeded. Try again shortly.';
        if (statusCode != null && statusCode >= 500) {
          return 'Server error. Please try again later.';
        }
        return AppStrings.errorGeneral;
      default:
        return AppStrings.errorGeneral;
    }
  }

  LogInterceptor _buildLogInterceptor() {
    return LogInterceptor(
      requestBody: true,
      responseBody: true,
      // Disable in production to avoid logging sensitive data
      logPrint: (log) => debugPrint('[API] $log'),
    );
  }

  InterceptorsWrapper _buildErrorInterceptor() {
    return InterceptorsWrapper(
      onError: (error, handler) {
        // Global error logging/reporting goes here (e.g., Sentry, Crashlytics)
        handler.next(error);
      },
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Mock Data (remove when connecting to real API)
  // ──────────────────────────────────────────────────────────────────────────

  /// Returns realistic mock data for UI development and testing.
  /// Uses curated Unsplash product images to simulate AI-generated results.
  GenerationResponse _mockResponse(String prompt) {
    // Different mock outputs based on prompt style
    final mockSets = {
      'ecommerce': [
        'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=600&q=80',
        'https://images.unsplash.com/photo-1546868871-7041f2a55e12?w=600&q=80',
        'https://images.unsplash.com/photo-1585386959984-a4155224a1ad?w=600&q=80',
        'https://images.unsplash.com/photo-1491553895911-0055eca6402d?w=600&q=80',
      ],
      'luxury': [
        'https://images.unsplash.com/photo-1602143407151-7111542de6e8?w=600&q=80',
        'https://images.unsplash.com/photo-1620916566398-39f1143ab7be?w=600&q=80',
        'https://images.unsplash.com/photo-1583394293214-0b4d8f3f6c3a?w=600&q=80',
        'https://images.unsplash.com/photo-1541643600914-78b084683702?w=600&q=80',
      ],
      'instagram': [
        'https://images.unsplash.com/photo-1526170375885-4d8ecf77b99f?w=600&q=80',
        'https://images.unsplash.com/photo-1556821840-3a63f15732ce?w=600&q=80',
        'https://images.unsplash.com/photo-1560472354-b33ff0c44a43?w=600&q=80',
        'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=600&q=80',
      ],
    };

    List<String> urls;
    final lowerPrompt = prompt.toLowerCase();
    if (lowerPrompt.contains('luxury') || lowerPrompt.contains('editorial')) {
      urls = mockSets['luxury']!;
    } else if (lowerPrompt.contains('instagram') || lowerPrompt.contains('ad')) {
      urls = mockSets['instagram']!;
    } else {
      urls = mockSets['ecommerce']!;
    }

    return GenerationResponse(outputUrls: urls);
  }
}

// ignore: non_constant_identifier_names
void debugPrint(String message) {
  // ignore: avoid_print
  print(message);
}