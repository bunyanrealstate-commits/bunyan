// ⚡ «أقدر أفتح استديو جديد؟» — تكلفة 13–16 ألف وإيجار 3200–3500
import 'package:flutter_test/flutter_test.dart';
import 'package:bunyan/core/engine.dart';

Map<String, dynamic> book(double cash) => {'units': [], 'groups': [], 'adj': [if (cash != 0) {'a': cash, 'at': DateTime.now().millisecondsSinceEpoch, 'g': ''}]};

void main() {
  test('كاش كتير ⇒ أيوه', () {
    final q = Engine(book(100000)).quickOpen();
    expect(q['ok'], true);
    expect(q['need'], 0.0);
  });
  test('كاش 10 آلاف: 10000 − 15000 + 3200 = −1800 ⇒ ناقصك 1800', () {
    final q = Engine(book(10000)).quickOpen();
    expect(q['ok'], false);
    expect((q['after'] as double).round(), -1800);
    expect((q['need'] as double).round(), 1800);
    expect((q['days'] as List).isNotEmpty, true);
  });
  test('من جيبك: كاش 10 آلاف + أقدر أحط 2000 ⇒ تقدر (هتحط 1800)', () {
    final b = book(10000); b['qo'] = {'my': 2000};
    final q = Engine(b).quickOpen();
    expect(q['ok'], false);
    expect(q['okMy'], true);
    expect(q['neg'] != null, true);
    final b2 = book(10000); b2['qo'] = {'my': 1000};
    final q2 = Engine(b2).quickOpen();
    expect(q2['okMy'], false);
    expect((q2['left'] as double).round(), 800);
  });
  test('مفيش كاش ⇒ لأ وناقصك 11800', () {
    final q = Engine(book(0)).quickOpen();
    expect(q['ok'], false);
    expect((q['need'] as double).round(), 11800);
  });
  test('الزبون اللي بيخرج: زبون جديد بنفس السعر، والشركة بتتجدد ⇒ الإيجار مكمّل', () {
    final t = DateTime.now();
    final b = book(0);
    b['units'] = [{'id': 'u', 'name': 'المصعبي', 'g': '', 'start': d0(DateTime(t.year, t.month - 2, t.day)), 'cm': 12, 'inst': [], 'leases': [{'start': d0(DateTime(t.year, t.month - 2, t.day + 8)), 'months': 2, 'rent': 3100}]}];
    final ext = Engine(b).extRents();
    expect(ext.length >= 11 && ext.length <= 12, true);
    expect(ext.first['a'], 3100.0);
  });
  test('الاستديو الفاضي: نفترض اتأجر من النهارده بنفس السعر', () {
    final t = DateTime.now();
    final b = book(0);
    b['units'] = [{'id': 'v', 'name': 'فاضي', 'g': '', 'start': d0(DateTime(t.year, t.month - 1, t.day)), 'cm': 24, 'inst': [], 'leases': []}];
    final ext = Engine(b).extRents();
    expect(ext.length >= 12 && ext.length <= 13, true); // كل شهر لحد سنة لقدام
    expect(ext.first['a'], 3200.0);
  });
  test('تجديد الشركة بنفس الدفعات', () {
    final t = DateTime.now();
    final st = DateTime(t.year, t.month - 10, t.day);
    final b = book(0);
    b['units'] = [{'id': 'r', 'name': 'النقبي', 'g': '', 'start': d0(st), 'cm': 12, 'leases': [], 'inst': [{'d': d0(st), 'a': 8000, 'p': true}, {'d': d0(DateTime(st.year, st.month + 6, st.day)), 'a': 8500, 'p': true}]}];
    final ext = Engine(b).extRents();
    final ren = ext.where((e) => (e['a'] as double) < 0).toList();
    expect(ren.length, 2); // 8000 بعد شهرين و8500 بعد 8 شهور — نفس دفعات العقد القديم
    expect(ren.map((e) => e['a']).toList(), [-8000.0, -8500.0]);
  });
}

String d0(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
