/// 🔁 كاشف المتكرر: أي رقم أو حاجة متسجلة مرتين وماينفعش تتكرر (أسامه، 29 ديسمبر 2026 — رقم Nazeem كان متسجل عند Ana)
/// بيبص على العقود الشغالة والجاية بس؛ المستأجر اللي عقده خلص مقفول. ومابيغيّرش أي حاجة: بينبّه بس.
import 'js.dart';
import 'engine.dart';
import 'lease.dart';

class Dup {
  /// key ثابت للتكرار ده (لو قلت «عادي» مايرجعش) • t العنوان • l الأماكن المتكررة • uid الاستديو اللي يتفتح
  final String key, t; final List<String> l; final String uid;
  const Dup(this.key, this.t, this.l, this.uid);

  static String _dig(dynamic v) => str(v).replaceAllMapped(RegExp('[٠-٩]'), (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}').replaceAll(RegExp(r'\D'), '');
  /// آخر 9 أرقام: 0569… و971569… و+971 56 9… كلهم نفس الرقم
  static String ph(dynamic v) { final d = _dig(v); return d.length < 8 ? '' : d.length > 9 ? d.substring(d.length - 9) : d; }
  static String _nz(dynamic v) => str(v).toLowerCase().replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll(RegExp(r'[^a-z0-9ء-ي]+'), ' ').trim();
  static List<String> _w(dynamic v) => _nz(v).split(' ').where((x) => x.isNotEmpty).toList();
  static bool sameName(dynamic a, dynamic b) {
    final x = _w(a), y = _w(b); if (x.isEmpty || y.isEmpty) return false;
    final s = x.length <= y.length ? x : y, g = (identical(s, x) ? y : x).toSet();
    return s.every(g.contains) || (x.length > 1 && y.length > 1 && x[0] == y[0] && x[1] == y[1]);
  }
  static bool _ar(dynamic v) => RegExp('[ء-ي]').hasMatch(str(v));
  static bool _samePerson(Map a, Map b) {
    final x = _dig(a['tid']), y = _dig(b['tid']); if (x.isNotEmpty && y.isNotEmpty) return x == y;
    return sameName(a['n'], b['n']);
  }

  /// «Nazeem Nazar — المصعبي 8 رقم 2»: اسمين بس، ومن غير اللي بين قوسين، والإنجليزي مايلخبطش الترتيب
  static String who(dynamic n, dynamic u) => '\u2068${str(n).trim().split(RegExp(r'\s+')).take(2).join(' ')}\u2069 — ${str(u).replaceAll(RegExp(r'\s*\([^)]*\)'), '')}';

  static bool _on(Obj L) => !truthy(L['exit']) && Engine.lend(L).isAfter(today());
  /// ✍️ وانت بتكتب العقد: الرقم ده (k = ph موبايل / tid هوية / cq شيك) متسجل عند مين غير المستأجر ده؟ lid = العقد اللي بيتعدل دلوقتي
  static String? live(Obj S, String k, dynamic v, {dynamic name = '', dynamic tid = '', String lid = ''}) {
    final q = k == 'ph' ? ph(v) : _dig(v).replaceFirst(RegExp('^0+'), ''); if (q.length < (k == 'ph' ? 9 : k == 'tid' ? 12 : 4)) return null;
    if (k == 'ph' && q == ph(S['wab'])) return 'ده رقمك إنت، مش رقم المستأجر';
    final me = {'n': name, 'tid': k == 'tid' ? '' : tid}; final what = k == 'ph' ? 'الرقم' : k == 'tid' ? 'الهوية' : 'رقم الشيك';
    String msg(dynamic n, String w) => '$what ${k == 'tid' ? 'دي متسجلة' : 'ده متسجل'} عند ${who(n, w)}${str(name).trim().isNotEmpty && _ar(name) != _ar(n) ? '. لو نفس الشخص يبقى عادي' : ''}';
    for (final u in objs(S['units'])) {
      for (final L in objs(u['leases'])) {
        if (str(L['id']) == lid && lid.isNotEmpty || !_on(L)) continue;
        final hit = k == 'ph' ? ph(L['phone']) == q : k == 'tid' ? _dig(L['tid']) == q : objs(L['chq']).any((c) => _dig(c['no']).replaceFirst(RegExp('^0+'), '') == q);
        if (hit && !_samePerson(me, {'n': L['tenant'], 'tid': k == 'tid' ? '' : L['tid']})) return msg(L['tenant'], str(u['name']));
      }
    }
    if (k != 'cq') {
      for (final c in objs(S['ctArc'])) {
        if (DateTime.tryParse(str(c['en']))?.isBefore(today()) ?? true) continue;
        if ((k == 'ph' ? ph(c['ph']) : _dig(c['tid'])) == q && !_samePerson(me, {'n': c['tn'], 'tid': k == 'tid' ? '' : c['tid']})) return msg(c['tn'], 'عقد محفوظ');
      }
    }
    return null;
  }
  /// الاستديو عليه عقد تاني في نفس الأيام؟
  static String? busy(Obj u, String start, num cmo, {String lid = ''}) {
    final s = DateTime.tryParse(start); if (s == null || !(cmo > 0)) return null; final e = LeaseB.endOf(s, cmo.toDouble());
    for (final L in objs(u['leases'])) { if (str(L['id']) == lid && lid.isNotEmpty || !_on(L)) continue; final a = pd(L['start']), b = Engine.lend(L); if (s.isBefore(b) && a.isBefore(e)) return 'الاستديو مأجّر في الأيام دي لـ \u2068${str(L['tenant']).trim().split(RegExp(r'\s+')).take(2).join(' ')}\u2069 لحد ${b.day}/${b.month}/${b.year}'; }
    return null;
  }

