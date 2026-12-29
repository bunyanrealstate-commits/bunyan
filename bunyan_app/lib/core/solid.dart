/// 🖨 عقد «صورة»: كل صفحة بتتحط في الـPDF كصورة 300 نقطة.
/// مكتبة الطباعة بدّلت خط العقد بخط من عندها والحروف العربي طلعت مقطّعة (29 ديسمبر 2026) — كده مفيش خط يتبدّل
import 'dart:typed_data';
import 'package:image/image.dart' as im;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// نقط الصفحة (RGBA) ← JPG على أبيض (الخلفية الشفافة بتطلع سودا أو فاضية في طابعات)
Uint8List rawToJpg((Uint8List, int, int) p) {
  final (s, w, h) = p; final o = Uint8List(w * h * 3);
  for (var i = 0, j = 0; j < o.length; i += 4) {
    final add = 255 - s[i + 3];
    for (var k = 0; k < 3; k++) { final v = s[i + k] + add; o[j++] = v > 255 ? 255 : v; }
  }
  return im.encodeJpg(im.Image.fromBytes(width: w, height: h, bytes: o.buffer, numChannels: 3), quality: 94);
}

Future<Uint8List> jpgsPdf(List<Uint8List> pages) async {
  final doc = pw.Document();
  for (final j in pages) { final m = pw.MemoryImage(j); doc.addPage(pw.Page(pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero, build: (_) => pw.SizedBox.expand(child: pw.Image(m, fit: pw.BoxFit.contain)))); }
  return doc.save();
}
