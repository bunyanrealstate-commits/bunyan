// كشف الحركات = الرصيد بالمليم: dart run tool/moves_test.dart [bunyan-new.json]
import 'dart:convert';
import 'dart:io';
import '../lib/core/edit.dart';
import '../lib/core/engine.dart';
import '../lib/core/js.dart';
import '../lib/core/moves.dart';
var bad = 0;
void t(String n, bool c, [Object? x]) { print('${c ? '✅' : '❌'} $n ${x ?? ''}'); if (!c) bad++; }
void main(List<String> a) {
  for (final p in a.isEmpty ? ['test/fixture.json'] : a) {
    final S = jsonDecode(File(p).readAsStringSync()) as Obj;
    for (final ws in ['all', '-', for (final g in objs(S['groups'])) str(g['id'])]) {
      final e = Engine(S, WS: ws); final m = Moves.list(S, ws: ws); final s = e.cashBase() + m.fold<double>(0, (s, x) => s + (x['a'] as double));
      t('$p $ws: ${m.length} حركة = الرصيد', (s - e.cashNow()).abs() < .01, e.cashNow().toStringAsFixed(2));
    }
    t('الملخص بيتعمل', Moves.brief(S).contains('رصيد كل مجموعة'));
    t('مجموعة غلط بترجع الأسامي', Moves.query(S, {'group': 'زززز'}, (x) => x)['error'] != null);
  }
  final S = jsonDecode(File('test/fixture.json').readAsStringSync()) as Obj; final before = jsonEncode(S);
  final u = objs(S['units']).firstWhere((u) => objs(u['leases']).any((l) => Engine.sch(l).length > 2)); final L = objs(u['leases']).firstWhere((l) => Engine.sch(l).length > 2); final lp = 'units/${u['id']}/leases/${L['id']}';
  EditPlan p(String path, dynamic v, [String op = 'set']) => Edit.plan(S, [{'op': op, 'path': path, 'value': v}]);
  var r = p('$lp/sch/2/d', '2027-01-20'); t('تعديل ميعاد دفعة', r.err == null && r.lines.last.contains('مش هتتغير'), r.lines);
  t('التجربة مابتغيرش البيانات', jsonEncode(S) == before);
  t('الرقم كنص بيتقري', p('$lp/rent', '3300').err == null);
  t('الموبايل يفضل نص', p('$lp/phone', '0501234567').lines.first.endsWith('0501234567'));
  t('تاريخ غلط مرفوض', p('$lp/sch/2/d', '2027-02-31').err != null && p('$lp/sch/2/d', 'بكرة').err != null);
  t('سالب مرفوض', p('$lp/rent', -5).err != null);
  t('المقفول مرفوض', p('$lp/rcv', []).err != null && p('hist/0/d', 'x').err != null && p('gc/x', 5).err != null && p('$lp/zzz', 1).err != null);
  t('مسح استديو مرفوض', p('units/${u['id']}', null, 'delete').err != null);
  t('نفس القيمة = متسجل أصلاً', p('$lp/rent', L['rent']).err != null);
  final x = objs(S['adj']).where((a) => n0(a['at']) > 0).firstOrNull; if (x != null) { final q = p('adj/${x['id']}/a', n0(x['a']) - 100); t('تأثير الرصيد بيظهر', q.err == null && q.lines.last.contains('هيتغير'), q.lines.last); }
  final l2 = <String>[]; t('التنفيذ الفعلي', Edit.apply(S, [{'path': '$lp/rent', 'value': 3333}], l2) == null && L['rent'] == 3333);
  t('28 يناير ← 1 فبراير', Moves.moveDay('2027-01-28', 1) == '2027-02-01');
  t('28 فبراير ← 1 مارس', Moves.moveDay('2027-02-28', 1) == '2027-03-01');
  t('20 ← 15 نفس الشهر', Moves.moveDay('2027-01-20', 15) == '2027-01-15');
  t('15 ← 31 في فبراير', Moves.moveDay('2027-02-20', 31) == '2027-02-28');
  print(bad == 0 ? 'ALL GOOD' : 'FAILED $bad'); if (bad > 0) exit(1);
}
