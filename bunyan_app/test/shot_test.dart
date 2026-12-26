// 👆 الأبديت: دوسة على «New Riyadh» في الصورة تفتح خانتها وتغيّرها
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image/image.dart' as im;
import 'package:bunyan/core/store.dart';
import 'package:bunyan/core/upd.dart';
import 'package:bunyan/ui/upd.dart';
import 'package:bunyan/ui/theme.dart';

void main() {
  setUpAll(() async {
    // خط التطبيق الحقيقي — خط الاختبار الافتراضي عريض وبيعمل overflow وهمي
    final l = FontLoader('Plex');
    for (final f in ['fonts/PlexArabic-500.ttf', 'fonts/PlexArabic-700.ttf']) { l.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(File(f).readAsBytesSync())))); }
    await l.load();
    for (final f in {'MessiriEn': 'latin', 'MessiriAr': 'arabic'}.entries) { final m = FontLoader(f.key)..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(File('assets/fonts/el-messiri-${f.value}.ttf').readAsBytesSync())))); await m.load(); }
  });
  testWidgets('shot', (t) async {
    final img = Upd.shrink(File('test/house.png').readAsBytesSync())!;
    Map u(String n, int m) => {'id': n, 'no': n, 'type': 'st', 'floor': '1', 'mo': m};
    final D = {'at': 1, 'tbHead':'Riyadh City', 'villas': [{'id': 'v1', 'name': 'Villa al bariki', 'vno':'12', 'zone': 'Zone 21', 'img': img, 'units': [u('7',3800),u('8',3700)]}]};
    t.view.physicalSize = const Size(1480, 2400); t.view.devicePixelRatio = 2; addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner:false, theme: bunyanTheme(), home: Material(child: Align(alignment: Alignment.topLeft, child: RepaintBoundary(child: UpdTable(jsonDecode(jsonEncode(D)) as Map))))));
    await t.runAsync(() => precacheImage((t.widget(find.byType(Image)) as Image).image, t.element(find.byType(Image)))); await t.pumpAndSettle();
    await expectLater(find.byType(UpdTable), matchesGoldenFile('shot.png'));
  });
}
de/w/shot.png'));
  });
}
