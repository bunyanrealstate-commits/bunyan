/// 🗓 صفحة الاستديو بالتواريخ (أسامه اختار الشكل ده، ديسمبر 2026): اللي جاي بالترتيب، واللي متأخر الأول
/// حسابات بس من غير واجهة — التجربة: dart run tool/ulist_test.dart [bunyan-new.json]
import 'dart:math' as math;
import 'engine.dart';
import 'js.dart';

/// k: rent (ليك) / co (عليك) / end (نهاية عقد المستأجر)
class UEv { final String k; final DateTime d; final double a; final int l, i; final Obj? L; UEv(this.k, this.d, this.a, this.l, this.i, this.L); }

/// تغطية دفعة الشركة من إيجارات الفترة بتاعتها: ok = العقود المتسجلة تكفي، est = تكفي لو اتأجر تاني بنفس السعر
class UCov { final bool ok, est; final double over, short; final String who; UCov(this.ok, this.est, this.over, this.short, this.who); }

class UList {
  /// عقد خلص أو اتوقف = مقفول ومابنجيبش سيرته (قاعدة أسامه)
  static bool ended(Obj L) => truthy(L['exit']) || !Engine.lend(L).isAfter(today());
  static List<int> active(Obj u) { final ls = objs(u['leases']); return [for (var k = 0; k < ls.length; k++) if (!ended(ls[k])) k]..sort((a, b) => str(ls[a]['start']).compareTo(str(ls[b]['start']))); }

  /// كل اللي لسه ما اتدفعش + نهايات العقود، بالترتيب
  static List<UEv> events(Obj u) {
    final ls = objs(u['leases']), r = <UEv>[]; final ac = active(u);
    for (final k in ac) {
      final L = ls[k], rc = Engine.rcv(L);
      for (var i = 0; i < Engine.months(L); i++) { if (!rc.contains(i)) r.add(UEv('rent', Engine.payD(L, i), Engine.la(L, i), k, i, L)); }
    }
    final ins = objs(u['inst']);
    for (var i = 0; i < ins.length; i++) { if (!truthy(ins[i]['p'])) r.add(UEv('co', pd(ins[i]['d']), n0(ins[i]['a']), -1, i, null)); }
    // نهاية آخر عقد بس: لو فيه مستأجر جاي بعده مفيش داعي لتنبيه
    if (ac.isNotEmpty) { final k = ac.reduce((a, b) => Engine.lend(ls[a]).isAfter(Engine.lend(ls[b])) ? a : b); r.add(UEv('end', Engine.lend(ls[k]), 0, k, -1, ls[k])); }
    const o = {'rent': 0, 'end': 1, 'co': 2}; final ix = {for (var i = 0; i < r.length; i++) r[i]: i};
    r.sort((a, b) { var c = a.d.compareTo(b.d); if (c == 0) c = o[a.k]!.compareTo(o[b.k]!); return c != 0 ? c : ix[a]!.compareTo(ix[b]!); });
    return r;
  }

  /// اللي اتدفع: إيجارات العقود الشغالة ودفعات الشركة، الأحدث الأول
  static List<UEv> done(Obj u) {
    final ls = objs(u['leases']), r = <UEv>[];
    for (final k in active(u)) { for (final i in Engine.rcv(ls[k])) { if (i < Engine.months(ls[k])) r.add(UEv('rent', Engine.payD(ls[k], i), Engine.rv(ls[k], i), k, i, ls[k])); } }
    final ins = objs(u['inst']);
    for (var i = 0; i < ins.length; i++) { if (truthy(ins[i]['p'])) r.add(UEv('co', pd(ins[i]['d']), n0(ins[i]['a']), -1, i, null)); }
    r.sort((a, b) => b.d.compareTo(a.d)); return r;
  }

  static int days(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(today().year, today().month, today().day)).inDays;
  static String first(Obj? L) => str(L?['tenant']).trim().split(RegExp(r'\s+')).first;

  static UCov cover(Obj u, int i) {
    final ins = objs(u['inst']), ls = objs(u['leases']); final to = pd(ins[i]['d']), a = n0(ins[i]['a']);
    DateTime? prev; for (final x in ins) { final d = pd(x['d']); if (d.isBefore(to) && (prev == null || d.isAfter(prev))) prev = d; }
    final f0 = prev ?? pd(u['start']); final from = DateTime(f0.year, f0.month, f0.day - n0(u['grace']).toInt());
    var win = 0.0, all = 0.0; final who = <String>{}; DateTime? last; var rent = 0.0;
    for (final L in ls) {
      final rc = Engine.rcv(L);
      for (var j = 0; j < Engine.months(L); j++) {
        if (!rc.contains(j) && ended(L)) continue; final d = Engine.payD(L, j); if (!d.isBefore(to)) continue;
        final v = rc.contains(j) ? Engine.rv(L, j) : Engine.la(L, j); all += v; if (!d.isBefore(from)) { win += v; who.add(first(L)); }
      }
      final e = truthy(L['exit']) ? pd(L['exit']) : Engine.lend(L); if (last == null || e.isAfter(last)) { last = e; rent = n0(L['rent']); }
    }
    // إيجار كذا شهر مقدم بيغطي الدفعات اللي بعده كمان
    for (final x in ins) { if (!pd(x['d']).isAfter(to) && !(truthy(x['p']) && n0(x['at']) <= 0)) all -= n0(x['a']); }
    if (win >= a - .5) return UCov(true, false, win - a, 0, who.length == 1 ? who.first : '');
    if (all >= -.5) return UCov(true, false, 0, 0, '');
    var est = 0.0; if (last != null && last.isBefore(to)) { final s = last.isAfter(from) ? last : from; est = (Engine.dy(s, to) / 30.4).ceil() * rent; }
    return UCov(false, est > 0 && win + est >= a - .5, 0, math.max(0, a - win), '');
  }

