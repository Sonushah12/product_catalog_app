import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';

/// A failure the seller can act on. [message] is a key in AppTranslations.
class CleanError implements Exception {
  const CleanError(this.message);
  final String message;
}

Future<bool> _hasInternet() async {
  try {
    return (await InternetAddress.lookup('play.googleapis.com')).isNotEmpty;
  } on SocketException {
    return false;
  }
}

/// On first use, Play services downloads the ML Kit model and calls fail
/// with "...module to be downloaded...". Retry [run] until it is ready.
/// Gives up at once when offline.
Future<T> retryWhileModelDownloads<T>(
  Future<T> Function() run, {
  int attempts = 10,
  Duration wait = const Duration(seconds: 3),
  Future<bool> Function() online = _hasInternet,
}) async {
  for (var i = 1;; i++) {
    try {
      return await run();
    } on PlatformException catch (e) {
      final downloading = (e.message ?? '').contains('download');
      if (!downloading) rethrow;
      if (i >= attempts || !await online()) throw const CleanError('clean_downloading');
      await Future.delayed(wait);
    }
  }
}

/// Smallest rectangle holding every visible pixel of an RGBA image, or null if it is empty.
Rect? visibleBounds(ByteData rgba, int width, int height) {
  var left = width, top = height, right = -1, bottom = -1;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (rgba.getUint8((y * width + x) * 4 + 3) < 16) continue; // ignore faint edge noise
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      bottom = y;
    }
  }
  return right < 0 ? null : Rect.fromLTRB(left + 0.0, top + 0.0, right + 1.0, bottom + 1.0);
}

/// Cuts the product out of [imagePath] with on-device ML Kit, leaving a
/// transparent background. Product pixels are copied as-is, never regenerated.
/// Returns the path of the new PNG in [outDir]. Throws if no product is found.
Future<String> removeBackground(String imagePath, Directory outDir) async {
  final segmenter = SubjectSegmenter(
    options: SubjectSegmenterOptions(
      enableForegroundBitmap: true,
      enableForegroundConfidenceMask: false,
      enableMultipleSubjects: SubjectResultOptions(enableConfidenceMask: false, enableSubjectBitmap: false),
    ),
  );
  try {
    final result = await retryWhileModelDownloads(
        () => segmenter.processImage(InputImage.fromFilePath(imagePath)));
    final cutout = result.foregroundBitmap;
    if (cutout == null || cutout.isEmpty) {
      throw const CleanError('clean_no_product');
    }

    final codec = await ui.instantiateImageCodec(cutout);
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!;
    final box = visibleBounds(pixels, image.width, image.height);
    if (box == null) {
      image.dispose();
      throw const CleanError('clean_no_product');
    }
    // Trim the empty margin so the product fills its space in the catalog.
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImage(image, -box.topLeft, Paint());
    final out = await recorder.endRecording().toImage(box.width.toInt(), box.height.toInt());
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    out.dispose();

    final path = '${outDir.path}/clean_${DateTime.now().microsecondsSinceEpoch}.png';
    await File(path).writeAsBytes(png!.buffer.asUint8List());
    return path;
  } finally {
    await segmenter.close();
  }
}
