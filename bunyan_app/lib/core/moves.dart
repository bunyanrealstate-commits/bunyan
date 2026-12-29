/// 💵 كشف الحركات الحقيقي للمساعد: كل فلوس دخلت أو خرجت من الرصيد بتاريخها الفعلي
/// (نفس بنود Engine.mvO بالظبط — مجموعهم + البداية = الرصيد. التجربة: dart run tool/moves_test.dart)
import 'engine.dart';
import 'js.dart';

class Moves {
  static String _d(dynamic at) => iso(DateTime.fromMillisecondsSinceEpoch(n0(at).toInt()));
  static String gName(Obj S, dynamic g) => truthy(g) ? str(objs(S['groups']).where((x) => x['id'] == g).firstOrNull?['name'] ?? g) : 'بدون مجموعة';

  /// الأحدث الأول. كل صف: {d, a, w, k, unit, group}
  static List<Map<String, dynamic>> list(Obj S, {String ws = 'all'}) {
    final e = Engine(S, WS: ws), t = today(), r = <Map<String, dynamic>>[];
    void add(String d, double a, String k, String w, {String unit = '', dynamic g}) { if (a != 0) r.add({'d': d, 'a': a, 'k': k, 'w': w, if (unit.isNotEmpty) 'unit': unit, 'group': gName(S, g)}); }
    for (final u in e.SU()) {
      final nm = str(u['name']), g = u['g'];
      for (final i in objs(u['inst'])) { if (truthy(i['p']) && n0(i['at']) > 0) add(_d(i['at']), -n0(i['a']), 'دفعة شركة', 'دفعة شركة ${str(u['company'])} (ميعادها ${str(i['d'])})', unit: nm, g: g); }
      if (truthy(u['fp']) && n0(u['fat']) > 0) add(_d(u['fat']), -n0(u['furn']), 'فرش', 'فرش', unit: nm, g: g);
      for (final L in objs(u['leases'])) {
        final w = str(L['tenant']);
        for (final i in Engine.rcv(L)) { if (n0(idx(L['rat'], i)) > 0) add(_d(idx(L['rat'], i)), Engine.rv(L, i), 'إيجار', 'إيجار من $w — دفعة ${i + 1} (ميعادها ${iso(Engine.payD(L, i))})', unit: nm, g: g); }
        if (truthy(L['penp']) && n0(L['pat']) > 0) add(_d(L['pat']), n0(L['pen']), 'شرط جزائي', 'شرط جزائي من $w', unit: nm, g: g);
        if (truthy(L['adv']) && n0(L['advat']) > 0) add(_d(L['advat']), n0(L['adv']), 'مقدم', '${truthy(L['fee']) ? 'رسوم عقد' : 'مقدم'} من $w', unit: nm, g: g);
        for (final x in objs(L['pp'])) { if (n0(x['at']) > 0) add(_d(x['at']), n0(x['a']), 'إيجار', 'جزء من إيجار دفعة ${n0(x['i']).toInt() + 1} من $w', unit: nm, g: g); }
        for (final m in Engine.icM(L)) { if (!m.key.isAfter(t)) add(iso(m.key), -m.value, 'نت', 'نت', unit: nm, g: g); }
        if (truthy(L['rme']) && truthy(L['router']) && !pd(L['start']).isAfter(t)) add(str(L['start']), -n0(L['router']), 'نت', 'راوتر', unit: nm, g: g);
      }
    }
    for (final x in e.SE()) {
      final un = truthy(x['u']) ? e.U(x['u']) : null; final c = truthy(x['n']) ? n(x['n']).toInt() : 1;
      for (var i = 0; i < c; i++) { final d = addM(pd(x['d']), i); if (!d.isAfter(t)) add(iso(d), -n0(x['a']), 'مصروف', 'مصروف ${str(x['w'])}', unit: un == null ? '' : str(un['name']), g: un == null ? x['g'] : un['g']); }
    }
    for (final x in objs(S['dep'])) {
      if (x['mode'] == 'chq') continue;
      final un = truthy(x['uid']) ? e.U(x['uid']) : null; final g = un == null ? '' : str(un['g']);
      if (ws != 'all' && g != (ws == '-' ? '' : ws)) continue;
      final s = x['k'] == 't' ? 1 : -1, nm = un == null ? '' : str(un['name']);
      if (n0(x['at']) > 0) add(_d(x['at']), s * n0(x['a']), 'تأمين', 'تأمين كاش ${str(x['w'])}', unit: nm, g: g);
      if (truthy(x['r']) && n0(x['rat']) > 0) add(_d(x['rat']), -s * n0(x['a']), 'رد تأمين', 'رد تأمين ${str(x['w'])}', unit: nm, g: g);
    }
    for (final a in objs(S['adj'])) {
      if (n0(a['at']) > 0 && (ws == 'all' || str(a['g']) == (ws == '-' ? '' : ws))) add(_d(a['at']), n0(a['a']), {'draw': 'سحب', 'hold': 'حجز استديو', 'book': 'عربون حجز', 'bookk': 'عربون حجز'}[str(a['k'])] ?? 'حركة رصيد', str(a['w']), g: a['g']);
    }
    final o = {for (var i = 0; i < r.length; i++) r[i]: i};
    r.sort((a, b) { final c = str(b['d']).compareTo(str(a['d'])); return c != 0 ? c : o[a]!.compareTo(o[b]!); });
    return r;
  }

