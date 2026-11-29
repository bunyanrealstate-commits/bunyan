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
}
