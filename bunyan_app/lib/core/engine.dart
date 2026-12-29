/// محرك الحسابات — منقول سطر بسطر من بنيان (JavaScript) علشان الأرقام تطلع زي ما هي بالظبط.
/// كل دالة هنا ليها نفس اسم الدالة الأصلية.
import 'dart:math' as math;
import 'js.dart';

class Engine {
  Obj S;
  /// المجموعة المختارة: 'all' أو '-' (بدون مجموعة) أو id المجموعة
  String WS;
  Engine(this.S, {this.WS = 'all'});

  List<Obj> get units => objs(S['units']);

  /* ───── المجموعات والنِسب ───── */
  double shR(dynamic id) {
    final g = objs(S['groups']).where((x) => x['id'] == id).firstOrNull;
    if (g == null || !(n(g['share']) > 0)) return 1;
    final gn = truthy(g['n']) ? n(g['n']) : 1.0;
    return (!truthy(g['custom']) && gn > 1) ? 1 / n(g['n']) : n(g['share']) / 100;
  }
  double shg(dynamic id) => S['pmode'] == 'me' ? shR(id) : 1;
  double sh(Obj u) => shg(u['g']);

  bool inW(Obj u) => WS == 'all' || (WS == '-' ? !truthy(u['g']) : str(u['g']) == WS);
  Obj? U(dynamic id) => units.where((x) => x['id'] == id).firstOrNull;
  bool inE(Obj x) {
    if (truthy(x['u'])) { final u = U(x['u']); return u != null ? inW(u) : false; }
    return WS == 'all' || (WS == '-' ? !truthy(x['g']) : str(x['g']) == WS);
  }
  List<Obj> SU() => units.where(inW).toList();
  List<Obj> SE() => objs(S['exp']).where(inE).toList();

  static double isumOf(Obj u) => objs(u['inst']).fold(0.0, (s, i) => s + n0(i['a']));

  /* ───── عقود الإيجار ───── */
  static int months(Obj L) => n0(L['months']).toInt();
  static List<Obj> sch(Obj L) => objs(L['sch']);
  static bool hasSch(Obj L) => truthy(L['sch']);
  static double schA(Obj L, int i) { final s = sch(L); return i >= 0 && i < s.length ? n0(s[i]['a']) : 0; }
  static double schF(Obj L, int i) { final b = n0(L['rent']) + n0(L['inet']); return b > 0 ? schA(L, i) / b : 1; }
  static DateTime schD(Obj L, int i) { final s = sch(L); if (s.isEmpty) return pd(L['start']); return pd(s[math.max(0, math.min(i, s.length - 1))]['d']); }
  static DateTime schE(Obj L) {
    final s = sch(L);
    if (months(L) < s.length) return pd(s[months(L)]['d']);
    if (truthy(L['end'])) return pd(L['end']);
    final x = s.isNotEmpty ? s.last : null; final d = x != null ? pd(x['d']) : pd(L['start']);
    return DateTime(d.year, d.month, d.day + 30);
  }
  static bool xdLast(Obj L) => n(L['xd']) > 0 && same(L['orig'], L['months']);
  static double lf(Obj L, int i) => hasSch(L) ? schF(L, i) : ((xdLast(L) && i == months(L) - 1) ? math.min(1.0, n(L['xd']) / 30) : 1.0);
  static double la(Obj L, int i) {
    final ov = idx(L['ov'], i);
    if (truthy(L['ov']) && ov != null) return n(ov);
    return hasSch(L) ? schA(L, i) : (n0(L['rent']) + n0(L['inet'])) * lf(L, i);
  }
  static double lm(Obj L) { var q = 0.0; for (var i = 0; i < months(L); i++) { q += lf(L, i); } return q; }
  static DateTime lend(Obj L) {
    if (hasSch(L)) return schE(L);
    var e = addM(pd(L['start']), xdLast(L) ? months(L) - 1 : months(L));
    if (xdLast(L)) e = DateTime(e.year, e.month, e.day + n(L['xd']).toInt());
    return e;
  }
  static DateTime payD(Obj L, int i) {
    if (hasSch(L)) return schD(L, i);
    if (truthy(L['stubx']) && truthy(L['shv']) && i == 0) return pd(L['start']);
    final s = pd(L['start']); final y = s.year; final m = s.month - 1 + i + n0(L['sh']).toInt();
    final last = DateTime(y, m + 2, 0).day;
    return DateTime(y, m + 1, math.min(truthy(L['day']) ? n(L['day']).toInt() : s.day, last));
  }
  /// 🌐 خصم النت: أسامة (21 ديسمبر 2026) — النت بيتخصم 100 كل شهر بشهره، مش مرة واحدة على قد مدة الدفعة المقدمة
  static List<MapEntry<DateTime, double>> icM(Obj L) {
    final c = n0(L['icost']); final r = <MapEntry<DateTime, double>>[]; if (c == 0) return r;
    if (!hasSch(L)) { for (var i = 0; i < months(L); i++) { r.add(MapEntry(payD(L, i), c * lf(L, i))); } return r; }
    final q = lm(L); final s = pd(L['start']);
    for (var k = 0; k < q.ceil(); k++) { r.add(MapEntry(addM(s, k), c * math.min(1.0, q - k))); }
    return r;
  }
  static double ppA(Obj L, int i) => objs(L['pp']).fold(0.0, (s, x) => s + (same(x['i'], i) ? n0(x['a']) : 0));
  static double ppT(Obj L) => objs(L['pp']).fold(0.0, (s, x) => s + n0(x['a']));
  static List<int> rcv(Obj L) => lst(L['rcv']).map((e) => n(e).toInt()).toList();
  static double rv(Obj L, int i) { final r = idx(L['rav'], i); return (truthy(L['rav']) && r != null) ? n(r) : la(L, i); }
  static double furMo(Obj u) { var m = 0.0; for (final L in objs(u['leases'])) { for (final i in rcv(L)) { if (i < months(L)) m += lf(L, i); } } return m; }

  /* ───── الكاش ───── */
  double cashBase() {
    final gc = obj(S['gc']) ?? {};
    if (WS == 'all') return n0(S['cash']) + gc.values.fold(0.0, (s, x) => s + n(x));
    return WS == '-' ? n0(S['cash']) : n0(gc[WS]);
  }

  /// كل الحركات اللي حصلت بعد لحظة ot (mine = نصيبي بس)
  double mvO(num ot, [bool mine = false]) {
    final od = iso(DateTime.fromMillisecondsSinceEpoch(ot.toInt())); final t = today(); var c = 0.0;
    for (final u in SU()) {
      final f = mine ? shR(u['g']) : 1.0;
      for (final i in objs(u['inst'])) { if (truthy(i['p']) && n0(i['at']) > ot) c -= n(i['a']) * f; }
      if (truthy(u['fp']) && n0(u['fat']) > ot) c -= n0(u['furn']) * f;
      for (final L in objs(u['leases'])) {
        for (final i in rcv(L)) { if (n0(idx(L['rat'], i)) > ot) { final r = idx(L['rav'], i); c += (r != null ? n(r) : la(L, i)) * f; } }
        if (truthy(L['penp']) && n0(L['pat']) > ot) c += n0(L['pen']) * f;
        if (truthy(L['adv']) && n0(L['advat']) > ot) c += n(L['adv']) * f;
        for (final x in objs(L['pp'])) { if (n0(x['at']) > ot) c += n0(x['a']) * f; }
        for (final m in icM(L)) { if (!m.key.isAfter(t) && iso(m.key).compareTo(od) > 0) c -= m.value * f; }
        if (truthy(L['rme']) && truthy(L['router']) && !pd(L['start']).isAfter(t) && str(L['start']).compareTo(od) > 0) c -= n(L['router']) * f;
      }
    }
    for (final x in SE()) {
      final un = truthy(x['u']) ? U(x['u']) : null;
      final f = mine ? (un != null ? shR(un['g']) : shR(x['g'])) : 1.0;
      final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1;
      for (var i = 0; i < cnt; i++) { final d = addM(pd(x['d']), i); if (!d.isAfter(t) && iso(d).compareTo(od) > 0) c -= n(x['a']) * f; }
    }
    { // 🔐 التأمين الكاش سيولة معاك لحد ما يترد — بيتحسب في نقدي المجموعة اللي الاستديو بتاعها
      for (final x in objs(S['dep'])) {
        if (x['mode'] == 'chq') continue;
        if (WS != 'all') { final un = truthy(x['uid']) ? U(x['uid']) : null; final g = un == null ? '' : str(un['g']); if (g != (WS == '-' ? '' : WS)) continue; }
        final s = x['k'] == 't' ? 1 : -1; final a = n0(x['a']);
        if (n0(x['at']) > ot) c += s * a;
        if (truthy(x['r']) && n0(x['rat']) > ot) c -= s * a;
      }
    }
    for (final a in objs(S['adj'])) {
      if (n(a['at']) > ot && (WS == 'all' || str(a['g']) == (WS == '-' ? '' : WS))) c += n(a['a']);
    }
    return c;
  }
  double cashNow() => cashBase() + mvO(0);

