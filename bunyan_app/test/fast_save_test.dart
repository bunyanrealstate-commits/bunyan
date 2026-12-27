import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bunyan/core/actions.dart';
import 'package:bunyan/core/engine.dart';
import 'package:bunyan/core/js.dart';
import 'package:bunyan/core/store.dart';

void main() {
  test('استلام الإيجار يسمع في الرصيد فوراً قبل ما الحفظ يخلص، والتراجع شغال', () async {
    SharedPreferences.setMockInitialValues({});
    final S = <String, dynamic>{'groups': [<String, dynamic>{'id': 'g', 'name': 'ج'}], 'gc': <String, dynamic>{'g': 1000}, 'adj': [], 'exp': [], 'dep': [], 'hist': [], 'units': [<String, dynamic>{'id': 'u', 'name': 'س', 'g': 'g', 'company': 'ش', 'start': '2026-01-01', 'cm': 12, 'total': 12000, 'furn': 0, 'inst': [], 'leases': [<String, dynamic>{'id': 'l', 'tenant': 'م', 'start': '2026-01-01', 'end': '2027-01-01', 'rent': 3000, 'months': 12, 'rcv': <dynamic>[], 'rat': <String, dynamic>{}, 'rav': <String, dynamic>{}, 'docs': [<String, dynamic>{'d': 'data:image/jpeg;base64,${'A' * 9000}'}]}]}]};
    await Store.I.initTest(S);
    double cash() => Engine(Store.I.S, WS: 'g').cashNow();
    expect(cash(), 1000);
    double? seen; void l() => seen ??= cash();
    Store.I.addListener(l);
    final f = Act.rentPaid(objs(S['units']).first, 0, 0);
    expect(seen, 4000);
    await f; Store.I.removeListener(l);
    final h = objs(Store.I.S['hist']).first;
    expect(Store.I.canUndo(h), true);
    await Store.I.undo(h);
    expect(cash(), 1000);
  });
}
// بيتشغّل مع كل نسخة
