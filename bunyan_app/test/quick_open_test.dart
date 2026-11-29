// ⚡ «أقدر أفتح استديو جديد؟» — تكلفة 13–16 ألف وإيجار 3200–3500
import 'package:flutter_test/flutter_test.dart';
import 'package:bunyan/core/engine.dart';

Map<String, dynamic> book(double cash) => {'units': [], 'groups': [], 'adj': [if (cash != 0) {'a': cash, 'at': DateTime.now().millisecondsSinceEpoch, 'g': ''}]};

void main() {
  test('كاش كتير ⇒ أيوه', () {
    final q = Engine(book(100000)).quickOpen();
    expect(q['ok'], true);
  });
  test('كاش 14 ألف ⇒ على الحد (أحسن حالة بس)', () {
    final q = Engine(book(14000)).quickOpen();
    expect(q['ok'], false);
    expect(q['maybe'], true);
  });
  test('مفيش كاش ⇒ لأ', () {
    final q = Engine(book(0)).quickOpen();
    expect(q['ok'], false);
    expect(q['maybe'], false);
  });
  test('محتاج كام زيادة: كاش 14 ألف وتكلفة 16 ألف ⇒ 2000', () {
    final q = Engine(book(14000)).quickOpen();
    expect((q['needW'] as double).round(), 2000);
    expect((q['tl'] as List).isNotEmpty, true);
  });
  test('الزبون اللي بيخرج: زبون جديد بنفس السعر لحد آخر عقد الشركة', () {
    final t = DateTime.now();
    final b = book(0);
    b['units'] = [{'id': 'u', 'name': 'المصعبي', 'g': '', 'start': d0(DateTime(t.year, t.month - 2, t.day)), 'cm': 12, 'inst': [], 'leases': [{'start': d0(DateTime(t.year, t.month - 2, t.day + 8)), 'months': 2, 'rent': 3100}]}];
    final ext = Engine(b).extRents();
    expect(ext.length, 10);
    expect(ext.first['a'], 3100.0);
  });
}

String d0(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