  /* ───── الربح على الإيجار المقبوض ─────
     طريقة أسامة (ديسمبر 2026): الإيجار اللي اتقبض بيرجّع الأول تمن الفرش ومصاريف الاستديو،
     ومفيش مكسب بيتحسب للاستديو غير بعد ما الفرش يرجع كله.
     لكل استديو: اللي فضل = الإيجار المقبوض − إيجار الشركة عن نفس المدة − مصاريف الاستديو
       • لو اللي فضل أقل من صفر  → خسارة بالفرق (والفرش لسه مارجعش)
       • لو أقل من تمن الفرش      → مكسب 0، وفاضل (الفرش − اللي فضل) عشان يرجع
       • لو أكتر                  → المكسب = اللي فضل − تمن الفرش
     + استرداد الأثاث لو عقد الشركة خلص، − المصاريف العامة (اللي مش على استديو). */
  /// إيجار الشركة الشهري في تاريخ معيّن (طلب أسامة، ديسمبر 2026): لو العقد اتجدد (renHist)
  /// كل فترة ليها سعرها — العقد الجديد مايتحمّلش على شهور العقد القديم (زي النقبي: نوفمبر وديسمبر ببلاش، و2027 بـ27,000).
  /// من غير تجديد = نفس الحساب القديم بالظبط (الإجمالي ÷ الشهور).
  double compAt(Obj u, DateTime d) {
    final cm = truthy(u['cm']) ? n(u['cm']) : 1.0; final tot = truthy(u['total']) ? n(u['total']) : isumOf(u);
    final rh = objs(u['renHist']); if (rh.isEmpty) return tot / cm;
    final cm0 = cm - rh.fold<double>(0, (s, h) => s + n0(h['cm'])), t0 = tot - rh.fold<double>(0, (s, h) => s + n0(h['total']));
    var r = cm0 > 0 ? t0 / cm0 : 0.0;
    for (final h in rh) { if (truthy(h['start']) && n0(h['cm']) > 0 && !d.isBefore(pd(h['start']))) r = n0(h['total']) / n0(h['cm']); }
    return r;
  }

  /// 🔑 القاعدة الواحدة لأي مكسب في البرنامج: الفرش يرجع الأول، وبعده يبدأ المكسب.
  /// cover = الإيجار − إيجار الشركة عن نفس المدة − المصاريف. بترجّع (المكسب، اللي فاضل من الفرش).
  static (double, double) furnFirst(double cover, double fu) => cover < 0 ? (cover, fu) : cover < fu ? (0.0, fu - cover) : (cover - fu, 0.0);

  Map<String, double> rcvP() {
    final t = today(); var rev = 0.0, mo = 0.0, profit = 0.0, fLeft = 0.0, fBack = 0.0, gx = 0.0;
    final ux = <dynamic, double>{};
    for (final x in SE()) {
      final un = truthy(x['u']) ? U(x['u']) : null; final f = un != null ? sh(un) : shg(x['g']);
      final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1; var a = 0.0;
      for (var i = 0; i < cnt; i++) { if (!addM(pd(x['d']), i).isAfter(t)) a += n(x['a']) * f; }
      if (un != null) { ux[un['id']] = (ux[un['id']] ?? 0) + a; } else { gx += a; }
    }
    for (final u in SU()) {
      final f = sh(u); final cm = truthy(u['cm']) ? n(u['cm']) : 1.0;
      final fu = n0(u['furn']) * f;
      var R = 0.0, m = 0.0, cc = 0.0;
      for (final L in objs(u['leases'])) {
        for (final i in rcv(L)) {
          if (i >= months(L)) continue;
          final mm = lf(L, i); R += (rv(L, i) + ppA(L, i)) * f; m += mm; cc += compAt(u, payD(L, i)) * mm;
        }
      }
      final cover = R - cc * f - (ux[u['id']] ?? 0);
      final (p0, left) = furnFirst(cover, fu); var p = p0;
      if (!addM(pd(u['start']), cm).isAfter(t)) p += n0(u['salv']) * f;
      rev += R; mo += m; profit += p; fLeft += left; fBack += fu - left;
    }
    profit -= gx;
    return {'rev': rev, 'cost': rev - profit, 'profit': profit, 'mo': mo, 'fLeft': fLeft, 'fBack': fBack};
  }

  /// تفاصيل كل استديو بطريقة «الفرش يرجع الأول» (للشاشة اللي بتشرح الرقم)
  List<Map<String, dynamic>> rcvPUnits() {
    final t = today(); final out = <Map<String, dynamic>>[]; final ux = <dynamic, double>{};
    for (final x in SE()) {
      final un = truthy(x['u']) ? U(x['u']) : null; if (un == null) continue; final f = sh(un);
      final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1;
      for (var i = 0; i < cnt; i++) { if (!addM(pd(x['d']), i).isAfter(t)) ux[un['id']] = (ux[un['id']] ?? 0) + n(x['a']) * f; }
    }
    for (final u in SU()) {
      final f = sh(u); final cm = truthy(u['cm']) ? n(u['cm']) : 1.0;
      final fu = n0(u['furn']) * f;
      var R = 0.0, m = 0.0, cc = 0.0;
      for (final L in objs(u['leases'])) { for (final i in rcv(L)) { if (i >= months(L)) continue; final mm = lf(L, i); R += (rv(L, i) + ppA(L, i)) * f; m += mm; cc += compAt(u, payD(L, i)) * mm; } }
      final ex = ux[u['id']] ?? 0; final cover = R - cc * f - ex;
      final (p0, left) = furnFirst(cover, fu); var p = p0;
      final sv = !addM(pd(u['start']), cm).isAfter(t) ? n0(u['salv']) * f : 0.0;
      out.add({'u': u, 'R': R, 'm': m, 'comp': cc * f, 'ex': ex, 'cover': cover, 'fu': fu, 'left': left, 'sv': sv, 'p': p + sv});
    }
    return out;
  }

  /* ───── فلوس الشراكة ───── */
  double gpTot(dynamic id) => lst(obj(S['gp'])?[id]).fold(0.0, (s, x) => s + n0(obj(x)?['a']));
  static List<double> shares(Obj g) {
    final nn = math.max(2, truthy(g['n']) ? n(g['n']).toInt() : 2);
    final me = truthy(g['custom']) ? (truthy(g['share']) ? n(g['share']) : 50.0) : 100.0 / nn;
    final rest = (100 - me) / (nn - 1);
    return [me, for (var i = 1; i < nn; i++) rest];
  }
  double gpMine(Obj g) => gpTot(g['id']) * (S['pmode'] == 'me' ? shares(g)[0] / 100 : 1);

  /* ───── المركز المالي (اللي ليك واللي عليك) ───── */
  Map<String, double> fpos() {
    final t = today(); final tm = ms(t);
    final r = <String, double>{'cash': cashNow(), 'rcv': 0, 'accU': 0, 'preCo': 0, 'preI': 0, 'fur': 0, 'depP': 0, 'due': 0, 'accCo': 0, 'unr': 0, 'furPay': 0, 'depH': 0, 'fut': 0};
    void add(String k, double v) => r[k] = r[k]! + v;
    for (final u in SU()) {
      final f = sh(u); final b = pd(u['start']); final e = addM(b, n(u['cm']));
      final span = ms(e) - ms(b);
      final fe = math.max(0.0, math.min(1.0, (tm - ms(b)) / (span == 0 ? 1 : span)));
      final tot = truthy(u['total']) ? n(u['total']) : isumOf(u);
      final C = tot * fe;
      var P = 0.0, D = 0.0, AM = 0.0;
      for (final i in objs(u['inst'])) {
        final a = n0(i['a']);
        if (truthy(i['p'])) { P += a; } else if (!pd(i['d']).isAfter(t)) { D += a; } else { add('fut', a * f); }
      }
      final x = P + D - C; add('due', D * f);
      if (x >= 0) { add('preCo', x * f); } else { add('accCo', -x * f); }
      if (truthy(n0(u['furn']))) {
        final cm = truthy(u['cm']) ? n(u['cm']) : 1.0;
        add('fur', math.max(0.0, n0(u['furn']) - n0(u['furn']) / cm * furMo(u)) * f);
        if (!truthy(u['fp'])) add('furPay', n(u['furn']) * f);
      }
      for (final L in objs(u['leases'])) {
        var E = 0.0, R = 0.0, B = 0.0, Ip = 0.0, Ia = 0.0, m = 0.0;
        final rc = rcv(L); final M = months(L);
        for (var i = 0; i < M; i++) {
          final d0 = payD(L, i); if (d0.isAfter(t)) continue;
          final d1 = i < M - 1 ? payD(L, i + 1) : lend(L);
          final fr = math.max(0.0, math.min(1.0, (tm - ms(d0)) / math.max(1, ms(d1) - ms(d0))));
          E += (rv(L, i) + (same(L['advp'], i) ? n0(L['advA']) : 0) + ppA(L, i)) * fr;
          if (!rc.contains(i)) B += la(L, i);
          Ip += n0(L['icost']) * lf(L, i); Ia += n0(L['icost']) * lf(L, i) * fr; m += lf(L, i) * fr;
        }
        if (!pd(L['start']).isAfter(t)) {
          E += (!L.containsKey('advA') && !L.containsKey('stubA')) ? n0(L['adv']) : n0(L['stubA']);
          if (truthy(L['rme']) && truthy(L['router'])) Ip += n0(L['router']);
        }
        final lmv = lm(L);
        Ia += m * (truthy(L['rme']) ? n0(L['router']) / (lmv == 0 ? 1 : lmv) : 0);
        var AR = 0.0;
        for (final i in rc) {
          R += rv(L, i);
          if (i < M) {
            final d0 = payD(L, i); final d1 = i < M - 1 ? payD(L, i + 1) : lend(L);
            if (d1.isAfter(t)) {
              final s0 = d0.isAfter(t) ? d0 : t;
              final ff = math.max(0.0, math.min(1.0, (ms(d1) - ms(s0)) / math.max(1, ms(d1) - ms(d0))));
              AR += rv(L, i) * ff; AM += (ms(d1) - ms(s0)) / (864e5 * 30.4375);
            }
          }
        }
        R += n0(L['adv']) + ppT(L);
        if (truthy(L['penp']) && truthy(L['pen'])) { R += n(L['pen']); if (truthy(L['exit']) && !pd(L['exit']).isAfter(t)) E += n(L['pen']); }
        final y = R + B - E; add('rcv', B * f);
        if (y >= 0) { add('unr', math.max(0.0, y - AR) * f); } else { add('accU', -y * f); }
        add('preI', (Ip - Ia) * f);
      }
      if (AM > 0) { final cm = truthy(u['cm']) ? n(u['cm']) : 1.0; add('preCo', -(tot / cm * AM * f)); }
    }
    if (r['preCo']! < 0) { add('accCo', -r['preCo']!); r['preCo'] = 0; }
    {
      for (final x in objs(S['dep'])) {
        if (truthy(x['r']) || x['mode'] == 'chq') continue;
        if (WS != 'all') { final un = truthy(x['uid']) ? U(x['uid']) : null; if ((un == null ? '' : str(un['g'])) != (WS == '-' ? '' : WS)) continue; }
        if (x['k'] == 't') { add('depH', n0(x['a'])); } else { add('depP', n0(x['a'])); }
      }
    }
    r['ptn'] = 0; r['gpm'] = 0;
    if (S['pmode'] == 'me') r['ptn'] = mvO(0) - mvO(0, true);
    for (final g in objs(S['groups'])) { if (WS == 'all' || WS == g['id']) add('gpm', gpMine(g)); }
    r['A'] = r['cash']! + r['rcv']! + r['accU']! + r['preCo']! + r['preI']! + r['fur']! + r['depP']! + r['gpm']!;
    r['L'] = r['due']! + r['accCo']! + r['unr']! + r['furPay']! + r['depH']! + r['ptn']!;
    r['eq'] = r['A']! - r['L']!;
    return r;
  }