  /// إيجار الشركة في الشهر دلوقتي
  static double comp(Obj S, Obj u, [DateTime? at]) { final s = pd(u['start']); var d = at ?? today(); if (d.isBefore(s)) d = s; return Engine(S, WS: 'all').compAt(u, d); }
  /// اللي بيفضل كل شهر من إيجار المستأجر، بسعر الشركة وقت الدفعة الجاية (لو العقد متجدد يحسب بالجديد)
  static double monthly(Obj S, Obj u, Obj L) { final rc = Engine.rcv(L); DateTime? d; for (var i = 0; i < Engine.months(L); i++) { if (!rc.contains(i)) { d = Engine.payD(L, i); break; } } return n0(L['rent']) - comp(S, u, d) - n0(L['icost']); }
  static int partners(Obj S, Obj u) { final g = objs(S['groups']).where((x) => x['id'] == u['g']).firstOrNull; return g == null ? 1 : math.max(1, n0(g['n']).toInt()); }

  /// عقد الشركة الحالي (لو اتجدد = آخر تجديد) بأرقامه ودفعاته الباقية
  static ({DateTime from, DateTime to, double cm, double total, double month, int paidN, int all, double paid, double left, List<UEv> rest}) coCard(Obj u) {
    final rh = objs(u['renHist']), h = rh.isEmpty ? null : rh.last, ins = objs(u['inst']);
    final from = pd(h == null ? u['start'] : h['start']), cm = n0(h == null ? u['cm'] : h['cm']); final cur = [for (final x in ins) if (h == null || n0(x['rn']) == rh.length) x];
    final total = h != null ? n0(h['total']) : truthy(u['total']) ? n(u['total']) : Engine.isumOf(u); final pd0 = cur.where((x) => truthy(x['p'])).toList(); final paid = pd0.fold(0.0, (s, x) => s + n0(x['a']));
    final rest = [for (var i = 0; i < ins.length; i++) if (!truthy(ins[i]['p'])) UEv('co', pd(ins[i]['d']), n0(ins[i]['a']), -1, i, null)]..sort((a, b) => a.d.compareTo(b.d));
    final e = addM(from, cm); return (from: from, to: DateTime(e.year, e.month, e.day - 1), cm: cm, total: total, month: cm == 0 ? 0 : total / cm, paidN: pd0.length, all: cur.length, paid: paid, left: rest.fold(0.0, (s, x) => s + x.a), rest: rest);
  }

  /// عقد العميل بأرقامه وإيجاراته الباقية
  static ({double months, double total, int paidN, int all, double paid, double left, List<UEv> rest}) tnCard(Obj u, int k) {
    final L = objs(u['leases'])[k], rc = Engine.rcv(L); final m = Engine.months(L); var paid = 0.0, pn = 0; final rest = <UEv>[];
    for (var i = 0; i < m; i++) { paid += Engine.ppA(L, i); if (rc.contains(i)) { paid += Engine.rv(L, i); pn++; } else { rest.add(UEv('rent', Engine.payD(L, i), Engine.la(L, i), k, i, L)); } }
    final left = rest.fold(0.0, (s, x) => s + x.a); return (months: Engine.mBtw(pd(L['start']), Engine.lend(L)), total: paid + left, paidN: pn, all: m, paid: paid, left: left, rest: rest);
  }

  /// أول إيجار جاي الفرش بيكمل عنده (من العقود المتسجلة). null = العقود المتسجلة مش كفاية
  static DateTime? furnDone(Engine e, Obj u, double left) {
    final f = e.sh(u); var need = left;
    for (final x in events(u)) {
      if (x.k != 'rent') continue; final L = x.L!;
      need -= (x.a - (e.compAt(u, x.d) + n0(L['icost'])) * Engine.lf(L, x.i)) * f; if (need <= .5) return x.d;
    }
    return null;
  }

  /// الاستديو الفاضي: (أقل إيجار يغطي الشركة، أقل إيجار يرجّع الفرش كمان لحد آخر العقد)
  static (int, int)? minRent(Obj S, Obj u) {
    final ce = addM(pd(u['start']), n0(u['cm'])); final s = pd(u['start']).isAfter(today()) ? pd(u['start']) : today(); if (!ce.isAfter(s)) return null;
    final m = math.max(1.0, Engine.dy(s, ce) / 30.4375); final c = comp(S, u); if (c <= 0) return null;
    final p = Engine(S, WS: 'all').projU(u); final f = Engine(S, WS: 'all').sh(u); final left = p == null ? n0(u['furn']) : (p['left'] as double) / (f == 0 ? 1 : f);
    final mm = (m - m.round()).abs() < .1 ? m.round().toDouble() : m; return (c.ceil(), (c + left / mm).ceil());
  }
}
