// كارت «لو فتحت استديوهات جديدة»: دفعة الاستديو الجديد بنظام الدفعات حتى لو المجموعة كلها شهري
import '../lib/core/engine.dart';
import '../lib/core/js.dart';
Map<String, dynamic> u(String id, String g, List<String> ds, num a) => {'id': id, 'g': g, 'name': id, 'start': ds.first, 'cm': 12, 'total': a * ds.length, 'furn': 7000, 'fp': true, 'fat': 0, 'inst': [for (final d in ds) {'d': d, 'a': a, 'p': false, 'at': 0}], 'leases': []};
void main() {
  final S = <String, dynamic>{'cash': 0, 'res': 0, 'groups': [{'id': 'm', 'name': 'm'}, {'id': 'q', 'name': 'q'}], 'exp': [], 'debts': [], 'recv': [], 'dep': [], 'adj': [], 'gc': {'m': 18000, 'q': 0},
    'units': [u('a', 'm', [for (var i = 1; i <= 12; i++) '2027-${'$i'.padLeft(2, '0')}-01'], 2000), u('b', 'q', ['2027-01-01', '2027-05-01', '2027-09-01'], 8000)]};
  void ok(bool c, String m) { if (!c) throw 'FAIL $m'; print('✅ $m'); }
  final m = Engine(S, WS: 'm'), q = Engine(S, WS: 'q');
  ok(Engine.monthlyCo(S['units'][0]) && !Engine.monthlyCo(S['units'][1]), 'بيعرف الشهري من الدفعات');
  ok(m.newInst() == 8000, 'مجموعة كلها شهري → دفعة من الاستديوهات التانية'); ok(q.newInst() == 8000, 'مجموعة دفعات → متوسطها');
  ok(m.studioSteps().first['cost'] == 15000, 'التكلفة = أول دفعة 8000 + فرش 7000');
  // الدفع مقدم: إيجار يوم الفتح وبعده إيجار كل شهر في أوله (من غير أي دفعات فاضلة على المجموعة)
  for (final i in (S['units'][0]['inst'] as List)) { i['p'] = true; }
  final z = Engine(S, WS: 'm').studioSteps(); print(z);
  ok(z[0]['left'] == 18000 - 15000 + 3200, 'أول شهر إيجار بيدخل يوم الفتح'); ok(z[1]['left'] == 18000 - 2 * 15000 + 2 * 3200, 'واستديوهين إيجارين');
  // الإيجار المتوقع بعد المستأجر: يتحسب للاستديو الجديد بس، ومايظهرش في «الحركات الجاية»
  fixedToday = DateTime(2027, 1, 10, 12);
  final R = <String, dynamic>{...S, 'units': [{...u('r', 'm', ['2027-01-01', '2027-07-01'], 8000), 'leases': [{'id': 'l', 'tenant': 't', 'start': '2027-01-01', 'end': '2027-03-01', 'months': 2, 'rent': 3600, 'rcv': [0], 'rat': {}, 'sch': [{'d': '2027-01-01', 'a': 3600}, {'d': '2027-02-01', 'a': 3600}]}]}]};
  final e = Engine(R, WS: 'm');
  ok(e.events().any((x) => x['_t'] == 'renew') && !e.realEv().any((x) => x['_t'] == 'renew'), 'المتوقع مش في الحركات الجاية');
  ok(e.realEv().length == e.events().where((x) => x['_t'] != 'renew').length && e.realEv().any((x) => x['_t'] == 'inst'), 'والدفعات والإيجارات الحقيقية زي ما هي');
}