  static List<Dup> find(Obj S) {
    final out = <Dup>[]; final td = today(); final ok = {for (final x in objs(S['dupok'])) str(x['id'])};
    void add(String k, String t, List<String> l, [String uid = '']) { if (!ok.contains(k) && !out.any((x) => x.key == k)) out.add(Dup(k, t, l, uid)); }
    String two(String a, String b) => (a.compareTo(b) <= 0 ? [a, b] : [b, a]).join('+');
    final ls = <Map<String, dynamic>>[]; // العقود الشغالة والجاية
    for (final u in objs(S['units'])) { for (final L in objs(u['leases'])) { if (truthy(L['exit']) || !Engine.lend(L).isAfter(td)) continue; ls.add({'id': str(L['id']), 'n': str(L['tenant']), 'ph': ph(L['phone']), 'raw': str(L['phone']), 'tid': str(L['tid']), 'u': str(u['name']), 'uid': str(u['id']), 'L': L}); } }

    // 📞 موبايل + 🪪 هوية: شخصين مختلفين بنفس الرقم
    final mine = ph(S['wab']);
    for (var i = 0; i < ls.length; i++) {
      final a = ls[i]; if (mine.isNotEmpty && a['ph'] == mine) add('me:${a['id']}', 'رقمك إنت متسجل عند مستأجر', [who(a['n'], a['u'])], a['uid']);
      for (var j = i + 1; j < ls.length; j++) {
        final b = ls[j]; final l = [who(a['n'], a['u']), who(b['n'], b['u'])]; final k = two(a['id'], b['id']);
        if (a['ph'] != '' && a['ph'] == b['ph'] && !_samePerson(a, b)) add('ph:${a['ph']}:$k', 'رقم موبايل واحد عند اتنين: 0${a['ph']}', l, b['uid']);
        final x = _dig(a['tid']), y = _dig(b['tid']); if (x.length > 6 && x == y && !sameName(a['n'], b['n'])) add('tid:$k', 'رقم هوية واحد عند اتنين', l, b['uid']);
      }
    }
    // 📄 عقد العميل: رقم موبايله متسجل عند مستأجر تاني (اسم عربي قصاد إنجليزي مابيتحسبش — ممكن نفس الشخص)
    for (final c in objs(S['ctArc'])) {
      final p = ph(c['ph']); if (p.isEmpty || (DateTime.tryParse(str(c['en']))?.isBefore(td) ?? true)) continue;
      if (ls.any((a) => a['ph'] == p && _samePerson({'n': c['tn'], 'tid': c['tid']}, a))) continue; // متنبّه عليه فوق من عقد المستأجر نفسه
      for (final a in ls) { if (a['ph'] != p || _samePerson({'n': c['tn'], 'tid': c['tid']}, a)) continue; if (_ar(c['tn']) != _ar(a['n']) && (_dig(c['tid']).isEmpty || _dig(a['tid']).isEmpty)) continue; add('ct:${c['id']}:${a['id']}', 'رقم موبايل واحد عند اتنين: 0$p', [who(c['tn'], 'عقد العميل المحفوظ'), who(a['n'], a['u'])], a['uid']); }
    }
    // 🏠 عقدين في نفس الاستديو في نفس الأيام
    for (var i = 0; i < ls.length; i++) {
      for (var j = i + 1; j < ls.length; j++) {
        final a = ls[i], b = ls[j]; if (a['uid'] != b['uid']) continue;
        final s = [pd(a['L']['start']), pd(b['L']['start'])], e = [Engine.lend(a['L']), Engine.lend(b['L'])];
        if (s[0].isBefore(e[1]) && s[1].isBefore(e[0])) add('ov:${two(a['id'], b['id'])}', 'عقدين في نفس الاستديو في نفس الأيام', ['${a['n']} • من ${iso(s[0])} لـ ${iso(e[0])}', '${b['n']} • من ${iso(s[1])} لـ ${iso(e[1])}', str(a['u'])], a['uid']);
      }
    }
    // 📑 رقم شيك متكرر عند مستأجرين مختلفين
    final cq = <String, Map<String, dynamic>>{};
    for (final a in ls) { for (final c in objs(a['L']['chq'])) { final no = _dig(c['no']).replaceFirst(RegExp('^0+'), ''); if (no.length < 4) continue; final p = cq.putIfAbsent(no, () => a); if (p['id'] != a['id'] && !_samePerson(p, a)) add('cq:$no:${two(p['id'], a['id'])}', 'رقم شيك واحد عند اتنين: $no', [who(p['n'], p['u']), who(a['n'], a['u'])], a['uid']); } }

    // حاجات اتسجلت مرتين بالظبط
    void twice(Iterable<Obj> l, String pre, String t, String Function(Obj) sig, String Function(Obj) lab, [String Function(Obj)? uid]) {
      final m = <String, List<Obj>>{}; for (final x in l) { final s = sig(x); if (s.isNotEmpty) m.putIfAbsent(s, () => []).add(x); }
      m.forEach((_, v) { if (v.length > 1) add('$pre:${(v.map((x) => str(x['id'])).toList()..sort()).join('+')}', '$t ${v.length == 2 ? 'مرتين' : '${v.length} مرات'}', [lab(v.first)], uid?.call(v.first) ?? ''); });
    }
    String am(dynamic v) => n0(v).abs().toStringAsFixed(2).replaceFirst(RegExp(r'\.00$'), '');
    final from = td.subtract(const Duration(days: 62)); bool rec(dynamic d) => DateTime.tryParse(str(d))?.isAfter(from) ?? false; // القديم اتراجع خلاص
    twice(objs(S['exp']).where((x) => rec(x['d'])), 'ex', 'مصروف متسجل', (x) => n0(x['a']) == 0 ? '' : '${x['d']}|${am(x['a'])}|${x['g']}|${x['u']}|${_nz(x['w'])}', (x) => '${str(x['w'])} • ${am(x['a'])} • ${x['d']}');
    twice(objs(S['car']).where((x) => rec(x['d'])), 'car', 'مصروف عربية متسجل', (x) => n0(x['a']) == 0 ? '' : '${x['d']}|${am(x['a'])}|${x['k']}|${_nz(x['n'])}', (x) => '${x['k'] == 'fuel' ? 'بنزين' : str(x['n'])} • ${am(x['a'])} • ${x['d']}');
    String day(dynamic at) => n0(at) == 0 ? '' : iso(DateTime.fromMillisecondsSinceEpoch(n0(at).toInt()));
    twice(objs(S['adj']).where((x) => rec(day(x['at']))), 'aj', 'حركة فلوس متسجلة', (x) => n0(x['a']) == 0 ? '' : '${day(x['at'])}|${n0(x['a'])}|${x['g']}|${x['k']}|${x['u']}|${x['p']}|${_nz(x['w'])}', (x) => '${str(x['w'])} • ${am(x['a'])} • ${day(x['at'])}');
    twice(objs(S['rem']).where((x) => x['on'] != false), 'rm', 'تذكير متسجل', (x) => '${x['by']}|${_nz(x['t'])}|${x['d']}|${x['tm']}|${x['rp']}', (x) => '${str(x['t'])} • ${x['d']}');
    twice(objs(S['dep']).where((x) => !truthy(x['r'])), 'dp', 'تأمين متسجل', (x) => truthy(x['lid']) ? '${x['lid']}|${x['k']}' : '', (x) => '${str(x['w'])} • ${am(x['a'])}', (x) => str(x['uid']));
    twice(objs(S['units']), 'un', 'استديو متسجل', (x) => _nz(x['name']), (x) => str(x['name']), (x) => str(x['id']));
    for (final u in objs(S['units'])) {
      final m = <String, int>{}; for (final i in objs(u['inst'])) { if (truthy(i['d'])) m['${i['d']}|${am(i['a'])}'] = (m['${i['d']}|${am(i['a'])}'] ?? 0) + 1; }
      m.forEach((k, c) { if (c > 1) add('in:${u['id']}:$k', 'دفعة شركة متسجلة ${c == 2 ? 'مرتين' : '$c مرات'}', ['${str(u['name'])} • ${k.split('|')[1]} • ${k.split('|')[0]}'], str(u['id'])); });
    }
    return out;
  }

  /// «عادي، مش غلط»: مايظهرش تاني
  static void accept(Obj S, Dup d, int now) { final l = lst(S['dupok']).toList(); l.add({'id': d.key, 't': now}); S['dupok'] = l; }
}
