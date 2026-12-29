/// ✏️ تعديل أي حاجة في البرنامج للمساعد: بيتجرّب على نسخة الأول، ويوري قبل وبعد وتأثيره على رصيد كل مجموعة
/// (مابينفّذش حاجة هنا — التنفيذ بعد موافقة أسامه من agent.dart. التجربة: dart run tool/moves_test.dart)
import 'dart:convert';
import 'engine.dart';
import 'js.dart';

class EditPlan { final String? err; final List<String> lines; final List<Map<String, dynamic>> ch; EditPlan(this.lines, this.ch, {this.err}); }

class Edit {
  static const sections = {'units': 'الاستديوهات', 'exp': 'المصاريف', 'dep': 'التأمينات', 'adj': 'حركات الرصيد', 'rem': 'التذكيرات', 'car': 'مصاريف العربية', 'debts': 'دفعات عليّ', 'recv': 'مستحقات ليّ'};
  /// دول ليهم أدوات مخصوصة أو بيتحسبوا لوحدهم — لو اتغيروا بالإيد الرصيد يبوظ
  static const locked = {'id', 'rcv', 'rat', 'rav', 'at', 'rat0', 'pat', 'advat', 'fat', 'fp', 'p', 'penp', 'gid', 'lid', 'uid', 'ref', 'docs', 'th', 'months', 'orig', 'last', 'nx', 'k', 'mode', 'g'};
  static const names = {'tenant': 'اسم المستأجر', 'phone': 'الموبايل', 'rent': 'الإيجار', 'day': 'يوم الدفع', 'start': 'البداية', 'end': 'النهاية', 'd': 'التاريخ', 'a': 'المبلغ', 'w': 'البيان', 't': 'العنوان', 'n': 'ملاحظة', 'tm': 'الساعة', 'name': 'الاسم', 'company': 'الشركة', 'furn': 'الفرش', 'total': 'إجمالي عقد الشركة', 'cm': 'مدة عقد الشركة', 'icost': 'النت الشهري', 'grace': 'أيام السماح', 'no': 'رقم الشيك', 'nat': 'الجنسية', 'tid': 'الهوية', 'on': 'شغال', 'sch': 'دفعة', 'chq': 'شيك', 'inst': 'دفعة الشركة'};
  static final _dt = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static dynamic _child(dynamic o, String s) {
    if (o is List) { final byId = o.where((x) => x is Map && '${x['id']}' == s).firstOrNull; if (byId != null) return byId; final i = int.tryParse(s); return i != null && i >= 0 && i < o.length ? o[i] : null; }
    return o is Map ? o[s] : null;
  }
  static dynamic _val(dynamic v) { if (v is! String) return v; final t = v.trim(); if (_dt.hasMatch(t)) return t; try { final j = jsonDecode(t); if (j is num || j is bool) return j; } catch (_) {} return v; }
  static Map<String, double> cash(Obj S) => {for (final g in objs(S['groups'])) str(g['name']): Engine(S, WS: str(g['id'])).cashNow()};

  /// بينفّذ [ch] على [S]. بيرجع سبب الرفض أو null، ويملا [lines] بقبل وبعد
  static String? apply(Obj S, List ch, List<String> lines) {
    for (final c0 in ch) {
      if (c0 is! Map) return 'التعديل مش مفهوم';
      final op = '${c0['op'] ?? 'set'}', ps = '${c0['path'] ?? ''}'.split('/').where((x) => x.isNotEmpty).toList();
      if (ps.length < 2 || !sections.containsKey(ps[0])) return 'المكان ده مش مسموح: ${ps.join('/')}';
      dynamic par = S; String label = sections[ps[0]]!;
      for (final s in ps.take(ps.length - 1)) {
        par = _child(par, s); if (par == null) return 'ملقيتش ${ps.join('/')}';
        if (par is Map) { final nm = [par['tenant'], par['name'], par['w'], par['t']].where((x) => x is String && x.isNotEmpty).firstOrNull; if (nm != null) { label = '$nm'; } }
        if (s == 'sch' || s == 'chq' || s == 'inst') { final i = int.tryParse(ps[ps.indexOf(s) + 1]); label += ' — ${names[s]}${i == null ? '' : ' ${i + 1}'}'; }
      }
      final key = ps.last;
      if (op == 'delete') {
        if (par is! List || !(ps.length == 2 && ps[0] != 'units')) return 'المسح هنا مش مسموح — امسح من صفحته';
        final x = _child(par, key); if (x == null) return 'ملقيتش الحاجة اللي هتتمسح';
        if (x is Map) { rmRow(par, x); } else { par.remove(x); } lines.add('🗑 مسح من ${sections[ps[0]]}: ${str(x['w'] ?? x['t'] ?? x['n'])} ${x['a'] == null ? '' : str(x['a'])} ${str(x['d'])}'.trim()); continue;
      }
      if (op != 'set') return 'نوع التعديل مش معروف: $op';
      if (par is! Map) return 'حدد الخانة اللي هتتغير: ${ps.join('/')}';
      if (locked.contains(key)) return 'الخانة «$key» ليها أداة مخصوصة';
      final old = par[key]; final v = _val(c0['value']);
      if (!par.containsKey(key) && !names.containsKey(key)) return 'مفيش خانة اسمها «$key»';
      if (v is Map || v is List || old is Map || old is List) return 'غيّر خانة خانة مش الجدول كله';
      if (old is num && v is! num) return '«${names[key] ?? key}» لازم رقم';
      if (old is num && (v as num) < 0 && ps[0] != 'adj') return '«${names[key] ?? key}» مينفعش بالسالب';
      if (old is String && _dt.hasMatch(old) && !(v is String && _dt.hasMatch(v) && iso(pd(v)) == v)) return '«${names[key] ?? key}» لازم تاريخ صح';
      final nv = old is String && v is! String ? '${c0['value']}' : v;
      if (str(old) == str(nv)) continue;
      par[key] = nv; lines.add('✏️ $label — ${names[key] ?? key}: ${str(old).isEmpty ? 'فاضي' : str(old)} ← ${str(nv)}');
    }
    return lines.isEmpty ? 'القيم دي متسجلة كده أصلاً' : null;
  }

  /// تجربة على نسخة: السطور اللي هتتعرض + تأثير الرصيد
  static EditPlan plan(Obj S, dynamic changes) {
    final ch = [for (final c in lst(changes)) if (c is Map) Map<String, dynamic>.from(c)];
    if (ch.isEmpty || ch.length > 30) return EditPlan([], [], err: ch.isEmpty ? 'مفيش تعديل محدد' : 'تعديلات كتير مرة واحدة — قسّمها');
    final c2 = jsonDecode(jsonEncode({for (final k in [...S.keys]) if (k != 'hist' && k != 'ctArc' && k != 'trash' && k != 'aiMem') k: S[k]})) as Obj;
    final l = <String>[]; final b = cash(c2); final e = apply(c2, ch, l); if (e != null) return EditPlan([], [], err: e);
    final a = cash(c2); String f(double v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);
    final df = [for (final k in b.keys) if ((a[k]! - b[k]!).abs() > .004) '$k: ${f(b[k]!)} ← ${f(a[k]!)}'];
    l.add(df.isEmpty ? '💵 الأرصدة مش هتتغير' : '💵 الرصيد هيتغير — ${df.join('، ')}');
    return EditPlan(l, ch);
  }
}