  /* ───── المواعيد: دفعات الشركة، الإيجارات، نهاية العقود، المصاريف (items في القديم) ───── */
  static String nthT(int k, num of, String last) { final o = of.ceil(); if (!(o > 1)) return ''; return k >= o ? ' ($last $k/$o)' : ' ($k من $o)'; }
  static int dd(String d) => ((ms(pd(d)) - ms(today())) / 864e5).round();
  List<Map<String, dynamic>> items() {
    final t = today(); final r = <Map<String, dynamic>>[];
    void P(String ty, String id, String d, String label, num amt, List<int> offs, [Map<String, dynamic>? x]) => r.add({'ty': ty, 'id': id, 'd': d, 'label': label, 'amt': amt, 'offs': offs, ...?x});
    for (final u in SU()) {
      final inst = objs(u['inst']);
      for (var k = 0; k < inst.length; k++) {
        final i = inst[k]; if (truthy(i['p'])) continue;
        final g = inst.where((j) => truthy(j['rn']) == truthy(i['rn'])).toList();
        P('inst', '${u['id']}i$k', str(i['d']), 'دفعة ${str(u['company']).isEmpty ? 'الشركة' : str(u['company'])} - ${str(u['name'])}${truthy(i['rn']) ? ' — العقد المجدد' : ''}${nthT(g.indexOf(i) + 1, g.length, 'الأخيرة')}', n0(i['a']), [30, 21, 14, 7, 2, 0], {'u': u['id'], 'k': k});
      }
      final ls = objs(u['leases']);
      for (var k = 0; k < ls.length; k++) {
        final L = ls[k]; final rc = rcv(L);
        for (var i = 0; i < months(L); i++) { if (!rc.contains(i)) P('rent', '${u['id']}l${k}_$i', iso(payD(L, i)), 'إيجار ${str(L['tenant']).isEmpty ? 'مستأجر' : str(L['tenant'])} - ${str(u['name'])}${nthT(i + 1, months(L), 'آخر إيجار')}', la(L, i), [1, 0], {'u': u['id'], 'k': k, 'i': i}); }
        { final im = icM(L); for (var j = 0; j < im.length; j++) { if (im[j].key.isBefore(t)) continue; P('inet', '${u['id']}n${k}_$j', iso(im[j].key), '🌐 خصم نت ${_fmt(im[j].value.roundToDouble())} (شهر ${j + 1}) - ${str(u['name'])}', im[j].value, [0]); } }
        P('end', '${u['id']}e$k', iso(lend(L)), 'انتهاء عقد ${str(L['tenant']).isEmpty ? 'المستأجر' : str(L['tenant'])} - ${str(u['name'])}', 0, [30, 14, 7, 0], {'u': u['id'], 'k': k});
      }
      P('cend', '${u['id']}c', iso(addM(pd(u['start']), n(u['cm']))), 'انتهاء عقد الشركة - ${str(u['name'])}', 0, [0], {'u': u['id']});
    }
    final debts = objs(S['debts']); for (var k = 0; k < debts.length; k++) { P('debt', 'd$k', str(debts[k]['d']), 'دفعة مستحقة عليّ: ${str(debts[k]['w'])}', n0(debts[k]['a']), [0]); }
    final recv = objs(S['recv']); for (var k = 0; k < recv.length; k++) { P('recv', 'r$k', str(recv[k]['d']), 'مستحقات لي: ${str(recv[k]['w'])}', n0(recv[k]['a']), [0]); }
    final se = SE();
    for (var k = 0; k < se.length; k++) {
      final x = se[k]; final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1;
      for (var i = 0; i < cnt; i++) { final d = iso(addM(pd(x['d']), i)); if (!pd(d).isBefore(t)) P('exp', 'x${k}_$i', d, 'مصروف: ${str(x['w'])}', n0(x['a']), [0]); }
    }
    // «رد التأمين» على انتهاء العقد (depOf)
    for (var j = 0; j < r.length; j++) {
      final x = r[j]; if (x['ty'] != 'end') continue;
      final mm = RegExp(r'^(.*)e(\d+)$').firstMatch(str(x['id'])); final u = mm == null ? null : U(mm[1]); final ls = u == null ? null : objs(u['leases']);
      final L = (ls != null && int.parse(mm![2]!) < ls.length) ? ls[int.parse(mm[2]!)] : null; final d = L == null ? null : depOf(L);
      if (d != null && !truthy(d['r'])) r[j] = {...x, 'label': '${x['label']} • رد التأمين ${d['mode'] == 'chq' ? '(شيك ضمان)' : _fmt(n0(d['a']))}'};
    }
    // 🔁 تجديد عقد الشركة (renewjs)
    for (final u in SU()) {
      if (u['ren'] == 'no') continue;
      final ce = addM(pd(u['start']), n0(u['cm'])); final nd = ((ms(ce) - ms(t)) / 864e5).round();
      if (nd > 120 || nd < -45) continue;
      final a = renEst(u); final d = truthy(u['renD']) ? str(u['renD']) : iso(ce); final set = u['renA'] != null && u['renA'] != '';
      r.add({'ty': 'inst', 'id': '${u['id']}rn', 'd': d, 'label': '🔁 تجديد عقد الشركة - ${str(u['name'])}${a != 0 ? ' (دفعة أولى${set ? '' : ' متوقعة'})' : ' (اكتب مبلغ التجديد)'}', 'amt': a, 'offs': [60, 45, 30, 21, 14, 7, 3, 1, 0], 'rn': 1});
    }
    // ⏳ أيام السماح بتخلص والاستديو فاضي
    for (final u in SU()) {
      final o = gi(u); if (o['now'] != true || o['nextIn'] != null || !((o['c'] as double) > 0)) continue;
      final B = o['B'] as int; final d = DateTime.fromMillisecondsSinceEpoch(ms(t) + math.max(0, B) * 86400000);
      r.add({'ty': 'grace', 'id': '${u['id']}gr', 'd': iso(d), 'label': B > 0 ? '⏳ أيام السماح بتاعة «${str(u['name'])}» بتخلص — بعدها كل يوم فاضي خسارة ${_fmt((o['c'] as double).roundToDouble())}' : '🔴 «${str(u['name'])}» فاضي وخلصت أيام السماح — كل يوم خسارة ${_fmt((o['c'] as double).roundToDouble())}', 'amt': 0, 'offs': [3, 2, 1, 0]});
    }
    return r;
  }

