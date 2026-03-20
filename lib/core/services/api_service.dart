import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Response Model
// ─────────────────────────────────────────────────────────────────────────────

class GenerationResponse {
  final List<String> outputUrls;
  final String? error;

  const GenerationResponse({required this.outputUrls, this.error});
  factory GenerationResponse.error(String m) =>
      GenerationResponse(outputUrls: [], error: m);

  bool get isSuccess => error == null && outputUrls.isNotEmpty;
}

// ─────────────────────────────────────────────────────────────────────────────
// Prompt Builder
// ─────────────────────────────────────────────────────────────────────────────

class CatalogPromptBuilder {
  static String build(String userPrompt) =>
      'professional product catalog photo, '
          '$userPrompt, '
          'studio lighting, sharp focus, clean background, '
          'high quality commercial photography, photorealistic';

  static String get negativePrompt =>
      'blurry, distorted, low quality, watermark, text, '
          'extra objects, people, hands, cartoon, painting, '
          'different product, wrong item';
}

// ─────────────────────────────────────────────────────────────────────────────
// Cloudflare Workers AI — img2img + txt2img
//
// HOW IT WORKS:
//   img2img (@cf/runwayml/stable-diffusion-v1-5-img2img)
//     - Takes your image + prompt
//     - strength 0.3 = keeps 70% of your product, changes 30% (background/style)
//     - Lower strength = more faithful to original product
//
//   txt2img (@cf/black-forest-labs/flux-1-schnell) — FALLBACK
//     - Pure text to image, no input image
//     - Better quality output but doesn't use your image
//
// CREDENTIALS:
//   Account ID : Cloudflare Dashboard → right sidebar
//   API Token  : dash.cloudflare.com/profile/api-tokens → Workers AI template
// ─────────────────────────────────────────────────────────────────────────────

class ApiService {
  // 🔑 YOUR CLOUDFLARE CREDENTIALS

  static const String _apiToken = 'cfut_eDqVtCMkxMbqyQpw8Z8dr5lsoybQq0TEZ3kn2RFuf9515ce1';
  static const String _accountId = 'a53c09db0aedaed0d6858f1eefc8a0ff';

  // Models
  static const String _img2imgModel =
      '@cf/runwayml/stable-diffusion-v1-5-img2img';
  static const String _txt2imgModel =
      '@cf/black-forest-labs/flux-1-schnell';

