// 👆 الأبديت: دوسة على «New Riyadh» في الصورة تفتح خانتها وتغيّرها
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bunyan/core/store.dart';
import 'package:bunyan/ui/upd.dart';

void main() {
  testWidgets('تغيير اسم المنطقة من الصورة', (t) async {
    final D = {'at': 1, 'villas': [{'id': 'v1', 'name': 'al bariki', 'zone': 'Zone 21', 'units': [{'id': 'a1', 'no': '8', 'type': 'st', 'floor': '1', 'mo': 3800}]}]};
    SharedPreferences.setMockInitialValues({'bny_upd_u': jsonEncode(D)});
    await Store.I.initTest(<String, dynamic>{'units': [], 'groups': []});
    t.view.physicalSize = const Size(1080, 2340); t.view.devicePixelRatio = 2.625;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: UpdPage()));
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
}
