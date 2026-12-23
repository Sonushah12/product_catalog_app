import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

// The PDF library can't join Devanagari letters ("श्री" comes out in pieces),
// so Flutter draws those words and the PDF places the pictures.

bool hasDevanagari(String s) => s.contains(RegExp('[\u0900-\u097F]'));

List<String> _split(String s) => s.trim().split(RegExp(r'\s+'));

/// One drawn word: how opaque each pixel is, so any colour can be applied.
class HindiWord {
  const HindiWord(this.alpha, this.width, this.height);
  final Uint8List alpha;
  final int width, height;
}

/// Every word of the texts that contain Hindi. Plain data, so it can be sent
/// to the isolate that builds the PDF.
class HindiWords {
  const HindiWords({this.bold = const {}, this.regular = const {}});
  final Map<String, HindiWord> bold, regular;

  /// Needs Flutter's text engine, so this must run before the isolate starts.
  static Future<HindiWords> render({required Iterable<String> bold, required Iterable<String> regular}) async =>
      HindiWords(
        bold: await _draw(bold, 120, p.FontWeight.w700),
        regular: await _draw(regular, 64, p.FontWeight.w400), // only small print
      );

  static Future<Map<String, HindiWord>> _draw(Iterable<String> texts, double size, p.FontWeight weight) async {
    final words = {for (final t in texts) if (hasDevanagari(t)) ..._split(t)};
    return {for (final w in words) w: await _drawWord(w, size, weight)};
  }

  static Future<HindiWord> _drawWord(String word, double size, p.FontWeight weight) async {
    final painter = p.TextPainter(
      text: p.TextSpan(
          text: word,
          style: p.TextStyle(
              fontFamily: 'Hind', fontSize: size, fontWeight: weight, height: _line, color: const ui.Color(0xFF000000))),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final recorder = ui.PictureRecorder();
    painter.paint(ui.Canvas(recorder), ui.Offset(size * _pad, 0));
    final picture = recorder.endRecording();
    final image = await picture.toImage((painter.width + 2 * size * _pad).ceil(), (size * _line).ceil());
    final rgba = (await image.toByteData())!.buffer.asUint8List();
    final word_ = HindiWord(
        Uint8List.fromList([for (var i = 3; i < rgba.length; i += 4) rgba[i]]), image.width, image.height);
    painter.dispose();
    picture.dispose();
    image.dispose();
    return word_;
  }
}

/// Line height, and the space kept either side of a word for overhanging
/// strokes, both as a share of the type size.
const _line = 1.4, _pad = .06;

/// Text for one PDF document: normal text, or drawn words if it has Hindi.
class CatalogText {
  CatalogText(this.words, {this.onMissingWord});
  final HindiWords words;
  final void Function(String)? onMissingWord;
  final _images = <(HindiWord, int), pw.ImageProvider>{}; // a word used twice is embedded once

  pw.Widget call(String s, {required pw.TextStyle style, int? maxLines, pw.TextAlign align = pw.TextAlign.left}) {
    if (!hasDevanagari(s)) return pw.Text(s, maxLines: maxLines, textAlign: align, style: style);
    final bold = style.fontWeight == pw.FontWeight.bold;
    // Beside the Latin faces, Hind looks a touch large in bold and small in print.
    final size = (style.fontSize ?? 12) * (bold ? .95 : 1.05);
    final color = style.color ?? PdfColors.black;
    return pw.LayoutBuilder(
      builder: (_, box) => pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: switch (align) {
          pw.TextAlign.center => pw.CrossAxisAlignment.center,
          pw.TextAlign.right => pw.CrossAxisAlignment.end,
          _ => pw.CrossAxisAlignment.start,
        },
        children: [
          for (final line in wrap(s, size: size, bold: bold, width: box!.maxWidth, maxLines: maxLines))
            pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
              for (final (i, w) in line.indexed) ...[
                if (i > 0) pw.SizedBox(width: size * _gap),
                _word(w, size, bold, color, box.maxWidth),
              ],
            ]),
        ],
      ),
    );
  }

  /// A space, less the padding already around each word.
  static const _gap = .25 - 2 * _pad;

  HindiWord? _find(String word, bool bold) =>
      bold ? words.bold[word] ?? words.regular[word] : words.regular[word] ?? words.bold[word];

  double _width(String word, double size, bool bold) {
    final w = _find(word, bold);
    return w == null ? word.length * size * .6 : w.width / w.height * size * _line;
  }

  /// Fills each line with as many words as fit; words past [maxLines] are dropped.
  List<List<String>> wrap(String s,
      {required double size, required bool bold, required double width, int? maxLines}) {
    final lines = <List<String>>[];
    var x = 0.0;
    for (final word in _split(s)) {
      final w = _width(word, size, bold);
      if (lines.isEmpty || x + size * _gap + w > width) {
        if (lines.length == maxLines) break;
        lines.add([word]);
        x = w;
      } else {
        lines.last.add(word);
        x += size * _gap + w;
      }
    }
    return lines;
  }

  pw.Widget _word(String word, double size, bool bold, PdfColor color, double room) {
    final w = _find(word, bold);
    if (w == null) {
      onMissingWord?.call(word);
      return pw.Text(word, style: pw.TextStyle(fontSize: size, color: color));
    }
    final image = _images.putIfAbsent((w, color.toInt()), () => _tint(w, color));
    return pw.SizedBox(
      width: math.min(_width(word, size, bold), room),
      height: size * _line,
      child: pw.Image(image, fit: pw.BoxFit.contain),
    );
  }

  static pw.ImageProvider _tint(HindiWord w, PdfColor color) {
    final r = (color.red * 255).round(), g = (color.green * 255).round(), b = (color.blue * 255).round();
    final rgba = Uint8List(w.alpha.length * 4);
    for (var i = 0; i < w.alpha.length; i++) {
      rgba[i * 4] = r;
      rgba[i * 4 + 1] = g;
      rgba[i * 4 + 2] = b;
      rgba[i * 4 + 3] = w.alpha[i];
    }
    return pw.RawImage(bytes: rgba, width: w.width, height: w.height);
  }
}
