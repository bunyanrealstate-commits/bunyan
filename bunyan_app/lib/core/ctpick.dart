/// 👆 اختيارات عقد العميل: المؤجرين المحفوظين وموضوع الإيجار (أسامه، 29 ديسمبر 2026)
/// مفيش أسامي ولا أرقام هويات في الكود: كله من بياناته (S.llp والعقود المحفوظة)
import 'js.dart';
import 'engine.dart';
import 'contract.dart';

class CtPick {
  static String _d(dynamic v) => Ct.digits(str(v)).replaceAll(RegExp(r'\D'), '');
  static bool ar(dynamic v) => RegExp('[ء-ي]').hasMatch(str(v));

  /// المؤجرين: المحفوظين + أي مؤجر اتكتب في عقد قبل كده (واحد لكل رقم هوية، بالاسمين عربي وإنجليزي)
  static List<Map<String, dynamic>> landlords(Obj S) {
    final m = <String, Map<String, dynamic>>{}; final off = <String>{};
    for (final p in objs(S['llp'])) { final k = _d(p['lid']); if (k.isEmpty) continue; if (truthy(p['x'])) { off.add(k); } else { m[k] = {'id': str(p['id']), 'lid': str(p['lid']), 'ar': str(p['ar']), 'en': str(p['en'])}; } }
    for (final c in [obj(S['ct']), for (final e in objs(S['ctArc'])) obj(e['ct'])]) {
      final f = obj(c?['f']); if (f == null) continue; final k = _d(f['lid']); if (k.length < 15 || off.contains(k) || !luhn(k)) continue; // رقم هوية ناقص أو مكتوب غلط مايتحفظش
      final p = m.putIfAbsent(k, () => {'id': '', 'lid': str(f['lid']), 'ar': '', 'en': ''}); final a = obj(obj(c!['alt'])?['ll']);
      for (final n in [str(f['ll']).trim(), str(a?['ar']).trim(), str(a?['en']).trim()]) { if (n.isEmpty) continue; final s = ar(n) ? 'ar' : 'en'; if (str(p[s]).isEmpty) p[s] = n; }
    }
    return m.values.where((p) => str(p['ar']).isNotEmpty || str(p['en']).isNotEmpty).toList();
  }
  /// رقم الهوية الإماراتية آخر رقم فيه للمراجعة: بيمسك أي رقم اتكتب غلط
  static bool luhn(String k) { final d = _d(k); if (d.length != 15) return false; var s = 0; for (var i = 0; i < 15; i++) { var x = int.parse(d[14 - i]); if (i.isOdd) { x *= 2; if (x > 9) x -= 9; } s += x; } return s % 10 == 0; }

  /// بيانات العقد مكتوبة عربي ولا إنجليزي؟ عقد اللغتين بيمشي على لغة اسم المستأجر، علشان كل الخانات تبقى بلغة واحدة
  static bool arabic(Obj S) { final l = Ct.cl(S); if (l != 'bi') return l == 'ar'; final f = Ct.F(S); for (final k in ['tn', 'nat']) { if (str(f[k]).trim().isNotEmpty) return ar(f[k]); } return !Ct.en(S); }
  static String name(Obj S, Map p) { final q = arabic(S); final a = str(p[q ? 'ar' : 'en']); return short(a.isNotEmpty ? a : str(p[q ? 'en' : 'ar'])); }
  /// ✂️ اسم المؤجر الطويل (5 كلمات أو أكتر) يتكتب ثلاثي: اسمه واسم أبوه والعيلة. رقم الهوية جنبه كامل
  static String short(String n) {
    final w = n.trim().split(RegExp(r'\s+')); if (w.length < 5) return n.trim();
    final t = [w[0], w[1], w.last]; if (!ar(n)) return t.join(' ');
    return t.map((x) => x == 'احمد' ? 'أحمد' : x.startsWith('ال') && x.endsWith('ى') ? '${x.substring(0, x.length - 1)}ي' : x.replaceFirst(RegExp('^عبدال'), 'عبد ال')).join(' ');
  }
  /// العقد المفتوح (لسه مااتوقعش ولا اتسجل): اسم المؤجر المحفوظ يبقى بلغة العقد وثلاثي. الاسم اللي كتبته بإيدك مايتغيرش
  static bool fixLL(Obj S) {
    final c = Ct.ct(S), f = Ct.F(S); final k = _d(f['lid']), cur = str(f['ll']).trim(); if (k.isEmpty || cur.isEmpty || truthy(c['tsig']) || c['reg'] != null) return false;
    final p = landlords(S).where((x) => _d(x['lid']) == k).firstOrNull; if (p == null) return false;
    if (![for (final l in ['ar', 'en']) ...[Ct.nz(str(p[l])), Ct.nz(short(str(p[l])))]].contains(Ct.nz(cur))) return false;
    final n = name(S, p); if (n.isEmpty || n == cur) return false;
    f['ll'] = n; final alt = (c['alt'] is Map<String, dynamic>) ? c['alt'] as Map<String, dynamic> : (c['alt'] = <String, dynamic>{}); alt['ll'] = {'ar': short(str(p['ar'])), 'en': short(str(p['en']))}; return true;
  }