  static const String _baseUrl =
      'https://api.cloudflare.com/client/v4/accounts/$_accountId/ai/run';

  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 120),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (o, h) {
        debugPrint('');
        debugPrint('╔══════════════════════════════════════');
        debugPrint('║ [CF] ▶ POST ${o.path}');
        debugPrint('╚══════════════════════════════════════');
        h.next(o);
      },
      onResponse: (r, h) {
        final len = r.data is List<int>
            ? (r.data as List<int>).length
            : '?';
        debugPrint('╔══════════════════════════════════════');
        debugPrint('║ [CF] ✅ ${r.statusCode} — $len bytes');
        debugPrint('╚══════════════════════════════════════');
        h.next(r);
      },
      onError: (e, h) {
        debugPrint('╔══════════════════════════════════════');
        debugPrint('║ [CF] ❌ ${e.response?.statusCode} ${e.type}');
        try {
          debugPrint('║ body: ${utf8.decode(e.response?.data as List<int>)}');
        } catch (_) {}
        debugPrint('╚══════════════════════════════════════');
        h.next(e);
      },
    ));
  }

  // ── Main method ───────────────────────────────────────────────────────────

  Future<GenerationResponse> generateCatalogImages({
    File? imageFile,
    Uint8List? imageBytes,
    required String userPrompt,
  }) async {
    assert(imageFile != null || imageBytes != null);

    final Uint8List bytes = imageBytes ?? await imageFile!.readAsBytes();

    debugPrint('');
    debugPrint('╔══════════════════════════════════════════════');
    debugPrint('║ [CF] 🚀 GENERATE');
    debugPrint('║  prompt    : $userPrompt');
    debugPrint('║  imageSize : ${bytes.length} bytes');
    debugPrint('║  platform  : ${kIsWeb ? "Web" : "Mobile"}');
    debugPrint('╚══════════════════════════════════════════════');

    // Try img2img first, fall back to txt2img if it fails
    final result = await _img2img(bytes: bytes, userPrompt: userPrompt);

    if (result.isSuccess) return result;

    debugPrint('[CF] img2img failed: ${result.error}');
    debugPrint('[CF] Falling back to txt2img...');
    return _txt2img(userPrompt: userPrompt);
  }

  // ── img2img ───────────────────────────────────────────────────────────────
  //
  // Sends your product image + prompt to Cloudflare.
  // strength = 0.3 means:
  //   - 70% follows your original image (keeps product shape)
  //   - 30% follows the prompt (changes background/style)
  // ─────────────────────────────────────────────────────────────────────────

  Future<GenerationResponse> _img2img({
    required Uint8List bytes,
    required String userPrompt,
  }) async {
    try {
      final prompt    = CatalogPromptBuilder.build(userPrompt);
      final negPrompt = CatalogPromptBuilder.negativePrompt;

      debugPrint('[CF] img2img — strength=0.3, guidance=9.0');
      debugPrint('[CF] prompt: $prompt');

      final response = await _dio.post(
        '$_baseUrl/$_img2imgModel',
        options: Options(
          headers: {
            'Authorization': 'Bearer $_apiToken',
            'Content-Type': 'application/json',
          },
          responseType: ResponseType.bytes,
          validateStatus: (s) => s != null,
        ),
        data: {
          'prompt':          prompt,
          'negative_prompt': negPrompt,
          'image':           bytes.toList(), // List<int> — required by CF
          'strength':        0.50,  // LOW = preserve product shape ✅
          'num_steps':       20,   // max on CF free tier
          'guidance':        9.0,  // HIGH = follow prompt strictly
        },
      );

      debugPrint('[CF] img2img status: ${response.statusCode}');
      return _parseImageResponse(response, source: 'img2img');
    } on DioException catch (e) {
      return GenerationResponse.error(_dioError(e));
    } catch (e) {
      return GenerationResponse.error('img2img error: $e');
    }
  }

  // ── txt2img fallback ──────────────────────────────────────────────────────
  //
  // Used when img2img fails (quota exceeded, model error, etc.)
  // Better quality output but does NOT use your uploaded image.
  // Flux schnell is Cloudflare's best text-to-image model.
  // ─────────────────────────────────────────────────────────────────────────

  Future<GenerationResponse> _txt2img({required String userPrompt}) async {
    try {
      final prompt = CatalogPromptBuilder.build(userPrompt);
      debugPrint('[CF] txt2img fallback — prompt: $prompt');

      final response = await _dio.post(
        '$_baseUrl/$_txt2imgModel',
        options: Options(
          headers: {
            'Authorization': 'Bearer $_apiToken',
            'Content-Type': 'application/json',
          },
          responseType: ResponseType.bytes,
          validateStatus: (s) => s != null,
        ),
        data: {
          'prompt': prompt,
          'num_steps': 4, // flux-schnell only needs 4 steps
        },
      );

      debugPrint('[CF] txt2img status: ${response.statusCode}');
      return _parseImageResponse(response, source: 'txt2img');
    } on DioException catch (e) {
      return GenerationResponse.error(_dioError(e));
    } catch (e) {
      return GenerationResponse.error('txt2img error: $e');
    }
  }

  // ── Parse raw PNG bytes from Cloudflare response ──────────────────────────

  GenerationResponse _parseImageResponse(
      Response response, {
        required String source,
      }) {
    final status = response.statusCode ?? 0;

    // Handle error status codes
    if (status != 200) {
      String body = '';
      try { body = utf8.decode(response.data as List<int>); } catch (_) {}
      debugPrint('[CF] $source error $status: $body');

      if (status == 401) return GenerationResponse.error(
          '401 Unauthorized\nCheck your API token has Workers AI permission.');
      if (status == 403) return GenerationResponse.error(
          '403 Forbidden\nCreate a new token with Workers AI template.');
      if (status == 404) return GenerationResponse.error(
          '404 Not Found\nCheck your Account ID is correct:\n"$_accountId"');
      if (status == 400) {
        try {
          final j = jsonDecode(body) as Map;
          return GenerationResponse.error(j['errors']?.toString() ?? '400 Bad Request');
        } catch (_) {}
        return GenerationResponse.error('400 Bad Request:\n$body');
      }
      if (status == 429) return GenerationResponse.error(
          '429 Rate Limit\nWait a moment then try again.');
      return GenerationResponse.error('Error $status:\n$body');
    }

    // Parse PNG bytes
    final raw = response.data;
    Uint8List? imgBytes;

    if (raw is Uint8List) {
      imgBytes = raw;
    } else if (raw is List<int>) {
      imgBytes = Uint8List.fromList(raw);
    }

    if (imgBytes == null || imgBytes.isEmpty) {
      return GenerationResponse.error('Empty response from Cloudflare');
    }

    // Verify PNG magic bytes: 89 50 4E 47
    final isPng = imgBytes.length > 4 &&
        imgBytes[0] == 0x89 &&
        imgBytes[1] == 0x50 &&
        imgBytes[2] == 0x4E &&
        imgBytes[3] == 0x47;

    debugPrint('[CF] $source — bytes=${imgBytes.length} isPNG=$isPng');

    if (!isPng) {
      // Response might be JSON error wrapped in 200
      try {
        final bodyStr = utf8.decode(imgBytes);
        debugPrint('[CF] not PNG, body: $bodyStr');
        final j = jsonDecode(bodyStr) as Map;
        return GenerationResponse.error(
            j['errors']?.toString() ?? 'Invalid image response');
      } catch (_) {
        return GenerationResponse.error('Response is not a valid PNG image');
      }
    }

    // Convert bytes → data URI for Image.memory() display
    final dataUri = 'data:image/png;base64,${base64Encode(imgBytes)}';
    debugPrint('[CF] ✅ $source SUCCESS — dataUri=${dataUri.length} chars');
    return GenerationResponse(outputUrls: [dataUri]);
  }

  // ── Dio error handler ──────────────────────────────────────────────────────

  String _dioError(DioException e) {
    debugPrint('[CF] DioException: ${e.type} — ${e.message}');
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timed out.\nCheck your internet.';
      case DioExceptionType.receiveTimeout:
        return 'Generation timed out.\nTry again.';
      case DioExceptionType.connectionError:
        return AppStrings.errorNetwork;
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        if (code == 401) return 'Invalid API token (401)';
        if (code == 403) return 'Forbidden (403)';
        if (code == 404) return 'Wrong Account ID (404)';
        if (code == 429) return 'Rate limit — wait and retry';
        return 'Server error ($code)';
      default:
        return AppStrings.errorGeneral;
    }
  }
}