  Obj? depOf(Obj L) { final D = objs(S['dep']); return D.where((x) => x['lid'] == L['id'] && !truthy(x['r'])).firstOrNull ?? D.where((x) => x['lid'] == L['id']).firstOrNull; }
  static double renEst(Obj u) { if (u['renA'] != null && u['renA'] != '') return n0(u['renA']); final nr = objs(u['inst']).where((i) => !truthy(i['rn'])).toList(); return nr.isNotEmpty ? n0(nr[0]['a']) : 0; }
  static String _fmt(num v) { final r = v.round(); final s = r.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ','); return r < 0 ? '-$s' : s; }

  /// أيام السماح (graceInfo / gi)
  Map<String, dynamic> gi(Obj u) {
    final g = n0(u['grace']).toInt(); final cs = pd(u['start']), ce = addM(cs, n0(u['cm'])); var H = DateTime.fromMillisecondsSinceEpoch(ms(cs) - g * 86400000); final t = today();
    final D = math.max(1, dy(cs, ce)); final tot = truthy(u['total']) ? n(u['total']) : isumOf(u); final c = tot / D * sh(u);
    final iv = [for (final L in objs(u['leases'])) [pd(L['start']), truthy(L['exit']) ? pd(L['exit']) : lend(L)]].where((x) => x[1].isAfter(x[0])).toList()..sort((a, b) => a[0].compareTo(b[0]));
    final m = <List<DateTime>>[];
    for (final x in iv) { if (m.isNotEmpty && !x[0].isAfter(m.last[1])) { if (x[1].isAfter(m.last[1])) m.last[1] = x[1]; } else { m.add([x[0], x[1]]); } }
    DateTime mx(DateTime a, DateTime b) => a.isAfter(b) ? a : b; DateTime mn(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
    int oc(DateTime a, DateTime b) { var k = 0; for (final x in m) { final p = mx(x[0], a), q = mn(x[1], b); if (q.isAfter(p)) k += dy(p, q); } return k; }
    if (truthy(u['onb'])) { if (m.isNotEmpty && m[0][0].isAfter(H)) { H = m[0][0]; } else if (m.isEmpty) { H = mx(t, H); } }
    final tc = mn(mx(t, H), ce); final vp = math.max(0, dy(H, tc) - oc(H, tc)), vf = math.max(0, dy(tc, ce) - oc(tc, ce));
    final now = !t.isBefore(H) && t.isBefore(ce) && !m.any((x) => !x[0].isAfter(t) && t.isBefore(x[1]));
    DateTime? since; if (now) { final prev = m.where((x) => !x[1].isAfter(t)).toList(); since = prev.isNotEmpty ? prev.last[1] : H; }
    final nx = m.where((x) => x[0].isAfter(t)).toList(); var rent = 0.0; for (final L in objs(u['leases'])) { if (n0(L['rent']) != 0) rent = n0(L['rent']); }
    final B = g - vp;
    return {'g': g, 'H': H, 'cs': cs, 'ce': ce, 'c': c, 'vp': vp, 'vf': vf, 'B': B, 'Bend': B - vf, 'now': now, 'since': since, 'nextIn': nx.isNotEmpty ? nx[0][0] : null, 'lastOut': m.isNotEmpty ? m.last[1] : null, 'dr': rent != 0 ? rent * 12 / 365 * sh(u) : 0.0};
  }

  /* ───── حركات الفلوس الجاية (events) والتوقع (project) ───── */
  /// الحركات اللي بتأثر في الكاش فعلاً (من غير دفعات «من بره الإيجارات»)
  /// «الحركات الجاية»: الحقيقي بس. الإيجار المتوقع بعد ما المستأجر يمشي مايظهرش هنا (أسامة: «متحطوش، حطه في الاعتبار في حالة فتحت استديو فقط»)
  List<Map<String, dynamic>> realEv() => events().where((x) => x['_t'] != 'renew').toList();
  static const _mAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  /// 🔔 «عقد المستأجر هينتهي يوم كذا — محتاج مستأجر جديد»: آخر عقد في كل استديو بس (اللي بعده مستأجر تاني مايتقالش عليه)، لحد سنة قدام
  List<Map<String, dynamic>> leaseEnds() {
    final t = today(), t0 = DateTime(t.year, t.month, t.day); final out = <Map<String, dynamic>>[];
    for (final u in SU()) {
      Obj? last; DateTime? le;
      for (final L in objs(u['leases'])) { final d = truthy(L['exit']) ? pd(L['exit']) : lend(L); if (le == null || d.isAfter(le)) { le = d; last = L; } }
      if (last == null || truthy(last['exit'])) continue;
      final n = DateTime(le!.year, le.month, le.day).difference(t0).inDays; if (n < -15 || n > 366) continue;
      final un = str(u['name']).replaceAll(RegExp(r'\s*\([^)]*\)'), ''), w = str(last['tenant']).isEmpty ? 'المستأجر' : str(last['tenant']);
      out.add({'d': le, 'l': '$un – عقد $w ${n < 0 ? 'انتهى' : 'هينتهي'} يوم ${le.day} ${_mAr[le.month - 1]}', '_t': 'lend', '_u': u, '_L': last});
    }
    return out;
  }
  List<Map<String, dynamic>> cashEv() => events().where((x) => x['ext'] != true).toList();
  List<Map<String, dynamic>> events() {
    final t = today(); final ev = <Map<String, dynamic>>[];
    DateTime cl(dynamic d) { final x = pd(d); return x.isBefore(t) ? t : x; }
    for (final u in SU()) {
      const f = 1.0;
      final ins = objs(u['inst']);
      // أسامة: استديو دفعاته «من بره الإيجارات» (u.isrc = 'out') — الدفعة بتظهر للتذكير بس، ومش بتتخصم من الكاش ولا من «تقدر تحط»
      final ext = u['isrc'] == 'out';
      for (var j = 0; j < ins.length; j++) { final i = ins[j]; if (!truthy(i['p']) && truthy(i['a']) && truthy(i['d'])) ev.add({'d': cl(i['d']), 'a': -n(i['a']) * f, 'l': '${str(u['name'])} – دفعة ${str(u['company']).isEmpty ? 'الشركة' : str(u['company'])}${ext ? ' (من بره الإيجارات)' : ''}', '_t': 'inst', '_u': u, '_i': j, if (ext) 'ext': true}); }
      if (!truthy(u['fp']) && truthy(u['furn'])) ev.add({'d': t, 'a': -n(u['furn']) * f, 'l': '${str(u['name'])} – أثاث'});
      if (truthy(u['salv'])) { final d = addM(pd(u['start']), n(u['cm'])); if (!d.isBefore(t)) ev.add({'d': d, 'a': n(u['salv']) * f, 'l': '${str(u['name'])} – استرداد الأثاث'}); }
      final ls = objs(u['leases']);
      for (var k = 0; k < ls.length; k++) {
        final L = ls[k]; final rc = rcv(L);
        for (var i = 0; i < months(L); i++) {
          if (!rc.contains(i)) ev.add({'d': cl(iso(payD(L, i))), 'a': la(L, i) * f, 'l': '${str(u['name'])} – إيجار ${str(L['tenant']).isEmpty ? 'مستأجر' : str(L['tenant'])}', '_t': 'rent', '_u': u, '_k': k, '_i': i});
        }
        for (final m in icM(L)) { if (m.key.isAfter(t)) ev.add({'d': cl(iso(m.key)), 'a': -m.value * f, 'l': '${str(u['name'])} – إنترنت'}); }
        if (truthy(L['rme']) && truthy(L['router']) && pd(L['start']).isAfter(t)) ev.add({'d': cl(L['start']), 'a': -n(L['router']) * f, 'l': '${str(u['name'])} – راوتر'});
        if (truthy(L['pen']) && !truthy(L['penp']) && truthy(L['exit'])) ev.add({'d': cl(L['exit']), 'a': n(L['pen']) * f, 'l': '${str(u['name'])} – شرط جزائي'});
      }
      // 🔐 طلب أسامة: التأمين الكاش سيولة معاك دلوقتي، بس لازم يفكّرك إنه هيترد يوم نهاية العقد
      for (final x in objs(S['dep'])) {
        if (x['uid'] != u['id'] || x['k'] != 't' || x['mode'] == 'chq' || truthy(x['r'])) continue;
        final L = ls.where((q) => q['id'] == x['lid']).firstOrNull; if (L == null) continue;
        final le = truthy(L['exit']) ? pd(L['exit']) : lend(L);
        ev.add({'d': cl(iso(le)), 'a': -n0(x['a']) * f, 'l': '${str(u['name'])} – رد تأمين كاش لـ ${str(x['w'])}', '_t': 'deprf', '_u': u, '_dep': x});
      }
      // طلب أسامة (ديسمبر 2026): الاستديو اللي عقد مستأجره هيخلص قبل عقد الشركة هيتأجر تاني —
      // فبنحسب إيجار متوقع بنفس آخر إيجار كل شهر، من بعد نهاية العقد لحد ما عقد الشركة يخلص.
      if (ls.isNotEmpty) {
        final ce = addM(pd(u['start']), n(u['cm']));
        Obj? last; DateTime? lastEnd;
        for (final L in ls) { final le = truthy(L['exit']) ? pd(L['exit']) : lend(L); if (lastEnd == null || le.isAfter(lastEnd)) { lastEnd = le; last = L; } }
        // أسامة: «اعتبر إن دايماً فيه تجديد» — فبنكمل الإيجار المتوقع حتى بعد عقد الشركة (لحد سنة قدام)
        final capD = (() { final y = addM(t, 12); return ce.isAfter(y) ? ce : y; })();
        if (last != null && lastEnd != null && lastEnd.isBefore(capD)) {
          // حساب متحفظ: الاستديو ممكن يقف لحد 10 أيام، والزبون الجديد ممكن ياخده أقل بـ 200
          final r = math.max(0.0, n0(last['rent']) + n0(last['inet']) - 200);
          final st = DateTime(lastEnd.year, lastEnd.month, lastEnd.day + 10);
          if (r > 0) {
            for (var i = 0; i < 120; i++) {
              final d = addM(st, i); if (!d.isBefore(capD)) break; if (d.isBefore(t)) continue;
              ev.add({'d': d, 'a': r * f, 'l': '${str(u['name'])} – إيجار متوقع بعد التجديد', '_t': 'renew'});
            }
          }
        }
      }
    }
    for (final x in objs(S['debts'])) { ev.add({'d': cl(x['d']), 'a': -n(x['a']), 'l': str(x['w'])}); }
    for (final x in objs(S['recv'])) { ev.add({'d': cl(x['d']), 'a': n(x['a']), 'l': str(x['w'])}); }
    for (final x in SE()) { final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1; for (var i = 0; i < cnt; i++) { final d = addM(pd(x['d']), i); if (d.isAfter(t)) ev.add({'d': d, 'a': -n(x['a']), 'l': str(x['w'])}); } }
    // ترتيب ثابت زي Array.sort في JS
    final idx = {for (var i = 0; i < ev.length; i++) ev[i]: i};
    ev.sort((a, b) { final c = (a['d'] as DateTime).compareTo(b['d'] as DateTime); return c != 0 ? c : idx[a]!.compareTo(idx[b]!); });
    return ev;
  }

  /// استديو بيتدفع للشركة كل شهر (مش 3 أو 4 دفعات في السنة)
  static bool monthlyCo(Obj u) {
    final d = [for (final i in objs(u['inst'])) if (str(i['d']).isNotEmpty) pd(i['d'])]..sort();
    return d.length > 1 && d.last.difference(d.first).inDays / (d.length - 1) < 45;
  }
  /// دفعة الشركة المتوقعة لاستديو جديد: دايماً «دفعات» زي باقي الاستديوهات (أسامة 29/12/2026: الحذيفي شهري، بس الجديد مايتحسبش شهري).
  /// متوسط دفعات المجموعة، ولو كلها شهري ناخد متوسط استديوهات الدفعات في كل المجموعات.
  double newInst() {
    double? avg(Iterable<Obj> us) {
      var t = 0.0, c = 0;
      for (final u in us) { final ins = objs(u['inst']); if (ins.isEmpty || monthlyCo(u)) continue; t += (truthy(u['total']) ? n(u['total']) : isumOf(u)) / ins.length; c++; }
      return c > 0 ? t / c : null;
    }
    return avg(SU()) ?? avg(objs(S['units'])) ?? 6250.0;
  }

  /// «تقدر تحط في استديوهات» (طلب أسامة، ديسمبر 2026): بنبص على الـ 5 شهور الجاية بس،
  /// وبنحسب إن الفلوس اللي هتتحط في استديو جديد هترجع إيجار كل شهر (متوسط إيجار الاستديوهات الحالية)
  /// من أول شهر. الرقم = أقل رصيد هيوصله في الـ 3 شهور + إيجارات الاستديو الجديد لحد اليوم ده − الاحتياطي،
  /// ومايزيدش عن الكاش اللي معاك دلوقتي.
  Map<String, dynamic> investCap() {
    final t = today(); final lim = addM(t, 5); final cash = cashNow(); final res = n0(S['res']);
    var sum = 0.0, cnt = 0;
    for (final u in SU()) { for (final L in objs(u['leases'])) { if (!pd(L['start']).isAfter(t) && lend(L).isAfter(t)) { final r = n0(L['rent']) + n0(L['inet']); if (r > 0) { sum += r; cnt++; } } } }
    final r = cnt > 0 ? sum / cnt : 3200.0;
    int rentsBy(DateTime d) { var k = 0; while (k < 12 && !addM(t, k).isAfter(d)) { k++; } return k; }
    // الاستديو الجديد ليه دفعات شركة كل 3 شهور (متوسط دفعة الاستديوهات الحالية) — الأولى جوه المبلغ نفسه
    final ni = newInst();
    double instBy(DateTime d) { var k = 0; for (var m = 3; m < 24; m += 3) { if (!addM(t, m).isAfter(d)) k++; } return ni * k; }
    var b = cash; var minV = cash + r; var minD = t; var baseMin = cash; var baseMinD = t;
    for (final e in cashEv()) {
      final d = e['d'] as DateTime; if (!d.isBefore(lim)) break;
      b += e['a'] as double;
      if (b < baseMin) { baseMin = b; baseMinD = d; }
      final v = b + r * rentsBy(d) - instBy(d);
      if (v < minV) { minV = v; minD = d; }
    }
    final x = math.min(cash, minV) - res;
    return {'x': x, 'r': r, 'minD': minD, 'baseMin': baseMin, 'baseMinD': baseMinD, 'cash': cash};
  }

  /// خطوات: لو فتحت 1 / 2 / 3 استديو جديد — يفضل معاك كام في أقل نقطة على الـ 5 شهور (سالب = عجز)
  List<Map<String, dynamic>> studioSteps() {
    final t = today(); final lim = addM(t, 5); final cash = cashNow(); final res = n0(S['res']);
    var sum = 0.0, cnt = 0;
    for (final u in SU()) { for (final L in objs(u['leases'])) { if (!pd(L['start']).isAfter(t) && lend(L).isAfter(t)) { final r = n0(L['rent']) + n0(L['inet']); if (r > 0) { sum += r; cnt++; } } } }
    final r = cnt > 0 ? sum / cnt : 3200.0;
    var fsum = 0.0, fcnt = 0;
    for (final u in SU()) { if (n0(u['furn']) > 0) { fsum += n0(u['furn']); fcnt++; } }
    final ni = newInst(); final fu = fcnt > 0 ? fsum / fcnt : 6750.0; final cost = ni + fu;
    int rentsBy(DateTime d) { var k = 0; while (k < 12 && !addM(t, k).isAfter(d)) { k++; } return k; }
    double instBy(DateTime d) { var k = 0; for (var m = 3; m < 24; m += 3) { if (!addM(t, m).isAfter(d)) k++; } return ni * k; }
    final out = <Map<String, dynamic>>[];
    for (var k = 1; k <= 3; k++) {
      // الدفع مقدم: أول شهر إيجار بيدخل يوم ما تفتح الاستديو (أسامة 29/12/2026)
      var b = cash - k * cost; var minV = b + k * r; var minD = t;
      for (final e in cashEv()) {
        final d = e['d'] as DateTime; if (!d.isBefore(lim)) break;
        b += e['a'] as double;
        final v = b + k * (r * rentsBy(d) - instBy(d));
        if (v < minV) { minV = v; minD = d; }
      }
      out.add({'k': k, 'left': minV - res, 'd': minD, 'cost': cost});
    }
    return out;
  }

  Map<String, dynamic> project(List<Map<String, dynamic>> ev) {
    final lim = addM(today(), 12); var b = cashNow(); var min = b; var minD = today(); final m = <int, Map<String, dynamic>>{}; final order = <int>[];
    for (final e in ev) {
      final a = e['a'] as double; final d = e['d'] as DateTime; b += a;
      if (!d.isAfter(lim) && b < min) { min = b; minD = d; }
      final k = mkey(d); if (!m.containsKey(k)) { m[k] = {'d': d, 'i': 0.0, 'o': 0.0}; order.add(k); }
      if (a > 0) { m[k]!['i'] = (m[k]!['i'] as double) + a; } else { m[k]!['o'] = (m[k]!['o'] as double) - a; }
      m[k]!['end'] = b;
    }
    final rows = [for (final k in order) m[k]!]..sort((x, y) => (x['d'] as DateTime).compareTo(y['d'] as DateTime));
    return {'min': min, 'minD': minD, 'rows': rows};
  }

  /* ───── الربح على أساس الاستحقاق (accr) ───── */
  Map<String, double> accr() {
    final t = today(); final tm = ms(t); var rentE = 0.0, pen = 0.0, coC = 0.0, fuC = 0.0, isC = 0.0, exC = 0.0;
    for (final u in SU()) {
      final f = sh(u); final cm = truthy(u['cm']) ? n(u['cm']) : 1.0; final b = pd(u['start']); final e = addM(b, n(u['cm']));
      final span = ms(e) - ms(b); final el = cm * math.max(0.0, math.min(1.0, (tm - ms(b)) / (span == 0 ? 1 : span)));
      for (final L in objs(u['leases'])) {
        var m = 0.0; final M = months(L);
        for (var i = 0; i < M; i++) {
          final d0 = payD(L, i);
          if (!d0.isAfter(t)) {
            final d1 = i < M - 1 ? payD(L, i + 1) : lend(L);
            final fr = math.max(0.0, math.min(1.0, (tm - ms(d0)) / math.max(1, ms(d1) - ms(d0)))); final lfi = lf(L, i) * fr;
            rentE += (rv(L, i) + (same(L['advp'], i) ? n0(L['advA']) : 0) + ppA(L, i)) * fr * f; isC += n0(L['icost']) * lfi * f; m += lfi;
          }
        }
        final lmv = lm(L);
        isC += m * (truthy(L['rme']) ? n0(L['router']) / (lmv == 0 ? 1 : lmv) : 0) * f;
        if (truthy(L['pen']) && truthy(L['penp']) && truthy(L['exit']) && !pd(L['exit']).isAfter(t)) pen += n(L['pen']) * f;
        if (!pd(L['start']).isAfter(t)) { if (!L.containsKey('advA') && !L.containsKey('stubA')) { rentE += n0(L['adv']) * f; } else { rentE += n0(L['stubA']) * f; } }
      }
      coC += (truthy(u['total']) ? n(u['total']) : isumOf(u)) / cm * el * f;
      fuC += (n0(u['furn']) / cm * el - (el >= cm ? n0(u['salv']) : 0)) * f;
    }
    for (final x in SE()) {
      final un = truthy(x['u']) ? U(x['u']) : null; final f = un != null ? sh(un) : shg(x['g']); final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1;
      for (var i = 0; i < cnt; i++) { if (!addM(pd(x['d']), i).isAfter(t)) exC += n(x['a']) * f; }
    }
    final earned = rentE + pen, cost = coC + fuC + isC + exC;
    return {'earned': earned, 'cost': cost, 'profit': earned - cost, 'rentE': rentE, 'pen': pen, 'coC': coC, 'fuC': fuC, 'isC': isC, 'exC': exC};
  }

  /* ───── الربح المتوقع للاستديو والسنة (ua / projU / winU / annW / occ) ───── */
  static int dy(DateTime a, DateTime b) => ((ms(b) - ms(a)) / 864e5).round();
  static double mBtw(DateTime a, DateTime b) {
    if (!b.isAfter(a)) return 0;
    var k = 0; while (k < 600 && !addM(a, k + 1).isAfter(b)) { k++; }
    final x = addM(a, k), y = addM(a, k + 1); final r = (ms(b) - ms(x)) / 864e5; final dmv = ((ms(y) - ms(x)) / 864e5).round(); final dm = dmv == 0 ? 30 : dmv;
    return k + (r > 0.5 ? r.round() / dm : 0);
  }
  Map<String, dynamic> onbPre(Obj u) {
    try {
      final ls = objs(u['leases']);
      if (!truthy(u['onb']) || ls.isEmpty) return {'m': 0.0, 'a': 0.0, 'to': null};
      final L = ([...ls]..sort((a, b) => str(a['start']).compareTo(str(b['start'])))).first;
      final s0 = pd(u['start']), fs = pd(L['start']);
      if (!fs.isAfter(s0)) return {'m': 0.0, 'a': 0.0, 'to': null};
      final m = math.min(mBtw(s0, fs), truthy(u['cm']) ? n(u['cm']) : 12.0);
      return {'m': m, 'a': n0(L['rent']) * m, 'to': L['start'], 'L': L};
    } catch (_) { return {'m': 0.0, 'a': 0.0, 'to': null}; }
  }
  Map<String, double> ua(Obj u) {
    final f = sh(u);
    final ue = objs(S['exp']).where((x) => x['u'] == u['id']).fold(0.0, (s, x) => s + n(x['a']) * (truthy(x['n']) ? n(x['n']) : 1));
    final full = (truthy(u['total']) ? n(u['total']) : isumOf(u)) + n0(u['furn']) + ue; final pre = onbPre(u);
    final ls = objs(u['leases']);
    final occN = ls.fold(0.0, (s, L) => s + lm(L)) + (pre['m'] as double);
    var incL = 0.0;
    for (final L in ls) {
      var a = 0.0; for (var i = 0; i < months(L); i++) { a += la(L, i); }
      (obj(L['rav']) ?? {}).forEach((q, v) { a += n(v) - la(L, int.tryParse(q) ?? 0); });
      a += (truthy(L['penp']) ? n0(L['pen']) : 0) + n0(L['adv']) + ppT(L);
      incL += a;
    }
    final inc = (pre['a'] as double) * f + incL * f;
    final ic = ls.fold(0.0, (s, L) => s + n0(L['icost']) * lm(L) + (truthy(L['rme']) ? n0(L['router']) : 0)) * f;
    final salv = n0(u['salv']); final cost = (full - salv) * f + ic; final cm = n0(u['cm']);
    final vac = math.max(0.0, cm - occN); final tg = (S['tp'] == null ? 25 : n(S['tp'])) / 100;
    final tr = cm != 0 ? (full - salv) * (1 + tg) / cm : 0.0;
    return {'cost': cost, 'inc': inc, 'occ': occN, 'vac': vac, 'tr': tr, 'tg': tg, 'full': full - salv, 'profit': inc - cost, 'need': vac != 0 ? math.max(0.0, (cost * (1 + tg) - inc) / f / vac) : 0.0};
  }
  Map<String, dynamic>? winU(Obj u) {
    final s0 = pd(u['start']); final ce = addM(s0, truthy(u['cm']) ? n(u['cm']) : 12); DateTime? le;
    for (final L in objs(u['leases'])) { var e = lend(L); if (truthy(L['exit']) && pd(L['exit']).isBefore(e)) e = pd(L['exit']); if (le == null || e.isAfter(le)) le = e; }
    if (le == null || !le.isAfter(s0)) return null;
    final e = le.isBefore(ce) ? le : ce; final mW = mBtw(s0, e); var oc = 0.0;
    for (final L in objs(u['leases'])) { var a = pd(L['start']), b = lend(L); if (truthy(L['exit']) && pd(L['exit']).isBefore(b)) b = pd(L['exit']); if (a.isBefore(s0)) a = s0; if (b.isAfter(e)) b = e; if (b.isAfter(a)) oc += mBtw(a, b); }
    return {'s': s0, 'e': e, 'mW': mW, 'oc': math.min(oc, mW), 'occ': mW != 0 ? math.min(1.0, oc / mW) : 0.0};
  }
  /// المتوقع من عقود المستأجرين المتسجلة، بقاعدة furnFirst (الفرش كله يرجع الأول، مش متقسم على الشهور)
  Map<String, dynamic>? projU(Obj u) {
    final f = sh(u); final s0 = pd(u['start']); final cm = truthy(u['cm']) ? n(u['cm']) : 12.0; final ce = addM(s0, cm);
    const D = 864e5; var comp = 0.0;
    var mo = 0.0, F = 0.0; DateTime? le; final iv = <List<int>>[];
    for (final L in objs(u['leases'])) {
      final a = pd(L['start']); var b = lend(L); if (truthy(L['exit']) && pd(L['exit']).isBefore(b)) b = pd(L['exit']);
      if (!b.isAfter(a)) continue;
      if (truthy(L['exit'])) { final q = mBtw(a, b); mo += q; comp += compAt(u, a) * q; } else { mo += lm(L); for (var i = 0; i < months(L); i++) { comp += compAt(u, payD(L, i)) * lf(L, i); } }
      if (a.isBefore(s0)) F += ((math.min(ms(s0), ms(b)) - ms(a)) / D).round();
      if (le == null || b.isAfter(le)) le = b;
      final x = a.isBefore(s0) ? s0 : a, y = b.isAfter(ce) ? ce : b; if (y.isAfter(x)) iv.add([ms(x), ms(y)]);
    }
    if (le == null) return null;
    final e = le.isBefore(ce) ? le : ce; iv.sort((p, q) => p[0].compareTo(q[0]));
    var cov = 0; List<int>? cur;
    for (final v in iv) { if (cur == null || v[0] > cur[1]) { if (cur != null) cov += cur[1] - cur[0]; cur = [v[0], v[1]]; } else if (v[1] > cur[1]) { cur[1] = v[1]; } }
    if (cur != null) cov += cur[1] - cur[0];
    final gap = math.max(0, ((ms(e) - ms(s0)) / D - cov / D).round()); final net = F - gap; final end = !le.isBefore(ce);
    final dc = compAt(u, e) / 30; final adj = net < 0 || end ? -net * dc : 0.0;
    final sv = end ? n0(u['salv']) : 0.0; final a0 = ua(u); final inc = a0['inc']!;
    // مصاريف الاستديو + النت/الراوتر (ic جوه cost بتاعة ua)
    final ex = objs(S['exp']).where((x) => x['u'] == u['id']).fold(0.0, (s, x) => s + n(x['a']) * (truthy(x['n']) ? n(x['n']) : 1)) * f + a0['cost']! - a0['full']! * f;
    final fu = n0(u['furn']) * f; final cover = inc - (comp + adj) * f - ex;
    final (p0, left) = furnFirst(cover, fu); final p = p0 + sv * f;
    return {'comp': comp * f, 'months': mo, 'F': F, 'gap': gap, 'adj': adj * f, 'dc': dc, 'sv': sv * f, 'ex': ex, 'fu': fu, 'cover': cover, 'left': left, 'inc': inc, 'cost': inc - p, 'p': p, 's': s0, 'e': e, 'end': end};
  }
  Map<String, dynamic> annW() {
    final t = today(); var mo = 0.0, p = 0.0, mW = 0.0, oc = 0.0; DateTime? e0, s0;
    for (final u in SU()) {
      if (!addM(pd(u['start']), n(u['cm'])).isAfter(t)) continue;
      final w = winU(u); if (w == null) continue;
      final P = projU(u); p += P != null ? P['p'] as double : 0; if (P != null) mo += P['months'] as double;
      mW += w['mW'] as double; oc += w['oc'] as double;
      final we = w['e'] as DateTime, ws = w['s'] as DateTime;
      if (e0 == null || we.isAfter(e0)) e0 = we; if (s0 == null || ws.isBefore(s0)) s0 = ws;
    }
    var gx = 0.0;
    if (e0 != null) {
      for (final x in SE()) { if (truthy(x['u'])) continue; final f = shg(x['g']); final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1;
        for (var i = 0; i < cnt; i++) { final d = addM(pd(x['d']), i); if (!d.isBefore(t) && d.isBefore(e0)) gx += n0(x['a']) * f; } }
    }
    return {'p': p - gx, 'gx': gx, 'occ': mW != 0 ? oc / mW : 0.0, 'mW': mW, 's': s0, 'e': e0, 'mo': mo};
  }

  /* ───── دفتر الحسابات (ledger) ───── */
  List<Map<String, dynamic>> ledger() {
    final t = today(); final r = <Map<String, dynamic>>[];
    for (final u in SU()) {
      final f = sh(u); final nm = str(u['name']);
      for (final i in objs(u['inst'])) { if (truthy(i['p'])) r.add({'d': str(i['d']), 'u': nm, 'c': 'co', 'w': 'دفعة ${str(u['company']).isEmpty ? 'الشركة' : str(u['company'])}', 'a': -n(i['a']) * f}); }
      if (truthy(u['fp']) && truthy(u['furn'])) r.add({'d': str(u['start']), 'u': nm, 'c': 'fu', 'w': 'أثاث', 'a': -n(u['furn']) * f});
      for (final L in objs(u['leases'])) {
        for (final i in rcv(L)) { final rv0 = idx(L['rav'], i); r.add({'d': iso(payD(L, i)), 'u': nm, 'c': 'rn', 'w': 'إيجار${truthy(L['inet']) ? ' + إنترنت' : ''} ${str(L['tenant'])}', 'a': (rv0 != null ? n(rv0) : la(L, i)) * f}); }
        if (truthy(L['adv'])) r.add({'d': str(L['start']), 'u': nm, 'c': 'rn', 'w': '${truthy(L['fee']) ? 'رسوم كتابة عقد ' : 'دفعة مقدمة '}${str(L['tenant'])}', 'a': n(L['adv']) * f});
        for (final x in objs(L['pp'])) { r.add({'d': iso(DateTime.fromMillisecondsSinceEpoch(truthy(x['at']) ? n(x['at']).toInt() : DateTime.now().millisecondsSinceEpoch)), 'u': nm, 'c': 'rn', 'w': 'دفعة مقدمة من إيجار شهر ${n(x['i']).toInt() + 1} ${str(L['tenant'])}', 'a': n0(x['a']) * f}); }
        for (final m in icM(L)) { if (!m.key.isAfter(t)) r.add({'d': iso(m.key), 'u': nm, 'c': 'is', 'w': 'تكلفة إنترنت', 'a': -m.value * f}); }
        if (truthy(L['rme']) && truthy(L['router']) && !pd(L['start']).isAfter(t)) r.add({'d': str(L['start']), 'u': nm, 'c': 'is', 'w': 'راوتر', 'a': -n(L['router']) * f});
        if (truthy(L['pen']) && truthy(L['penp']) && truthy(L['exit'])) r.add({'d': str(L['exit']), 'u': nm, 'c': 'pn', 'w': 'شرط جزائي', 'a': n(L['pen']) * f});
      }
    }
    for (final x in SE()) {
      final un = truthy(x['u']) ? U(x['u']) : null; final f = un != null ? sh(un) : shg(x['g']); final cnt = truthy(x['n']) ? n(x['n']).toInt() : 1;
      for (var i = 0; i < cnt; i++) { final d = addM(pd(x['d']), i); if (!d.isAfter(t)) r.add({'d': iso(d), 'u': un != null ? str(un['name']) : '', 'c': 'ex', 'w': str(x['w']), 'a': -n(x['a']) * f}); }
    }
    final idx0 = {for (var i = 0; i < r.length; i++) r[i]: i};
    r.sort((a, b) { final c = str(b['d']).compareTo(str(a['d'])); return c != 0 ? c : idx0[a]!.compareTo(idx0[b]!); });
    return r;
  }

  /* ───── الإشغال والأيام الشاغرة (occ) ───── */
  Map<String, dynamic> occ(Obj u) {
    final cs = pd(u['start']), ce = addM(cs, n0(u['cm'])), t = today();
    final D = math.max(1, dy(cs, ce)); final tot = truthy(u['total']) ? n(u['total']) : isumOf(u); final c = tot / D;
    final g = n0(u['grace']); final lo = g > 0 ? DateTime.fromMillisecondsSinceEpoch(ms(cs) - (g * 864e5).round()) : DateTime.fromMillisecondsSinceEpoch(0);
    DateTime le(Obj L) => truthy(L['exit']) ? pd(L['exit']) : lend(L);
    final iv = [for (final L in objs(u['leases'])) [pd(L['start']), le(L)]].where((x) => x[1].isAfter(x[0])).toList()..sort((a, b) => a[0].compareTo(b[0]));
    final m = <List<DateTime>>[];
    for (final x in iv) { if (m.isNotEmpty && !x[0].isAfter(m.last[1])) { if (x[1].isAfter(m.last[1])) m.last[1] = x[1]; } else { m.add([x[0], x[1]]); } }
    DateTime mx(DateTime a, DateTime b) => a.isAfter(b) ? a : b; DateTime mn(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
    var free = 0; for (final x in m) { final a = mx(x[0], lo), b = mn(x[1], cs); if (b.isAfter(a)) free += dy(a, b); }
    var preVal = 0.0;
    for (final L in objs(u['leases'])) { final a = mx(pd(L['start']), lo), b = mn(le(L), cs); for (var d = a; d.isBefore(b); d = DateTime(d.year, d.month, d.day + 1)) { preVal += n0(L['rent']) / DateTime(d.year, d.month + 1, 0).day; } }
    final gaps = <List<DateTime>>[]; var cur = truthy(u['onb']) && m.isNotEmpty ? mx(cs, m[0][0]) : cs;
    for (final x in m) { final a = mx(x[0], cs), b = mn(x[1], ce); if (!b.isAfter(a)) continue; if (a.isAfter(cur)) gaps.add([cur, a]); cur = mx(cur, b); }
    if (cur.isBefore(ce)) gaps.add([cur, ce]);
    final G = [for (final x in gaps) () { final dys = dy(x[0], x[1]); final past = math.max(0, math.min(dys, dy(x[0], mn(x[1], t)))); return {'a': iso(x[0]), 'b': iso(x[1]), 'dys': dys, 'past': past, 'fut': dys - past, 'loss': dys * c, 'lossPast': past * c, 'lossFut': (dys - past) * c}; }()];
    final f = sh(u);
    return {'D': D, 'c': c * f, 'free': free, 'freeVal': preVal * f, 'gaps': G, 'vac': G.fold<int>(0, (s, x) => s + (x['dys'] as int)), 'lossPast': G.fold<double>(0, (s, x) => s + (x['lossPast'] as double)) * f, 'lossFut': G.fold<double>(0, (s, x) => s + (x['lossFut'] as double)) * f};
  }

  /* ───── عقود قربت تخلص (renewList) — snz = أيام التأجيل ───── */
  List<Map<String, dynamic>> renewList(bool Function(String key) snz) {
    final r = <Map<String, dynamic>>[]; final t = today();
    for (final u in SU()) {
      final ls = objs(u['leases']);
      for (var k = 0; k < ls.length; k++) {
        final L = ls[k]; if (truthy(L['exit']) || truthy(L['rn'])) continue;
        final e = lend(L); final nd = ((ms(e) - ms(t)) / 864e5).round();
        final span = (ms(e) - ms(pd(L['start']))) / 864e5; final win = math.max(5, math.min(45, (span * 0.25).round()));
        if (nd < -3 || nd > win) continue;
        if (ls.any((M) => !identical(M, L) && !pd(M['start']).isBefore(addM(e, -1)) && !truthy(M['exit']))) continue;
        if (snz('${u['id']}_$k')) continue;
        r.add({'u': u, 'L': L, 'k': k, 'n': nd, 'e': e});
      }
    }
    r.sort((a, b) => (a['n'] as int).compareTo(b['n'] as int));
    return r;
  }

  /* ───── المحاكي: أفتح استديو جديد؟ (sim/simEv) ───── */
  List<Map<String, dynamic>> simEv(Map s) {
    final t = s['t0'] is DateTime ? s['t0'] as DateTime : addM(today(), n0(s['off']).toInt()); final f = (n0(s['share']) != 0 ? n0(s['share']) : 100) / 100; final ev = <Map<String, dynamic>>[];
    final nn = math.max(1, n0(s['n']).truncate()); final fi = n0(s['fi']), total = n0(s['total']), cm = n0(s['cm']); final rest = math.max(0.0, total - fi);
    ev.add({'d': t, 'a': -fi * f, 'l': '🆕 الاستديو الجديد – الدفعة الأولى${truthy(s['furn']) ? '' : ' + العفش'}'});
    for (var i = 1; i < nn; i++) { ev.add({'d': addM(t, (i * cm / nn).round()), 'a': -rest / (nn - 1) * f, 'l': '🆕 الاستديو الجديد – دفعة الشركة'}); }
    if (truthy(s['furn'])) ev.add({'d': t, 'a': -n0(s['furn']) * f});
    final a0 = truthy(s['adv']) ? 0 : 1; // الإيجار مقدم ⇒ أول إيجار يوم الفتح
    for (var i = 0; i < n0(s['rm']); i++) { ev.add({'d': addM(t, a0 + i), 'a': n0(s['rent']) * f, 'l': '🆕 الاستديو الجديد – إيجار'}); }
    if (truthy(s['salv'])) ev.add({'d': addM(t, cm), 'a': n0(s['salv']) * f});
    return ev;
  }
  static List<Map<String, dynamic>> _ssort(List<Map<String, dynamic>> l) { final ix = {for (var i = 0; i < l.length; i++) l[i]: i}; l.sort((a, b) { final c = (a['d'] as DateTime).compareTo(b['d'] as DateTime); return c != 0 ? c : ix[a]!.compareTo(ix[b]!); }); return l; }
  Map<String, dynamic> sim(Map s, {List<Map<String, dynamic>>? extra}) {
    final f = n0(s['share']) / 100, t = today();
    final sev = _ssort(simEv(s)); final base = _ssort([...cashEv(), ...?extra]);
    final fi = n0(s['fi']), furn = n0(s['furn']), total = n0(s['total']), cm = n0(s['cm']), rent = n0(s['rent']), rm = n0(s['rm']), salv = n0(s['salv']);
    final inj = math.min(math.max(0.0, n0(s['me'])), (fi + furn) * f);
    final pw = project(_ssort([...sev, ...base, if (inj != 0) {'d': t, 'a': inj, 'l': 'من أموالي الخاصة'}])); final pb = project(base);
    final res = n0(S['res']); final ok = (pw['min'] as double) >= res;
    final tp = S['tp'] == null ? 25.0 : n0(S['tp']);
    final up = (fi + furn) * f, gain = (rent * rm - total - furn + salv) * f, mavg = gain / math.max(1, cm), roi = up > 0 ? gain / up * 100 : 0.0;
    final mr = (total + furn - salv) * (1 + tp / 100) / math.max(1, cm);
    var pay = 0; { var c = 0.0, lo = 0.0, dn = false, done = false; for (final e in sev) { c += e['a'] as double; if (c < lo) lo = c; if (c < 0) dn = true; if (dn && c >= 0) { pay = math.max(0, ((ms(e['d'] as DateTime) - ms(t)) / 2629800000).round()); done = true; break; } } if (!done) pay = lo < 0 ? -1 : 0; }
    return {'sev': sev, 'base': base, 'ok': ok, 'has': total > 0 && rent > 0, 'up': up, 'gain': gain, 'mavg': mavg, 'roi': roi, 'mr': mr, 'pay': pay, 'inj': inj, 'res': res, 'tp': tp, 'pw': pw, 'pb': pb, 'low': gain < up * tp / 100};
  }

  /* افتراضات لقدام (لـ «أقدر أفتح استديو جديد؟»):
     • الزبون اللي عقده بيخلص ⇒ زبون جديد بنفس السعر على طول
     • الاستديو الفاضي ⇒ نفترض اتأجر من النهارده بنفس سعره (آخر إيجار، أو إيجار الاستديو الجديد لو عمره ما اتأجر)
     • عقد الشركة اللي بيخلص ⇒ بيتجدد بنفس الدفعات ونفس مواعيدها، والدفعات بتتخصم في ميعادها */
  List<Map<String, dynamic>> extRents() {
    final t = today(), lim = addM(t, 12), dead = DateTime(t.year, t.month, t.day - 60); final ev = <Map<String, dynamic>>[];
    final q = obj(S['qo']) ?? const {}; final defR = q['r'] == null || n0(q['r']) <= 0 ? 3200.0 : n0(q['r']);
    for (final u in SU()) {
      if (!truthy(u['start'])) continue;
      final nm = str(u['name']);
      final cmAll = n0(u['cm']) > 0 ? n0(u['cm']).round() : 12;
      final ce = addM(pd(u['start']), cmAll);
      if (ce.isBefore(dead)) continue; // عقد قديم خلص من زمان
      final rh = objs(u['renHist']);
      final T = rh.isNotEmpty && n0(rh.last['cm']) > 0 ? n0(rh.last['cm']).round() : cmAll;
      var end = ce;
      // 🔁 تجديد عقد الشركة بنفس الدفعات
      if (!ce.isAfter(lim)) {
        final ts = addM(ce, -T); final tsl = DateTime(ts.year, ts.month, ts.day - 15);
        for (final i in objs(u['inst'])) {
          if (!truthy(i['d']) || !truthy(i['a'])) continue;
          final d0 = pd(i['d']); if (d0.isBefore(tsl) || !d0.isBefore(ce)) continue;
          var d = addM(d0, T); if (d.isAfter(lim)) continue; if (d.isBefore(t)) d = t;
          ev.add({'d': d, 'a': -n0(i['a']), 'l': '$nm – 🔁 تجديد الشركة: دفعة (نفس الدفعات)'});
        }
        end = addM(ce, T);
      }
      // 🏠 الإيجار بعد آخر عقد (أو الاستديو الفاضي)
      Obj? L; DateTime? le;
      for (final x in objs(u['leases'])) { final e = truthy(x['exit']) ? pd(x['exit']) : lend(x); if (le == null || e.isAfter(le)) { le = e; L = x; } }
      double amt = defR; var from = t; var vac = true;
      if (L != null && le != null) {
        final base = n0(L['rent']) + n0(L['inet']); final a = base > 0 ? base : (months(L) > 0 ? la(L, months(L) - 1) : 0.0);
        if (a > 0) amt = a;
        vac = le.isBefore(t); from = vac ? t : le;
      }
      if (amt <= 0) continue;
      for (var k = 0; k < 400; k++) { final d = addM(from, k); if (!d.isBefore(end) || d.isAfter(lim)) break; ev.add({'d': d, 'a': amt, 'l': vac ? '$nm – فاضي: نفترض اتأجر بنفس السعر' : '$nm – زبون جديد بنفس السعر'}); }
    }
    return ev;
  }

  /* ───── ⚡ أقدر أفتح استديو جديد؟ (سؤال واحد — إجابة واحدة) ─────
     c = تكلفة الفتح (دفعة الشركة الأولى f1 + العفش) • r = الإيجار الشهري (مقدم من يوم الفتح)
     ct = إيجار الشركة في السنة على n دفعات • الرصيد بيتحسب آخر كل يوم (الداخل والخارج في نفس اليوم بيتقاصّوا) */
  static const qoDef = {'c': 15000, 'r': 3200, 'ct': 25000, 'f1': 8000, 'n': 3, 'h': 4, 'my': 0};
  Map<String, dynamic> quickOpen() {
    final q = obj(S['qo']) ?? const {};
    double g(String k) => q[k] == null || (n0(q[k]) <= 0 && k != 'my') ? (qoDef[k] as int).toDouble() : n0(q[k]);
    final h = g('h').round().clamp(1, 12).toInt(), my = math.max(0.0, g('my')); // كام شهر لقدام • قد إيه أقدر أحط من جيبي
    final c = g('c'), r = g('r'), ct = g('ct'), f1 = math.min(g('f1'), g('c')); final nn = math.max(1, g('n').round());
    final t = today(), lim = addM(t, h), cash = cashNow(), res = n0(S['res']);
    final base = [...cashEv(), ...extRents()];
    Map<String, dynamic> walk(DateTime t0) {
      final nev = simEv({'fi': c, 'furn': 0, 'total': c + ct - f1, 'cm': 12, 'n': nn, 'rent': r, 'rm': 12, 'adv': 1, 'share': 100, 't0': t0});
      final ev = _ssort([for (final e in [...nev, ...base]) if (!(e['d'] as DateTime).isAfter(lim)) e]);
      var bal = cash, mn = double.infinity; DateTime? mnD; final days = <Map<String, dynamic>>[];
      for (final e in ev) {
        final d = e['d'] as DateTime; final dd = d.isBefore(t) ? t : d;
        if (days.isEmpty || !same(iso(days.last['d'] as DateTime), iso(dd))) days.add({'d': dd, 'it': <Map<String, dynamic>>[], 'b': bal});
        bal += e['a'] as double; (days.last['it'] as List).add({'l': str(e['l']), 'a': e['a'], 'new': str(e['l']).startsWith('🆕')}); days.last['b'] = bal;
      }
      DateTime? neg; for (final x in days) { final b = x['b'] as double; if (b < mn) { mn = b; mnD = x['d'] as DateTime; } if (neg == null && b < res) neg = x['d'] as DateTime; }
      if (days.isEmpty) { mn = cash; mnD = t; }
      return {'days': days, 'min': mn, 'minD': mnD, 'neg': neg, 'ok': mn >= res};
    }
    final now = walk(t);
    double up100(double v) => (v / 100).ceil() * 100.0;
    final need = now['ok'] == true ? 0.0 : up100(res - (now['min'] as double));
    // إمتى تقدر تفتح من غير فلوس زيادة: بنجرب أيام دخول الفلوس الجاية
    DateTime? wait;
    if (now['ok'] != true) {
      final cand = <String>{}; final ds = <DateTime>[];
      final l12 = addM(t, 12);
      for (final e in _ssort([...base])) { final d = e['d'] as DateTime; if ((e['a'] as double) > 0 && d.isAfter(t) && !d.isAfter(l12) && cand.add(iso(d))) ds.add(d); }
      for (final d in ds.take(40)) { if (walk(d)['ok'] == true) { wait = d; break; } }
    }
    // فلوس من جيبك: لو العجز أقل من اللي تقدر تحطه ⇒ تقدر تفتح وتحط الفرق يوم ما الرصيد يقع
    final okMy = now['ok'] != true && need <= my;
    return {'ok': now['ok'], 'okMy': okMy, 'my': my, 'h': h, 'neg': now['neg'], 'left': math.max(0.0, need - my), 'need': need, 'wait': wait, 'days': now['days'], 'min': now['min'], 'minD': now['minD'],
      'cash': cash, 'res': res, 'after': cash - c + r, 'c': c, 'r': r, 'ct': ct, 'f1': f1, 'n': nn};
  }
}
