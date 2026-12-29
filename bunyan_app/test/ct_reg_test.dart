import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bunyan/core/contract.dart';
import 'package:bunyan/core/ctarc.dart';
import 'package:bunyan/core/js.dart';
import 'package:bunyan/core/store.dart';
import 'package:bunyan/ui/contract.dart';
import 'package:bunyan/ui/lease_edit.dart';

/// العقد المحفوظ: يفضل محفوظ لما تبدأ عميل تاني، ويتسجّل مستأجر من صفحة المحفوظ
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.I.initTest(jsonDecode(File('test/fixture.json').readAsStringSync()) as Map<String, dynamic>);
  });
  test('عقد محفوظ ماتسجّلش: المراقب يكشفه لوحده، إلا لو اتلغى أو الاستديو اتأجر لغيره', () {
    Obj c(String n, String sub) => <String, dynamic>{'f': <String, dynamic>{'tn': n, 'sub': sub, 'st': '2026-12-12', 'en': '2027-03-11'}};
    Obj e(Obj ct) => <String, dynamic>{'id': '1', 'tn': ct['f']['tn'], 'st': '2026-12-12', 'en': '2027-03-11', 'ct': ct};
    final S = <String, dynamic>{'units': [<String, dynamic>{'id': 'a', 'name': 'النخيل 8 رقم 2', 'leases': <dynamic>[]}, <String, dynamic>{'id': 'b', 'name': 'النخيل 9 رقم 2', 'leases': <dynamic>[]}], 'ctArc': [e(c('سالم', 'استديو مفروش رقم 2 فيلا النخيل رقم 8'))]};
    final ct = obj(objs(S['ctArc']).first['ct'])!;
    expect(Ct.unitOf(S, ct)!['id'], 'a');
    expect(Ct.unreg(S, '2026-12-29').length, 1); expect(Ct.unreg(S, '2026-12-01'), isEmpty); expect(Ct.unreg(S, '2027-04-01'), isEmpty);
    ct['cxl'] = true; expect(Ct.unreg(S, '2026-12-29'), isEmpty); ct.remove('cxl');
    (objs(S['units']).first['leases'] as List).add(<String, dynamic>{'id': 'x', 'tenant': 'منى', 'start': '2026-12-20', 'end': '2027-09-20'});
    expect(Ct.unreg(S, '2026-12-29'), isEmpty); expect(Ct.takenBy(S, ct)!['tenant'], 'منى');
  });
  testWidgets('الأرشيف: اللي خلص بيتنقل لوحده والشغال بس قدامك', (t) async {
    String d(int n) => iso(today().add(Duration(days: n)));
    Obj e(String id, String n, int a, int b) => <String, dynamic>{'id': id, 'at': 1, 'tn': n, 'st': d(a), 'en': d(b), 'ct': <String, dynamic>{'f': <String, dynamic>{'tn': n, 'st': d(a), 'en': d(b)}}};
    Obj l(String id, String n, int a, int b, [String x = '']) => <String, dynamic>{'id': id, 'tenant': n, 'start': d(a), 'end': d(b), 'rent': 3000, 'months': 1, 'sch': [<String, dynamic>{'d': d(a), 'a': 3000}], 'rcv': <dynamic>[0], 'exit': x};
    final S = Store.I.S;
    S['units'] = <dynamic>[<String, dynamic>{...objs(S['units']).first, 'leases': <dynamic>[l('l1', 'مجدد', -60, 90), l('l2', 'قديم', -200, -100), l('l3', 'خرج', -50, 50, d(-10))]}];
    S['ct'] = <String, dynamic>{}; S['ctArc'] = <dynamic>[e('1', 'مجدد', -60, -1), e('2', 'خرج', -50, 50), e('3', 'منتهي', -90, -5), e('4', 'جديد', 2, 90)];
    expect([for (final x in objs(S['ctArc'])) Ct.done(S, x)], [false, true, true, false]); // المجدد عقده شغال في الاستديو
    expect([for (final x in Ct.oldLeases(S)) x['L']!['tenant']], ['قديم']);
    t.view.physicalSize = const Size(1080, 4000); t.view.devicePixelRatio = 2.6;
    await t.pumpWidget(const MaterialApp(home: CtArcPage())); await t.pumpAndSettle();
    expect(find.text('الشغالة (2)'), findsOneWidget); expect(find.text('مجدد'), findsOneWidget); expect(find.text('منتهي'), findsNothing);
    await t.tap(find.text('الأرشيف (3)')); await t.pumpAndSettle();
    for (final n in ['خرج', 'منتهي', 'قديم']) { expect(find.text(n), findsOneWidget); }
    expect(find.text('مجدد'), findsNothing);
    await t.enterText(find.byType(TextField).first, 'مجد'); await t.pumpAndSettle(); expect(find.text('مجدد'), findsOneWidget);
  });
  test('المزامنة: ينبّه قبل ما المفتاح يخلص', () {
    final st = Store.I; st.cfg['repo'] = 'a/b'; st.cfg['token'] = 't'; st.cfg['dirty'] = false;
    st.cfg['texp'] = '2027-01-10'; expect(st.health(DateTime(2026, 12, 29)).length, 1); expect(st.health(DateTime(2026, 11, 1)), isEmpty);
    st.cfg.remove('texp'); expect(st.health(DateTime(2026, 12, 29)), isEmpty); st.cfg.remove('repo'); st.cfg.remove('token');
  });
  testWidgets('عقد محفوظ ← سجّله مستأجر', (t) async {
    final S = Store.I.S; final u = objs(S['units']).first; final n0L = objs(u['leases']).length;
    S['ctArc'] = <dynamic>[];
    S['ct'] = <String, dynamic>{'subU': str(u['name']), 'f': <String, dynamic>{'tn': 'عميل أول', 'tid': '1', 'ph': '0500000000', 'st': '2039-01-01', 'en': '2039-03-31', 'mo': '3', 'rent': '3,500', 'due': '31', 'cqd': true}};
    CtArc.upsert(S, Ct.ct(S));
    Ct.detach(S); Ct.F(S)['tn'] = 'عميل تاني'; CtArc.upsert(S, Ct.ct(S));
    expect({for (final e in objs(CtArc.all(S))) str(e['tn'])}, {'عميل أول', 'عميل تاني'});
    expect(Ct.F(S)['tid'], '');

    t.view.physicalSize = const Size(1080, 6000); t.view.devicePixelRatio = 2.6;
    await t.pumpWidget(const MaterialApp(home: CtArcPage())); await t.pumpAndSettle();
    expect(find.text('ابعته'), findsNWidgets(2));
    await t.enterText(find.byType(TextField).first, 'أول'); await t.pumpAndSettle();
    await t.tap(find.text('سجّله مستأجر')); await t.pumpAndSettle();
    await t.tap(find.text('تأكيد')); await t.pumpAndSettle();
    expect(find.byType(LeaseEdit), findsOneWidget);
    expect(find.text('عميل أول'), findsWidgets);
    await t.drag(find.byType(ListView).last, const Offset(0, -9000)); await t.pumpAndSettle();
    await t.tap(find.text('حفظ العقد')); await t.pump();
    for (var i = 0; i < 4; i++) { await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200))); await t.pump(const Duration(milliseconds: 400)); }
    final L = objs(objs(Store.I.S['units']).first['leases']);
    expect(L.length, n0L + 1);
    expect(str(L.last['tenant']), 'عميل أول'); expect(L.last['rent'], 3500); expect(L.last['start'], '2039-01-01');
    final a = objs(CtArc.all(Store.I.S)).firstWhere((e) => e['tn'] == 'عميل أول');
    expect(obj(obj(a['ct'])!['reg'])!['l'], L.last['id']);
    expect(find.textContaining('متسجّل مستأجر في'), findsOneWidget);
    await t.pump(const Duration(seconds: 8)); await t.pump(const Duration(seconds: 1)); // التوست يقفل
  });
}
