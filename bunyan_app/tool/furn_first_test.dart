// 🔑 قاعدة «الفرش يرجع الأول»: لازم تتطبق على مكسب النهارده والمتوقع
import 'dart:convert';
import 'dart:io';
import '../lib/core/js.dart';
import '../lib/core/engine.dart';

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
  if (a.isNotEmpty) {
    final S = jsonDecode(File(a[0]).readAsStringSync()) as Map<String, dynamic>; fixedToday = null;
    for (final ws in ['all', ...objs(S['groups']).map((g) => str(g['id']))]) {
      final e = Engine(S, WS: ws); print('== $ws كاش ${e.cashNow().round()} مكسب ${e.rcvP()['profit']!.round()} حقوق ${e.fpos()['eq']!.round()} متوقع ${(e.annW()['p'] as double).round()}');
      if (ws == 'all') for (final u in e.SU()) { final q = e.projU(u); if (q != null) print('   ${u['name']}: ${(q['p'] as double).round()} فاضل ${q.containsKey('left') ? (q['left'] as double).round() : '-'}'); }
    }
  }
}