  static void setLL(Obj S, Map p) {
    final c = Ct.ct(S), f = Ct.F(S); final other = _d(f['lid']) != _d(p['lid']);
    f['ll'] = name(S, p); f['lid'] = str(p['lid']);
    final alt = (c['alt'] is Map<String, dynamic>) ? c['alt'] as Map<String, dynamic> : (c['alt'] = <String, dynamic>{}); alt['ll'] = {'ar': short(str(p['ar'])), 'en': short(str(p['en']))};
    if (c['clr'] is Map) { (c['clr'] as Map)..remove('ll')..remove('lid'); }
    if (other) { // توقيع المؤجر التاني مايفضلش على العقد: يتحط توقيع اللي اخترته لو محفوظ من عقد قبل كده
      final ids = {for (final s in objs(S['sigs'])) str(s['id'])}; var sg = '';
      for (final e in objs(S['ctArc'])) { final x = obj(e['ct']); if (x == null || _d(obj(x['f'])?['lid']) != _d(p['lid'])) continue; if (ids.contains(str(x['sig']))) { sg = str(x['sig']); break; } }
      c['sig'] = sg;
    }
    c['html'] = '';
  }
  static void saveLL(Obj S, Map<String, dynamic> p, String Function() uid) {
    final l = lst(S['llp']).toList(); final k = _d(p['lid']); l.removeWhere((x) => x is Map && (_d(x['lid']) == k || (str(p['id']).isNotEmpty && x['id'] == p['id'])));
    l.add({'id': str(p['id']).isEmpty ? uid() : p['id'], 'lid': p['lid'], 'ar': p['ar'], 'en': p['en'], if (truthy(p['x'])) 'x': true}); S['llp'] = l;
  }

  /* ───── موضوع الإيجار ───── */
  static const _en = {'البريكي': 'Al Bereki', 'المصعبي': 'Al Mosabi', 'النقبي': 'Al Naqbi', 'الظاهري': 'Al Dhaheri', 'الحمادي': 'Al Hammadi', 'الحارثي': 'Al Harthi', 'الحذيفي': 'Al Hudhaifi', 'ابيكس': 'Apex', 'الكبير': 'Big', 'الصغير': 'Small'};
  /// «المصعبي 8 رقم 2» ← «استديو مفروش رقم 2 فيلا المصعبي رقم 8» / «Studio Furnished No. 2, Villa Al Mosabi 8»
  static ({String ar, String en}) subject(dynamic unit, {bool furnished = true}) {
    final n = Ct.digits(str(unit)).replaceAll(RegExp(r'\([^)]*\)'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim(); final fu = furnished ? ' مفروش' : '', fe = furnished ? 'Furnished ' : '';
    String e(String v) => v.split(' ').map((w) => _en[w] ?? w).join(' ');
    final m = RegExp(r'^(.+?) (\d+) (?:رقم|استديو) (\d+)$').firstMatch(n);
    if (m != null) return (ar: 'استديو$fu رقم ${m[3]} فيلا ${m[1]} رقم ${m[2]}', en: '${fe}Studio No. ${m[3]}, Villa ${e(m[1]!)} ${m[2]}');
    final b = RegExp(r'^(.+?) الاستديو (.+)$').firstMatch(n);
    if (b != null) return (ar: 'الاستديو ${b[2]}${furnished ? ' المفروش' : ''}، فيلا ${b[1]}', en: '${e(b[2]!)} ${fe}Studio, Villa ${e(b[1]!)}');
    return (ar: 'استديو$fu $n', en: '${fe}Studio, ${e(n)}');
  }
  /// الاستديوهات (الفاضي الأول) وبعدها اللي كتبته في عقود قبل كده. u = اسم الاستديو، t = النص اللي هيتكتب
  static List<Map<String, dynamic>> subjects(Obj S, {bool? arab}) {
    final a = arab ?? arabic(S), fu = Ct.tpl(S) != 'b'; final td = today(); final out = <Map<String, dynamic>>[];
    for (final u in objs(S['units'])) { final s = subject(u['name'], furnished: fu); final on = objs(u['leases']).any((L) => !truthy(L['exit']) && Engine.lend(L).isAfter(td)); out.add({'u': str(u['name']), 't': a ? s.ar : s.en, 'ar': s.ar, 'en': s.en, 'free': !on}); }
    out.sort((x, y) => (x['free'] == true ? 0 : 1).compareTo(y['free'] == true ? 0 : 1));
    final seen = {for (final x in out) ...[Ct.nz(str(x['ar'])), Ct.nz(str(x['en']))]};
    for (final e in objs(S['ctArc'])) { final t = str(e['sub']).trim(); if (t.isEmpty || ar(t) != a || !seen.add(Ct.nz(t))) continue; out.add({'u': '', 't': t, 'su': str(e['subU'])}); }
    return out;
  }
  static void setSub(Obj S, String text, [Map? p]) {
    final c = Ct.ct(S), f = Ct.F(S); f['sub'] = text.trim(); final alt = (c['alt'] is Map<String, dynamic>) ? c['alt'] as Map<String, dynamic> : (c['alt'] = <String, dynamic>{});
    if (p != null) c['subU'] = str(p['u']).isNotEmpty ? str(p['u']) : str(p['su']);
    // عدّلت النص بإيدك: تبديل اللغة مايمسحش تعديلك
    if (p != null && str(p['ar']).isNotEmpty && text.trim() == str(p['t'])) { alt['sub'] = {'ar': p['ar'], 'en': p['en']}; } else { alt.remove('sub'); }
    if (c['clr'] is Map) (c['clr'] as Map).remove('sub'); c['html'] = '';
  }
}
