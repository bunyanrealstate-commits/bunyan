// صفحة الاستديو بالتواريخ: dart run tool/ulist_test.dart [bunyan-new.json]
import 'dart:convert';
import 'dart:io';
import '../lib/core/js.dart';
import '../lib/core/ulist.dart';
var bad = 0;
void t(String n, bool c, [Object? x]) { print('${c ? '✅' : '❌'} $n ${x ?? ''}'); if (!c) bad++; }
Obj lease(String id, String s, String e, double r, List<String> ds, List<int> rc, [String exit = '']) => {'id': id, 'tenant': 'Ana Maria', 'start': s, 'end': e, 'rent': r, 'months': ds.length, 'sch': [for (final d in ds) {'d': d, 'a': r}], 'rcv': rc, 'rat': {for (final i in rc) '$i': 1798470764615}, 'rav': {for (final i in rc) '$i': r}, 'exit': exit};
void main(List<String> a) {
  fixedToday = DateTime(2026, 12, 29);
  Obj u(List<Obj> ls) => {'id': 'u', 'g': 'g', 'name': 'س', 'company': 'NA', 'start': '2027-01-01', 'cm': 15, 'total': 35000, 'grace': 5, 'furn': 8749.5, 'inst': [for (final d in ['2027-01-01', '2027-04-24', '2027-08-16', '2027-12-09']) {'d': d, 'a': 8750, 'p': d == '2027-01-01', 'at': 0}], 'leases': ls};
  final S = <String, dynamic>{'groups': [{'id': 'g', 'n': 3}], 'units': [], 'exp': []};
  final ana = u([lease('l', '2026-12-29', '2027-03-29', 3600, ['2026-12-29', '2027-02-01', '2027-03-01'], [0])]); S['units'] = [ana];
  var e = UList.events(ana); t('الترتيب', e.map((x) => '${x.k}${iso(x.d)}').take(4).join(' ') == 'rent2027-02-01 rent2027-03-01 end2027-03-29 co2027-04-24', e.length);
  t('بعد 34 يوم', UList.days(e.first.d) == 34); t('اللي اتدفع 2', UList.done(ana).length == 2);
  var c = UList.cover(ana, 1); t('يغطيها ويفيض 2,050', c.ok && c.over == 2050 && c.who == 'Ana');
  c = UList.cover(ana, 2); t('التانية: تتغطى لو اتأجر تاني', !c.ok && c.est);
  t('الشركة 2,333 في الشهر، 3 شركا', (UList.comp(S, ana) - 2333.33).abs() < .01 && UList.partners(S, ana) == 3);
  t('بيفضل 1,267', UList.monthly(S, ana, ana['leases'][0]).round() == 1267);
  final rn = u([lease('l', '2026-12-15', '2027-04-15', 2900, ['2026-12-15', '2027-01-15'], [0])])..['start'] = '2026-11-01'..['cm'] = 14..['total'] = 27000..['renHist'] = [{'start': '2027-01-15', 'cm': 12, 'total': 27000}]; S['units'] = [rn];
  t('عقد متجدد: بسعر الجديد', UList.monthly(S, rn, rn['leases'][0]).round() == 650); S['units'] = [ana];
  fixedToday = DateTime(2027, 2, 5); e = UList.events(ana); t('متأخر 4 أيام', UList.days(e.first.d) == -4 && e.first.k == 'rent');
  fixedToday = DateTime(2027, 4, 1); e = UList.events(ana); t('عقد خلص = مقفول', e.every((x) => x.k == 'co') && UList.active(ana).isEmpty);
  fixedToday = DateTime(2026, 12, 29);
  final em = u([])..['total'] = 31250..['furn'] = 7686.5; S['units'] = [em]; t('الفاضي 2,084 و2,596', UList.minRent(S, em) == (2084, 2596), UList.minRent(S, em));
  final q = u([lease('l', '2026-12-29', '2027-12-29', 3233, ['2026-12-29', '2027-08-01'], [0])]); (q['leases'][0]['rav'] as Map)['0'] = 30000.0; S['units'] = [q];
  t('المقدم الكبير يغطي اللي بعده', UList.cover(q, 1).ok && UList.cover(q, 2).ok);
  fixedToday = null;
  for (final p in a.isEmpty ? ['test/fixture.json'] : a) {
    final D = jsonDecode(File(p).readAsStringSync()) as Obj;
    for (final u in objs(D['units'])) {
      final ev = UList.events(u); var s = true; for (var i = 1; i < ev.length; i++) { if (ev[i].d.isBefore(ev[i - 1].d)) s = false; }
      final cv = [for (final x in ev) if (x.k == 'co') () { final c = UList.cover(u, x.i); return '${iso(x.d)} ${c.ok ? 'مغطية+${c.over.round()}' : c.est ? 'لو اتأجر' : 'ناقص${c.short.round()}'}'; }()].take(3).join(' | ');
      t('${str(u['name'])}', s, '${ev.length} ميعاد، $cv، أقل إيجار ${UList.minRent(D, u)}');
    }
  }
  print(bad == 0 ? 'ALL GOOD' : 'FAILED $bad'); if (bad > 0) exit(1);
}
