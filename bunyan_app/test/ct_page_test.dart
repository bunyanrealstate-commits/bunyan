import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bunyan/core/contract.dart';
import 'package:bunyan/core/js.dart';
import 'package:bunyan/core/store.dart';
import 'package:bunyan/ui/contract.dart';

/// 📝 صفحة عقد العميل الجديدة: تتملا من شاشة واحدة، والنهاية والإجمالي والشيكات لوحدهم، والأرقام بتتحفظ
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.I.initTest(jsonDecode(File('test/fixture.json').readAsStringSync()) as Map<String, dynamic>);
  });
  testWidgets('عقد كامل من الشاشة', (t) async {
    final S = Store.I.S; S['wab'] = '971500000001'; S.remove('ctph'); S['ctArc'] = <dynamic>[];
    S['ct'] = <String, dynamic>{'lang': 'en', 'tpl': 'a', 'f': <String, dynamic>{'ll': 'Owner', 'tn': 'Test Tenant', 'tid': '1', 'ph': '0500000000', 'sub': 'Studio 7', 'st': '2027-01-01'}};
    t.view.physicalSize = const Size(1080, 7800); t.view.devicePixelRatio = 3; addTearDown(t.view.reset); // عرض 360
    await t.pumpWidget(MaterialApp(home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: ContractPage(inTab: true)))));
    await t.pump(const Duration(milliseconds: 300)); expect(t.takeException(), isNull);
    final f = Ct.F(S); expect(f['lph'], '0500000001');

    await t.tap(find.text('3 شهور')); await t.pump(const Duration(milliseconds: 300));
    expect(f['en'], '2027-03-31'); expect('${f['cq']}', '2'); expect(f['cqd'], true);
    Future<void> type(String label, String v) async { await t.enterText(find.widgetWithText(TextField, label), v); await t.pump(const Duration(milliseconds: 900)); expect(t.takeException(), isNull); }
    await type('الإيجار في الشهر (درهم)', '3200'); expect(n0(f['tot']), 9600);
    await type('رقم الصيانة', '0500000002'); expect(obj(S['ctph'])!['mph'], '0500000002');
    expect(Ct.missing(S), isEmpty);
    final h = Ct.finalHtml(S); expect(h.contains('0500000001') && h.contains('0500000002'), true); expect(h.contains('2 Cheques + 1 Security Deposit Cheque'), true);

    // عدد الشيكات بإيدك مايتغيرش لوحده
    for (final x in ['ينتهي', 'الإجمالي', 'الشيكات', 'لغة العقد', 'الشهود', 'بنود العقد']) {
      await t.tap(find.text(x).last); await t.pumpAndSettle(); expect(t.takeException(), isNull, reason: x);
      if (x == 'الشيكات') { await t.tap(find.text('شيك واحد')); await t.pump(const Duration(milliseconds: 300)); expect('${f['cq']}', '1'); }
      await t.ensureVisible(find.text('تمام').last); await t.pumpAndSettle(); await t.tap(find.text('تمام').last); await t.pumpAndSettle();
    }
    // الترتيب: المؤجر، العميل، الاستديو، المدة، أرقامك، التوقيعات
    final y = [for (final x in ['المؤجر', 'العميل', 'الاستديو', 'المدة والإيجار', 'أرقامك في العقد', 'التوقيعات']) t.getTopLeft(find.text(x).first).dy]; for (var i = 1; i < y.length; i++) { expect(y[i], greaterThan(y[i - 1])); }
    await t.tap(find.text('6 شهور')); await t.pump(const Duration(milliseconds: 300)); expect(f['en'], '2027-06-30'); expect('${f['cq']}', '1');
    expect(t.takeException(), isNull);

    Ct.newContract(S); expect(Ct.F(S)['mph'], '0500000002'); expect(Ct.F(S)['tn'], '');
    await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 2));
  });
}
