// 🔖 العربون: بيزوّد الرصيد يوم الحجز، ولما العقد يتسجّل الرصيد = أول إيجار بس (مايتحسبش مرتين) + اسم المؤجر ثلاثي
import '../lib/core/book.dart'; import '../lib/core/contract.dart'; import '../lib/core/engine.dart'; import '../lib/core/lease.dart'; import '../lib/core/js.dart';
void main() {
  void ok(bool c, String m) { if (!c) throw 'FAIL $m'; print('✅ $m'); }
  var k = 0; Map<String, dynamic> mk() => {'cash': 0, 'res': 0, 'groups': [{'id': 'g', 'name': 'g'}], 'exp': [], 'debts': [], 'recv': [], 'dep': [], 'adj': [], 'gc': {'g': 1000}, 'units': [{'id': 'u', 'g': 'g', 'name': 'A', 'start': '2027-01-01', 'cm': 12, 'total': 0, 'furn': 0, 'fp': true, 'fat': 0, 'inst': [], 'leases': []}]};
  final now = DateTime.now().millisecondsSinceEpoch, td = iso(DateTime.now()); double cash(Obj S) => Engine(S, WS: 'g').cashNow();
  final S = mk(); final u = S['units'][0] as Obj; Book.add(S, u, id: 'b', who: 'حسين', a: 500, d: td, today: td, now: now);
  ok(cash(S) == 1500 && Book.name(S, u) == 'حسين', 'العربون دخل الرصيد');
  final f = LeaseForm()..tenant = 'حسين'..start = td..cmo = 6..rent = 3500..dk = 'chq'; f.rows = [for (final x in LeaseB.build(start: td, cmo: 6, rent: 3500, day: '', m0: 1)) LRow(x['d'], x['a'], first: x['d'] == td)];
  ok(LeaseSave.validate(f, edit: false) == null, 'العقد بيتحفظ من غير علامة الاستلام'); LeaseSave.save(S, u, null, f, uid: () => 'i${k++}', now: now);
  ok(cash(S) == 4500 && Book.of(S, u).isEmpty, 'بعد العقد: 1000 + 3500، والعربون مش محسوب مرتين');
  final A = mk(), a = A['units'][0] as Obj; Book.add(A, a, id: 'b', who: '', a: 500, d: td, today: td, now: now); Book.cancel(A, a, refund: true); ok(cash(A) == 1000, 'إلغاء ورجّع العربون');
  Book.add(A, a, id: 'c', who: '', a: 500, d: td, today: td, now: now); Book.cancel(A, a, refund: false); ok(cash(A) == 1500 && Book.of(A, a).isEmpty, 'إلغاء والعربون فضل معاه');
  ok(Ct.tri('عبدالحكيم احمد عبدالحكيم احمد الرفاعى') == 'عبدالحكيم احمد الرفاعى' && Ct.tri('عبد الله محمد علي حسن') == 'عبد الله محمد حسن' && Ct.tri('Abdelhakeem Ahmed Abdelhakeem Ahmed Elrefaiei') == 'Abdelhakeem Ahmed Elrefaiei' && Ct.tri('حسن علي') == 'حسن علي', 'اسم المؤجر ثلاثي');
  final l = [{'a': 1}, {'a': 2}]; ok(rmRow(l, objs(l).last) && l.length == 1 && l.first['a'] == 1, 'مسح صف من الحسابات بيمسحه فعلاً');
}
