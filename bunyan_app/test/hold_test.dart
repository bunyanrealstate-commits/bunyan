// 🏗️ حجز استديو جديد: بيتخصم من الرصيد، ولما الاستديو يتضاف ميتخصمش مرتين
import 'package:flutter_test/flutter_test.dart';
import 'package:bunyan/core/engine.dart';
import 'package:bunyan/core/unit.dart';
import 'package:bunyan/core/js.dart';

void main() {
  test('الحجز بيتشال ومكانه دفعات الاستديو الفعلية', () {
    final now = DateTime.now().millisecondsSinceEpoch; var k = 0;
    final S = <String, dynamic>{'units': [], 'groups': [], 'adj': [{'id': 'h1', 'k': 'hold', 'a': -15000, 'g': '', 'at': now - 1000, 'w': 'حجز'}]};
    final c0 = Engine(S).cashNow();
    expect(UnitOps.holds(S, '').length, 1);
    final op = UnitOps(S, uid: () => 'x${k++}', now: now, td: iso(DateTime.now()));
    final nu = op.save(null, {'name': 'جديد', 'g': '', 'company': 'c', 'start': iso(DateTime.now()), 'grace': 0, 'cm': 12, 'total': 25000, 'pstart': '', 'first': 8000, 'mo': false, 'n': 3, 'paidN': 1, 'src': 'cash', 'mx': 0, 'furn': 7000, 'fsrc': 'cash', 'fmx': 0});
    op.useHolds(['h1'], nu);
    expect(UnitOps.holds(S, '').isEmpty, true);
    // 8000 أول دفعة + 7000 عفش = نفس الـ 15000 اللي كانت محجوزة ⇒ الرصيد مش بيتغير
    expect(Engine(S).cashNow().round(), c0.round());
  });
}
