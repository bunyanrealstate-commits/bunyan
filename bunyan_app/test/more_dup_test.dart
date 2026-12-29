import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bunyan/core/store.dart';
import 'package:bunyan/ui/more.dart';

/// «المزيد» مايكررش صفحة ليها تبويب تحت، ولو اتشالت من التبويبات ترجع فيه (أسامه، 29 ديسمبر 2026)
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.I.initTest(jsonDecode(File('test/fixture.json').readAsStringSync()) as Map<String, dynamic>);
  });
  testWidgets('مفيش صفحة متكررة في المزيد', (t) async {
    t.view.physicalSize = const Size(1080, 12000); t.view.devicePixelRatio = 2.6;
    Future<void> open(List<int> tabs) async { Store.I.cfg['skin'] = 'bank'; Store.I.cfg['tabs'] = tabs; await t.pumpWidget(MaterialApp(key: UniqueKey(), home: const Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: MorePage())))); await t.pump(); }
    await open([0, 1, 2, 3, 7, 5]);
    for (final x in ['الحسابات', 'الأبديت (صورة الإعلان)', 'المساعد الشخصي (الذكاء الاصطناعي)', 'المصاريف', 'الاستديوهات']) { expect(find.text(x), findsNothing, reason: x); }
    for (final x in ['الشيكات اللي معايا', 'تذكيراتي', 'عقد العميل (PDF)', 'تقرير اليوم']) { expect(find.text(x), findsOneWidget, reason: x); }
    await open([0, 1, 6, 8, 5]);
    for (final x in ['الحسابات', 'الأبديت (صورة الإعلان)', 'المصاريف']) { expect(find.text(x), findsOneWidget, reason: x); }
    for (final x in ['الشيكات اللي معايا', 'عقد العميل (PDF)', 'الاستديوهات']) { expect(find.text(x), findsNothing, reason: x); }
  });
}