  /// أداة money_moves
  static Map<String, dynamic> query(Obj S, Map<String, dynamic> a, String Function(String) nz) {
    final fr = str(a['from']), to = str(a['to']), dir = str(a['direction']), gq = nz(str(a['group']));
    final words = nz(str(a['text'])).split(' ').where((w) => w.isNotEmpty).toList();
    var ws = 'all';
    if (gq.isNotEmpty) {
      final gs = objs(S['groups']); final hit = gs.where((g) => nz(str(g['name'])) == gq).firstOrNull ?? gs.where((g) => nz(str(g['name'])).replaceFirst('مع ', '') == gq.replaceFirst('مع ', '')).firstOrNull;
      if (hit == null) return {'error': 'ملقيتش مجموعة بالاسم ده', 'groups': [for (final g in gs) str(g['name'])]};
      ws = str(hit['id']);
    }
    final m = list(S, ws: ws).where((x) => (fr.isEmpty || str(x['d']).compareTo(fr) >= 0) && (to.isEmpty || str(x['d']).compareTo(to) <= 0)
        && (dir != 'in' || (x['a'] as double) > 0) && (dir != 'out' || (x['a'] as double) < 0)
        && words.every(nz('${x['k']} ${x['w']} ${x['unit'] ?? ''} ${x['group']}').contains)).toList();
    double sum(bool Function(double) f) => m.fold<double>(0, (s, x) => f(x['a'] as double) ? s + (x['a'] as double) : s);
    return {'count': m.length, 'total_in': sum((v) => v > 0), 'total_out': sum((v) => v < 0), 'net': sum((_) => true),
      'rents_in': m.where((x) => x['k'] == 'إيجار').fold<double>(0, (s, x) => s + (x['a'] as double)),
      if (m.length > 80) 'note': 'معروض أحدث 80 حركة بس، والمجاميع لكل الحركات', 'moves': m.take(80).toList()};
  }

  /// ملخص بيتبعت مع كل سؤال: رصيد كل مجموعة + حركات آخر 10 أيام
  static String brief(Obj S) {
    String f(num v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);
    final b = StringBuffer('رصيد كل مجموعة: ${[for (final g in objs(S['groups'])) '${str(g['name'])}: ${f(Engine(S, WS: str(g['id'])).cashNow())}'].join(' | ')}');
    final d0 = iso(today().subtract(const Duration(days: 10))); final m = list(S).where((x) => str(x['d']).compareTo(d0) >= 0).toList();
    b.writeln('\nحركات الفلوس الفعلية آخر 10 أيام في كل المجموعات (+ دخل، − خرج):');
    if (m.isEmpty) b.writeln('مفيش');
    for (final x in m.take(40)) { b.writeln('${x['d']} ${(x['a'] as double) > 0 ? '+' : ''}${f(x['a'] as double)} ${x['w']}${x['unit'] == null ? '' : ' • ${x['unit']}'} • ${x['group']}'); }
    if (m.length > 40) b.writeln('… و${m.length - 40} كمان (استخدم money_moves)');
    return b.toString();
  }

  /// أقرب تاريخ لنفس الدفعة على يوم دفع جديد (28 يناير ← يوم 1 = 1 فبراير، 20 ← يوم 15 = نفس الشهر)
  static String moveDay(String d, int day) {
    final x = pd(d); DateTime? best;
    for (var k = -1; k <= 1; k++) { final last = DateTime(x.year, x.month + k + 1, 0).day; final c = DateTime(x.year, x.month + k, day > last ? last : day); if (best == null || c.difference(x).abs() < best.difference(x).abs()) best = c; }
    return iso(best!);
  }
}
