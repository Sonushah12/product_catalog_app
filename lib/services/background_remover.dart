import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';

/// Cuts the product out of [imagePath] with on-device ML Kit and places it
/// on plain white. Product pixels are copied as-is, never regenerated.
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
    final result = await segmenter.processImage(InputImage.fromFilePath(imagePath));
    final cutout = result.foregroundBitmap;
    if (cutout == null || cutout.isEmpty) {
      throw Exception('No product found in this photo. Try a photo with the product in the centre.');
    }

    final codec = await ui.instantiateImageCodec(cutout);
    final image = (await codec.getNextFrame()).image;
    final recorder = ui.PictureRecorder();
    final rect = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    Canvas(recorder, rect)
      ..drawRect(rect, Paint()..color = Colors.white)
      ..drawImage(image, Offset.zero, Paint());
    final out = await recorder.endRecording().toImage(image.width, image.height);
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
