// 🖨 طباعة الأبديت: الورقة لازم يطلع فيها الجدول مش فاضية
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:bunyan/core/updprint.dart';
import 'package:bunyan/ui/upd.dart';
import 'package:bunyan/ui/theme.dart';

void main() {
  setUpAll(() async {
    // خط التطبيق الحقيقي — خط الاختبار الافتراضي عريض وبيعمل overflow وهمي
    final l = FontLoader('Plex');
    for (final f in ['fonts/PlexArabic-500.ttf', 'fonts/PlexArabic-700.ttf']) { l.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(File(f).readAsBytesSync())))); }
    await l.load();
    for (final f in {'MessiriEn': ['el-messiri-latin'], 'MessiriAr': ['el-messiri-arabic'], 'Poppins': ['poppins-600', 'poppins-700'], 'Tajawal': ['tajawal-700']}.entries) { final m = FontLoader(f.key); for (final x in f.value) { m.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(File('assets/fonts/$x.ttf').readAsBytesSync())))); } await m.load(); }
  });
  for (final e in [true, false]) testWidgets('ورقة الطباعة مش فاضية (${e ? 'غير مفروش' : 'مفروش'})', (t) async {
    t.view.physicalSize = const Size(1600, 2340); t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final k = GlobalKey();
    await t.pumpWidget(MaterialApp(theme: bunyanTheme(), home: Material(child: Center(child: RepaintBoundary(key: k, child: UpdTable({'pn': 4, 'villas': [
      {'id': 'v1', 'name': 'al bariki', 'zone': 'Zone 21', 'units': [{'id': 'a1', 'no': '8', 'type': 'st', 'floor': '1', 'mo': 3600}]},
    ]}, empty: e))))));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final b = k.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final g = await b.toImage(pixelRatio: 2400 / b.size.width);
      final png = (await g.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final jpg = updFlat(png); final x = im.decodeJpg(jpg)!;
      expect(x.width, 2400);
      var dark = 0; for (var y = 0; y < x.height; y += 8) { for (var c = 0; c < x.width; c += 8) { if (x.getPixel(c, y).luminance < 140) dark++; } }
      expect(dark > 500, true, reason: 'الورقة فاضية: $dark');
      Directory('build').createSync(recursive: true);
      File('build/upd_print_${e ? 'u' : 'f'}.pdf').writeAsBytesSync(await updPdf(jpg));
    });
  });
}
