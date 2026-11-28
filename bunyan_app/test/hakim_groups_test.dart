// نسخة حكيم: «مع عمرو وحكيم» لازم تظهر، و«مع عمرو» لوحدها تتشال
import 'package:flutter_test/flutter_test.dart';
import 'package:bunyan/core/store.dart';

void main() {
  test('نسخة حكيم: مجموعة عمرو وحكيم بتفضل', () {
    final o = <String, dynamic>{
      'groups': [
        {'id': 'a', 'name': 'مع عمرو', 'pn': 'أنا، أسامة'},
        {'id': 'h', 'name': 'مع حكيم'},
        {'id': 'ah', 'name': 'مع عمرو وحكيم'},
      ],
      'units': [{'id': 'u1', 'g': 'a'}, {'id': 'u2', 'g': 'h'}, {'id': 'u3', 'g': 'ah'}],
      'exp': [{'g': 'a'}, {'u': 'u3'}], 'dep': [{'uid': 'u1'}, {'uid': 'u3'}], 'adj': [{'g': 'ah'}],
      'gp': {'a': [], 'h': [], 'ah': []}, 'gc': {'a': 1, 'h': 2, 'ah': 3},
    };
    Store.noAmr(o);
    expect([for (final g in o['groups'] as List) g['name']], ['مع حكيم', 'مع عمرو وحكيم']);
    expect([for (final u in o['units'] as List) u['id']], ['u2', 'u3']);
    expect((o['exp'] as List).length, 1);
    expect((o['dep'] as List).length, 1);
    expect((o['gp'] as Map).keys.toSet(), {'h', 'ah'});
    expect(Store.amrOnly({'name': 'مع عمرو وحكيم'}), false);
    expect(Store.amrOnly({'name': 'مع عمرو'}), true);
  });
}
