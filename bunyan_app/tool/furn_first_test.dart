// 🔑 قاعدة «الفرش يرجع الأول»: لازم تتطبق على مكسب النهارده والمتوقع
import 'dart:convert';
import 'dart:io';
import '../lib/core/js.dart';
import '../lib/core/engine.dart';
import '../lib/core/ulist.dart';

void eq(String w, num a, num b) { if ((a - b).abs() > .5) { print('❌ $w: $a بدل $b'); exit(1); } print('✓ $w = ${a.round()}'); }
Map<String, dynamic> book(int m, double rent, List rcv, {double ex = 0}) => jsonDecode(jsonEncode({
      'pmode': 'grp', 'groups': [{'id': 'g', 'name': 'g', 'n': 2}], 'adj': [], 'dep': [], 'gp': {}, 'gc': {},
      'exp': [if (ex > 0) {'u': 'u', 'g': 'g', 'd': '2027-01-01', 'a': ex, 'w': 'x'}],
      'units': [{'id': 'u', 'g': 'g', 'name': 'u', 'start': '2027-01-01', 'cm': 15, 'total': 30000, 'furn': 6000, 'fp': true, 'inst': [], 'leases': [
        {'id': 'l', 'tenant': 't', 'start': '2027-01-01', 'end': iso(addM(pd('2027-01-01'), m)), 'months': m, 'rent': rent, 'rcv': rcv, 'rat': {}, 'sch': [for (var i = 0; i < m; i++) {'d': iso(addM(pd('2027-01-01'), i)), 'a': rent}]}]}],
    })) as Map<String, dynamic>;
void main(List<String> a) {
  fixedToday = DateTime(2027, 2, 15, 12);
  Map<String, dynamic> pj(Map<String, dynamic> S) { final e = Engine(S, WS: 'all'); return e.projU(e.SU().first)!; }
  var p = pj(book(3, 3500, [0])); eq('3 شهور: لسه بيرجّع الفرش', p['p'] as double, 0); eq('فاضل من الفرش', p['left'] as double, 1500);
  p = pj(book(5, 3500, [0])); eq('5 شهور: الفرش رجع والمكسب بدأ', p['p'] as double, 1500); eq('فاضل', p['left'] as double, 0);
  p = pj(book(5, 3500, [0], ex: 500)); eq('المصاريف قبل المكسب', p['p'] as double, 1000);
  p = pj(book(3, 1500, [0])); eq('إيجار أقل من الشركة = خسارة', p['p'] as double, -1500);
  final all = book(5, 3500, [0, 1, 2, 3, 4]); fixedToday = DateTime(2027, 6, 2, 12);
  eq('كل العقد اتقبض: النهارده = المتوقع', Engine(all, WS: 'all').rcvP()['profit']!, pj(all)['p'] as double);
  fixedToday = DateTime(2027, 1, 15, 12);
  { final e = Engine(book(6, 3500, [0]), WS: 'all'); final u = e.SU().first; final left = e.rcvPUnits().first['left'] as double; eq('فاضل بعد أول إيجار', left, 4500);
    final d = UList.furnDone(e, u, left); if (d == null || iso(d) != '2027-04-01') { print('❌ الفرش يكمل: $d'); exit(1); } print('✓ الفرش يكمل ${iso(d)}'); }
  { final e = Engine(book(2, 3500, [0]), WS: 'all'); if (UList.furnDone(e, e.SU().first, 4500) != null) { print('❌ عقد مش كفاية'); exit(1); } }
  { final u = book(3, 3500, [0])['units'][0] as Map<String, dynamic>; u['inst'] = [{'d': '2027-01-01', 'a': 10000, 'p': true}, {'d': '2027-06-01', 'a': 20000, 'p': false}];
    final c = UList.coCard(u), t = UList.tnCard(u, 0); eq('عقد الشركة: في الشهر', c.month, 2000); eq('باقي عليك', c.left, 20000); eq('عقد العميل: إجمالي', t.total, 10500); eq('باقي ليك', t.left, 7000); }
  if (a.isNotEmpty) {
    final S = jsonDecode(File(a[0]).readAsStringSync()) as Map<String, dynamic>; fixedToday = null;
    for (final ws in ['all', ...objs(S['groups']).map((g) => str(g['id']))]) {
      final e = Engine(S, WS: ws); print('== $ws كاش ${e.cashNow().round()} مكسب ${e.rcvP()['profit']!.round()} حقوق ${e.fpos()['eq']!.round()} متوقع ${(e.annW()['p'] as double).round()}');
      if (ws == 'all') for (final u in e.SU()) { final q = e.projU(u); { final c = UList.coCard(u); print('   🏢 ${iso(c.from)}→${iso(c.to)} ${c.cm}ش ${c.total} ${c.month.round()}/ش دفع ${c.paid} (${c.paidN}/${c.all}) باقي ${c.left}'); for (final k in UList.active(u)) { final t = UList.tnCard(u, k); print('   👤 ${t.months.toStringAsFixed(2)}ش ${t.total} قبض ${t.paid} (${t.paidN}/${t.all}) باقي ${t.left}'); } } final x = e.rcvPUnits().firstWhere((r) => (r['u'] as Map)['id'] == u['id']); final dn = UList.furnDone(e, u, x['left'] as double); print('   [النهارده] مكسب ${(x['p'] as double).round()} فاضل ${(x['left'] as double).round()} يكمل ${dn == null ? '-' : iso(dn)}'); if (q != null) print('   ${u['name']}: ${(q['p'] as double).round()} فاضل ${q.containsKey('left') ? (q['left'] as double).round() : '-'}'); }
    }
  }
}
