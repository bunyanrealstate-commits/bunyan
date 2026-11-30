/// 📋 تقرير آخر اليوم: اللي اتعمل/اتعدّل النهارده + اللي جاي قريب (إيجار هيتلم، دفعة هتتدفع، عقود بتخلص) + المتأخر
import 'js.dart';
import 'store.dart';
import 'engine.dart';

class DailyItem {
  final String d, label, ty; final num amt;
  DailyItem(this.d, this.label, this.ty, this.amt);
  /// داخل (إيجار/مستحقات لي) ولا خارج (دفعة شركة/مصروف/دفعة عليّ) ولا معلومة (عقد بيخلص)
  int get dir => const {'rent': 1, 'recv': 1, 'inst': -1, 'debt': -1, 'exp': -1}[ty] ?? 0;
}

class Daily {
  /// ميعاد التقرير كل يوم (الساعة 10 بالليل)
  static const hour = 22;

  /// اللي اتعمل في اليوم ده (من سجل التعديلات)
  static List<List<String>> done(DateTime day) {
    final a = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch, b = a + 86400000;
    final out = <List<String>>[];
    for (final h in objs(Store.I.S['hist']).reversed) {
      final t = n0(h['t']).toInt(); if (t < a || t >= b) continue;
      final s = str(h['d']).trim(); if (s.isEmpty) continue;
      final tm = DateTime.fromMillisecondsSinceEpoch(t);
      final hm = '${tm.hour.toString().padLeft(2, '0')}:${tm.minute.toString().padLeft(2, '0')}';
      if (out.isNotEmpty && out.last[1] == s) { out.last[2] = '${int.parse(out.last[2]) + 1}'; continue; } // نفس التعديل ورا بعض = سطر واحد
      out.add([hm, s, '1', str(h['by'])]);
    }
    return out;
  }

  static List<DailyItem> _items() {
    try {
      return [for (final x in Engine(Store.I.S, WS: 'all').items()) DailyItem(str(x['d']), str(x['label']), str(x['ty']), n0(x['amt']))];
    } catch (_) { return []; }
  }

  /// النهارده مستحق
  static List<DailyItem> today0() => _items().where((x) => x.d.isNotEmpty && Engine.dd(x.d) == 0).toList();
  /// جاي خلال [days] يوم
  static List<DailyItem> soon([int days = 7]) => (_items().where((x) => x.d.isNotEmpty && Engine.dd(x.d) >= 1 && Engine.dd(x.d) <= days).toList()..sort((a, b) => a.d.compareTo(b.d)));
  /// متأخر (إيجار مااتلمّش / دفعة مااتدفعتش)
  static List<DailyItem> overdue() => (_items().where((x) => x.d.isNotEmpty && Engine.dd(x.d) < 0 && const ['rent', 'inst', 'debt', 'recv'].contains(x.ty)).toList()..sort((a, b) => a.d.compareTo(b.d)));

  static String f(num v) => v.round().abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  /// سطر الإشعار المختصر
  static String summary() {
    final dn = done(DateTime.now()), tdy = today0(), sn = soon(), lt = overdue();
    final inn = sn.where((x) => x.dir > 0).fold<num>(0, (s, x) => s + x.amt), out = sn.where((x) => x.dir < 0).fold<num>(0, (s, x) => s + x.amt);
    final p = <String>[
      '✅ اتعمل النهارده: ${dn.length == 0 ? 'مفيش' : '${dn.length} حاجة'}',
      if (tdy.isNotEmpty) '📌 مستحق النهارده: ${tdy.length}',
      '📅 الأسبوع الجاي: ${sn.length} بند${inn > 0 ? ' • داخل ${f(inn)}' : ''}${out > 0 ? ' • خارج ${f(out)}' : ''}',
      if (lt.isNotEmpty) '🔴 متأخر: ${lt.length} (${f(lt.fold<num>(0, (s, x) => s + x.amt))})',
    ];
    return p.join('\n');
  }

  static bool seenToday() => str(Store.I.cfg['dailySeen']) == iso(today());
  static Future<void> markSeen() async { Store.I.cfg['dailySeen'] = iso(today()); await Store.I.saveCfg(); }
}
