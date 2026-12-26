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
  testWidgets('تغيير اسم المنطقة من الصورة', (t) async {
    final D = {'at': 1, 'villas': [{'id': 'v1', 'name': 'al bariki', 'zone': 'Zone 21', 'units': [{'id': 'a1', 'no': '8', 'type': 'st', 'floor': '1', 'mo': 3800}]}]};
    SharedPreferences.setMockInitialValues({'bny_upd_u': jsonEncode(D)});
    await Store.I.initTest(<String, dynamic>{'units': [], 'groups': []});
    t.view.physicalSize = const Size(1080, 2340); t.view.devicePixelRatio = 2.625;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: bunyanTheme(), home: const UpdPage()));
    await t.pumpAndSettle();
    await t.tap(find.text('شوف الصورة')); await t.pumpAndSettle();
    for (final x in ['New Riyadh', 'Zone 21', '3,800', 'al bariki', 'FURNISHED UNITS', '0528091984']) {
      final w = find.descendant(of: find.byType(UpdTable), matching: find.text(x));
      await t.ensureVisible(w.first); await t.pumpAndSettle();
      await t.tap(w.first); await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget, reason: x);
      if (x == 'New Riyadh') {
        await t.enterText(find.byType(TextField).first, 'Al Shamkha');
        await t.tap(find.text('حفظ'));
      } else {
        await t.tap(find.text('إلغاء'));
      }
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }
    expect(find.descendant(of: find.byType(UpdTable), matching: find.text('Al Shamkha')), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });
  testWidgets('علامة NEW تتحط وتتشال وتختفي مع الحجز', (t) async {
    SharedPreferences.setMockInitialValues({'bny_upd_u': jsonEncode({'at': 1, 'villas': [{'id': 'v1', 'name': 'al bariki', 'zone': 'Zone 21', 'units': [{'id': 'a1', 'no': '8', 'type': 'st', 'floor': '1', 'mo': 3800}]}]})});
    await Store.I.initTest(<String, dynamic>{'units': [], 'groups': []});
    t.view.physicalSize = const Size(1080, 2340); t.view.devicePixelRatio = 2.625; addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: bunyanTheme(), home: const UpdPage())); await t.pumpAndSettle();
    await t.tap(find.text('شوف الصورة')); await t.pumpAndSettle();
    Finder inT(String x) => find.descendant(of: find.byType(UpdTable), matching: find.text(x));
    Future<void> flip(String opt, String at) async {
      await t.ensureVisible(inT(at)); await t.pumpAndSettle(); await t.tap(inT(at)); await t.pumpAndSettle();
      await t.ensureVisible(find.text(opt)); await t.pumpAndSettle(); await t.tap(find.text(opt)); await t.pumpAndSettle();
      await t.tap(find.text('حفظ')); await t.pumpAndSettle();
    }
    expect(inT('NEW'), findsNothing);
    await flip('جديد (NEW)', '3,800'); expect(inT('NEW'), findsOneWidget);
    await flip('محجوزة (BOOKED)', '3,800'); expect(inT('NEW'), findsNothing);
    await flip('محجوزة (BOOKED)', 'BOOKED'); expect(inT('NEW'), findsOneWidget);
    await flip('جديد (NEW)', '3,800'); expect(inT('NEW'), findsNothing);
    await t.pump(const Duration(seconds: 6));
  });
  test('اسم الفيلا ورقمها والصورة', () {
    expect(Upd.vName({'name': 'VILLA AL RASHED 44'}), 'VILLA AL RASHED'); expect(Upd.vNo({'name': 'VILLA AL RASHED 44'}), '44');
    expect(Upd.vName({'name': 'Villa al bariki'}), 'Villa al bariki'); expect(Upd.vNo({'name': 'Villa al bariki'}), ''); expect(Upd.vNo({'name': 'x 4', 'vno': '12'}), '12');
    final s = Upd.shrink(im.encodePng(im.Image(width: 1200, height: 1600)))!; final o = im.decodeImage(base64Decode(s))!;
    expect(o.width, 900); expect(o.height, closeTo(564, 2)); expect(Upd.shrink(Uint8List.fromList([1, 2, 3])), isNull);
  });
  testWidgets('صورة الفيلا فوق على اليمين وبتفتح قايمتها', (t) async {
    final img = Upd.shrink(im.encodePng(im.Image(width: 300, height: 200)))!;
    Map u(String n) => {'id': n, 'no': n, 'type': 'st', 'floor': '1', 'mo': 3800};
    SharedPreferences.setMockInitialValues({'bny_upd_u': jsonEncode({'at': 1, 'villas': [{'id': 'v1', 'name': 'al bariki', 'zone': 'Zone 21', 'units': [u('7')]}, {'id': 'v2', 'name': 'AL RASHED 44', 'zone': 'Zone 16', 'img': img, 'units': [u('3')]}]})});
    await Store.I.initTest(<String, dynamic>{'units': [], 'groups': []});
    t.view.physicalSize = const Size(1080, 2340); t.view.devicePixelRatio = 2.625; addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: bunyanTheme(), home: const UpdPage())); await t.pumpAndSettle();
    expect(find.text('صورة الفيلا'), findsOneWidget);
    await t.tap(find.text('شوف الصورة')); await t.pumpAndSettle();
    final p = find.descendant(of: find.byType(UpdTable), matching: find.byType(Image)); expect(p, findsOneWidget);
    await t.ensureVisible(p); await t.pumpAndSettle(); await t.tap(p); await t.pumpAndSettle();
    expect(find.text('شيل الصورة'), findsOneWidget);
    await t.tap(find.text('شيل الصورة')); await t.pumpAndSettle();
    expect(p, findsNothing);
    await t.pump(const Duration(seconds: 6));
  });
}
