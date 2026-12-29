/// 🖨 طباعة الأبديت: صورة الجدول على ورقة A4 واحدة.
/// الصورة بتتحوّل JPG على خلفية بيضا — PNG الشفاف الكبير فيه طابعات بتطلّعه ورقة فاضية
import 'dart:typed_data';
import 'package:image/image.dart' as im;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Uint8List updFlat(Uint8List png) {
  final x = im.decodePng(png)!;
  final bg = im.Image(width: x.width, height: x.height, numChannels: 3)..clear(im.ColorRgb8(255, 255, 255));
  im.compositeImage(bg, x);
  return im.encodeJpg(bg, quality: 92);
}

Future<Uint8List> updPdf(Uint8List jpg) async {
  final img = pw.MemoryImage(jpg); final wide = (img.width ?? 1) >= (img.height ?? 1);
  final doc = pw.Document();
  doc.addPage(pw.Page(pageFormat: wide ? PdfPageFormat.a4.landscape : PdfPageFormat.a4, margin: const pw.EdgeInsets.all(24), build: (_) => pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain))));
  return doc.save();
}
