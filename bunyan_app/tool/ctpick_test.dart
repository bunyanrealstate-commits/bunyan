/// 👆 اختيارات عقد العميل. dart run tool/ctpick_test.dart [bunyan-new.json]
import 'dart:convert';import 'dart:io';
import '../lib/core/js.dart';import '../lib/core/contract.dart';import '../lib/core/ctpick.dart';
var bad = 0; void t(String n, bool ok) { print('${ok ? '✅' : '❌'} $n'); if (!ok) bad++; }
void main(List<String> a) {
  fixedToday = DateTime(2026, 12, 29);
  // هويات تجربة (رقم المراجعة سليم)
  const i1 = '784-1990-1234567-6', i2 = '784-1991-7654321-6'; String fix(String s) { for (var d = 0; d < 10; d++) { final x = s.substring(0, s.length - 1) + '$d'; if (CtPick.luhn(x)) return x; } return s; }
  final x1 = fix(i1), x2 = fix(i2); final wrong = '${x1.substring(0, 9)}9${x1.substring(10)}';
  Obj arc(String ll, String lid, String sub, [String sig = '']) => {'id': '$ll$sub', 'sub': sub, 'ct': {'f': {'ll': ll, 'lid': lid, 'sub': sub}, 'sig': sig}};
  final S = <String, dynamic>{'units': [{'id': 'u', 'name': 'المصعبي 8 رقم 2', 'leases': [{'tenant': 'A', 'start': '2026-12-01', 'end': '2027-06-01', 'cmo': 6, 'months': 6, 'rent': 1, 'sch': [{'d': '2026-12-01', 'a': 1}, {'d': '2027-05-01', 'a': 1}]}]}, {'id': 'v', 'name': 'البريكي الاستديو الصغير (فيلا NA)', 'leases': []}],
    'ct': {'tpl': 'a', 'cl': 'bi', 'lang': 'en', 'sig': 's1', 'f': {'ll': 'Omar Ali', 'lid': x1}}, 'sigs': [{'id': 's1'}, {'id': 's2'}],
    'ctArc': [arc('Omar Ali', x1, 'Studio 1', 's1'), arc('عمر علي', x1, 'استديو 1'), arc('Hany Adel', x2, 'Studio 1', 's2'), arc('Omar Ali', wrong, '')]};
  var l = CtPick.landlords(S);
  t('كل مؤجر مرة واحدة بالاسمين، والهوية الغلط ماتتحفظش', l.length == 2 && l[0]['ar'] == 'عمر علي' && l[0]['en'] == 'Omar Ali');
  CtPick.setLL(S, l[1]); t('اختيار المؤجر بيغيّر الاسم والهوية والتوقيع', Ct.F(S)['ll'] == 'Hany Adel' && Ct.F(S)['lid'] == x2 && Ct.ct(S)['sig'] == 's2');
  Ct.ct(S)['cl'] = 'ar'; t('العقد العربي بالاسم العربي', CtPick.name(S, l[0]) == 'عمر علي'); Ct.ct(S)['cl'] = 'bi';
  CtPick.saveLL(S, {...l[0], 'x': true}, () => 'n'); t('حذف مؤجر', CtPick.landlords(S).length == 1);
  CtPick.saveLL(S, {'id': '', 'lid': x1, 'ar': 'عمر علي حسن', 'en': ''}, () => 'n'); t('إضافة مؤجر', CtPick.landlords(S).any((p) => p['ar'] == 'عمر علي حسن'));
  Ct.ct(S)['lang'] = 'ar'; t('عقد اللغتين ببيانات عربي: المؤجر والموضوع عربي', CtPick.name(S, l[0]) == 'عمر علي' && CtPick.ar(CtPick.subjects(S)[0]['t']));
  Ct.F(S)['tn'] = 'John'; t('المستأجر إنجليزي ⇒ الباقي إنجليزي', CtPick.name(S, l[0]) == 'Omar Ali' && !CtPick.ar(CtPick.subjects(S)[0]['t']));
  Ct.F(S)['tn'] = 'محمد'; Ct.ct(S)['lang'] = 'en'; t('المستأجر عربي ⇒ الباقي عربي', CtPick.name(S, l[0]) == 'عمر علي' && CtPick.ar(CtPick.subjects(S)[0]['t'])); Ct.F(S)['tn'] = '';
  final s = CtPick.subjects(S); t('الفاضي الأول، واللي اتكتب قبل كده من غير تكرار', s[0]['free'] == true && s.length == 3 && s[1]['t'] == 'Furnished Studio No. 2, Villa Al Mosabi 8');
  CtPick.setSub(S, str(s[1]['t']), s[1]); t('الموضوع مربوط بالاستديو', Ct.unitOf(S, Ct.ct(S))?['id'] == 'u' && obj(Ct.ct(S)['alt'])!['sub'] != null);
  CtPick.setSub(S, '${s[1]['t']} - 1st floor', s[1]); t('تعديل النص بيفضل', Ct.F(S)['sub'].toString().endsWith('1st floor') && obj(Ct.ct(S)['alt'])!['sub'] == null);
  Ct.newContract(S); final f = Ct.F(S); t('عقد جديد: المؤجر والموضوع فاضيين', f['ll'] == '' && f['lid'] == '' && f['sub'] == '' && Ct.ct(S)['sig'] == '' && Ct.cl(S) == 'bi');
  // ✂️ الاسم الطويل ثلاثي وبلغة العقد، واللي مكتوب بالإيد أو متوقّع مايتغيرش
  t('اسم ثلاثي عربي', CtPick.short('عبدالله احمد عبدالله احمد التجربى') == 'عبد الله أحمد التجربي' || CtPick.short('عبدالله احمد عبدالله احمد التجربى') == 'عبدالله أحمد التجربي'); t('4 كلمات زي ما هو', CtPick.short('مؤجر احمد محمد التجربة') == 'مؤجر احمد محمد التجربة'); t('اسم ثلاثي إنجليزي', CtPick.short('Test Ahmed Test Ahmed Family') == 'Test Ahmed Family');
  Obj fx(String ll, [Map<String, dynamic> x = const {}]) => {'llp': [{'id': 'z', 'lid': '784-0000-0000000-1', 'ar': 'تجربة احمد تجربة احمد العيلة', 'en': 'Test Ahmed Test Ahmed Family'}], 'ct': <String, dynamic>{'cl': 'ar', 'lang': 'ar', ...x, 'f': <String, dynamic>{'ll': ll, 'lid': '784-0000-0000000-1', 'tn': 'مستأجر'}}};
  { final S = fx('Test Ahmed Test Ahmed Family'); t('العقد العربي اسمه عربي', CtPick.fixLL(S) && Ct.F(S)['ll'] == 'تجربة أحمد العيلة'); t('مرة واحدة', !CtPick.fixLL(S)); }
  t('المكتوب بالإيد مايتغيرش', !CtPick.fixLL(fx('اسم بإيدي'))); t('المتوقّع مايتغيرش', !CtPick.fixLL(fx('Test Ahmed Test Ahmed Family', {'tsig': 'x'})));
  for (final p in a) {
    final D = jsonDecode(File(p).readAsStringSync()) as Obj; print('مؤجرين: ${[for (final x in CtPick.landlords(D)) '${x['ar']} | ${x['en']}']}');
    for (final x in CtPick.subjects(D)) print('  ${x['free'] == true ? '🟠' : '  '} ${x['u']} → ${x['t']} | ${x['ar'] ?? ''}');
    for (final u in objs(D['units'])) { final q = CtPick.subject(u['name']); for (final v in [q.ar, q.en]) { final c = {'f': {'sub': v}, 'subU': u['name']}; if (Ct.unitOf(D, c)?['id'] != u['id']) t('الموضوع بيرجع لنفس الاستديو: $v', false); } if (Ct.unitOf(D, {'f': {'sub': q.ar}})?['id'] != u['id']) print('  ملحوظة: ${u['name']} من النص العربي لوحده → ${Ct.unitOf(D, {'f': {'sub': q.ar}})?['name']}'); }
  }
  print(bad == 0 ? 'ALL GOOD' : 'FAILED $bad'); exit(bad == 0 ? 0 : 1);
}
