// 🗂️ عقد قديم شغال: الشهور اللي فاتت اتقبضت قبل كده — من غير ما الرصيد يزيد
import 'package:flutter_test/flutter_test.dart';
import 'package:bunyan/core/engine.dart';
import 'package:bunyan/core/lease.dart';
import 'package:bunyan/core/js.dart';

void main() {
  test('الشهور اللي فاتت بتتعلّم مقبوضة والرصيد ثابت', () {
    final t = DateTime.now(); var k = 0;
    String d(int m) => iso(DateTime(t.year, t.month + m, 1));
    final u = <String, dynamic>{'id': 'u', 'name': 'قديم', 'g': '', 'start': d(-6), 'cm': 12, 'inst': [], 'leases': []};
    final S = <String, dynamic>{'units': [u], 'groups': [], 'adj': [], 'dep': []};
    final c0 = Engine(S).cashNow();
    final f = LeaseForm()..tenant = 'X'..start = d(-4)..cmo = 6..rent = 3000..old = true..firstPaid = false..chqOn = false;
    f.rows = [for (var i = 0; i < 6; i++) LRow(d(-4 + i), 3000)];
    expect(LeaseSave.validate(f, edit: false), null);
    final L = LeaseSave.save(S, u, null, f, uid: () => 'l${k++}', now: t.millisecondsSinceEpoch);
    expect(Engine.rcv(L).length, 5); // -4,-3,-2,-1,0 (أول الشهر ده فات)
    expect(Engine(S).cashNow(), c0);
  });
}
