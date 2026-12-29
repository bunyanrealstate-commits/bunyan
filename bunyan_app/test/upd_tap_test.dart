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
    for (final f in {'MessiriEn': ['el-messiri-latin'], 'MessiriAr': ['el-messiri-arabic'], 'Poppins': ['poppins-600', 'poppins-700'], 'Tajawal': ['tajawal-700']}.entries) { final m = FontLoader(f.key); for (final x in f.value) { m.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(File('assets/fonts/$x.ttf').readAsBytesSync())))); } await m.load(); }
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
    for (final x in ['New Riyadh City', 'Zone 21', '3,800', 'al bariki', 'AVAILABLE UNITS', '052 809 1984']) {
      final w = find.descendant(of: find.byType(UpdTable), matching: find.text(x));
      await t.ensureVisible(w.first); await t.pumpAndSettle();
      await t.tap(w.first); await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget, reason: x);
      if (x == 'New Riyadh City') {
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
  // 🏢 الشقق الفاضية شكلها دهبي فاتح والمفروش أخضر — والأحمر للمحجوز بس
  testWidgets('شكل الشقق الفاضية غير المفروش', (t) async {
    t.view.physicalSize = const Size(2220, 3600); t.view.devicePixelRatio = 3; addTearDown(t.view.reset);
    final f = File('test/fixtures/villa51.jpg');
    u(String n, String ty, String fl, int p, {String desc = '', bool bk = false, int mo = 0}) => {'id': n, 'no': n, 'type': ty, 'floor': fl, 'price': p, 'mo': mo, 'desc': desc, 'booked': bk};
    final D = {'pm': 'range', 'pn': 4, 'showMo': true, 'villas': [{'id': 'v', 'name': '', 'zone': 'Zone 51', if (f.existsSync()) 'img': base64Encode(f.readAsBytesSync()), 'units': [
      u('1', '1bk2b', 'G', 42000), u('2', 'st', 'G', 24000), u('3', 'st', 'G', 22000), u('4', '1bk2b', 'G', 42000), u('5', 'st', '1', 22000), u('6', '1bk', '1', 38000, desc: '1 BHK · Balcony'), u('7', '1bk', '1', 37000), u('8', 'st', '1', 23000, bk: true), u('9', 'st', 'R', 21000, mo: 2500)]}]};
    Future<void> show(Widget w) async { await t.pumpWidget(MaterialApp(home: Center(child: RepaintBoundary(child: w)))); if (f.existsSync()) await t.runAsync(() => precacheImage(MemoryImage(f.readAsBytesSync()), t.element(find.byType(UpdTable)))); await t.pumpAndSettle(); }
    await show(UpdTable(D, empty: true));
    expect(t.takeException(), isNull);
    for (final x in ['AVAILABLE UNITS', 'New Riyadh City', 'Zone 51', '4 PAYMENTS', 'MONTHLY', '052 809 1984', 'BOOKED', '2,500', 'Roof', '37,000']) { expect(find.text(x), findsOneWidget, reason: x); }
    expect(find.text('1st'), findsNWidgets(4)); expect(find.text('23,000'), findsNothing);
    expect(t.widget<Text>(find.text('37,000')).style!.color, const Color(0xFF14694C)); expect(t.widget<Text>(find.text('BOOKED')).style!.color, const Color(0xFFB91C1C));
    if (Platform.environment['SHOT'] != null) await expectLater(find.byType(UpdTable), matchesGoldenFile('goldens/upd_empty.png'));
    for (final m in [{'pm': 'sep', 'pn': 4}, {'pm': 'single', 'pn': 1, 'showMo': false}]) { await show(UpdTable({...D, ...m, 'villas': [{...(D['villas'] as List)[0] as Map, 'name': 'AL RASHED VILLA LONG NAME 44'}]}, empty: true)); expect(t.takeException(), isNull); expect(find.text('44'), findsNWidgets(9)); }
    await show(UpdTable(D));
    expect(find.text('FURNISHED UNITS'), findsOneWidget); expect(find.text('0528091984'), findsOneWidget);
  });
  // 🗄 اللي يتشال من الأبديت يروح الأرشيف ويرجع
  test('الأرشيف: فيلا وشقة رايح جاي', () {
    final d = jsonDecode('{"villas":[{"id":"v1","name":"A","img":"x","units":[{"id":"a1","no":"1"},{"id":"a2","no":"2"}]},{"id":"v2","name":"B","units":[]}]}') as Map<String, dynamic>;
    final v1 = d['villas'][0] as Map; Upd.arcUnit(d, v1, v1['units'][0] as Map);
    expect(v1['units'].length, 1); expect(d['arc'].length, 1);
    Upd.arcVilla(d, v1); expect(d['villas'].length, 1); expect(d['arc'].length, 2);
    final e = jsonDecode(jsonEncode(d)) as Map<String, dynamic>; // بعد الحفظ والفتح
    Upd.arcBack(e, e['arc'][1] as Map); expect(e['villas'][0]['units'].length, 1); // الشقة رجعت وفيلتها لسه في الأرشيف
    Upd.arcBack(e, e['arc'][0] as Map); expect(e['arc'], isEmpty); expect(e['villas'].length, 2);
    expect([for (final u in e['villas'][0]['units']) u['no']], ['1', '2']); expect(e['villas'][0]['img'], 'x');
  });
  testWidgets('الأرشيف من الشاشة', (t) async {
    SharedPreferences.setMockInitialValues({'bny_upd_u': jsonEncode({'at': 1, 'villas': [{'id': 'v1', 'name': '', 'zone': 'Zone 51', 'units': [{'id': 'a1', 'no': '8', 'type': 'st', 'floor': '1', 'price': 23000}]}]})});
    await Store.I.initTest(<String, dynamic>{'units': [], 'groups': []});
    t.view.physicalSize = const Size(1080, 2340); t.view.devicePixelRatio = 2.625; addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: bunyanTheme(), home: const UpdPage())); await t.pumpAndSettle();
    await t.tap(find.text('فيلا Zone 51')); await t.pumpAndSettle();
    await t.tap(find.text('🗄 للأرشيف')); await t.pumpAndSettle();
    expect(find.text('🏡 فيلا Zone 51'), findsNothing);
    await t.pageBack(); await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('الأرشيف'), 200, scrollable: find.byType(Scrollable).first); await t.pumpAndSettle();
    await t.tap(find.text('الأرشيف')); await t.pumpAndSettle();
    expect(find.text('🏡 فيلا Zone 51'), findsOneWidget);
    await t.tap(find.text('رجّعها الأبديت')); await t.pumpAndSettle();
    expect(find.textContaining('الأرشيف فاضي'), findsOneWidget);
    await t.pageBack(); await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('فيلا Zone 51'), -200, scrollable: find.byType(Scrollable).first);
    expect(find.text('فيلا Zone 51'), findsOneWidget);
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
