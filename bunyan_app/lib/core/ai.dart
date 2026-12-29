/// 🤖 المساعد الشخصي — Gemini المجاني بنفس المفتاح اللي في بنيان القديم (بييجي مع كود الربط)
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'js.dart';
import 'engine.dart';
import 'store.dart';
import 'reminders.dart';

class Ai {
  static const fall = ['gemini-flash-latest', 'gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-flash-lite-latest', 'gemini-2.5-flash-lite', 'gemini-2.0-flash-lite'];
  /// الموديلات المتاحة فعلاً على المفتاح (جوجل بتغيّر الأسامي وبتلغي القديم) — بنسألها وبنختار الأحدث
  static List<String>? _ml; static DateTime? _mt;
  static Future<void>? _fl;
  static Future<void> _fetch() async {
    try {
      final r = await http.get(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models?pageSize=200&key=${key()}')).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final L = <String>[];
        for (final m in ((jsonDecode(r.body) as Map)['models'] as List? ?? [])) {
          final n = str(m['name']).replaceFirst('models/', ''); final g = (m['supportedGenerationMethods'] as List?)?.contains('generateContent') == true;
          if (!g || !n.startsWith('gemini') || !(n.contains('flash') || n.contains('pro'))) continue;
          if (RegExp('image|tts|audio|live|embedding|thinking|computer|robotics|native').hasMatch(n)) continue;
          L.add(n);
        }
        double ver(String n) => double.tryParse(RegExp(r'gemini-(\d+(\.\d+)?)').firstMatch(n)?.group(1) ?? '') ?? (n.contains('latest') ? 99 : 0);
        int rank(String n) => (n.contains('preview') || n.contains('exp') ? 1 : 0) + (RegExp(r'-\d{3}$|\d{2}-\d{2}').hasMatch(n) ? 1 : 0);
        L.sort((a, b) { final v = ver(b).compareTo(ver(a)); return v != 0 ? v : rank(a).compareTo(rank(b)); });
        if (L.isNotEmpty) { _ml = L; _mt = DateTime.now(); await (await SharedPreferences.getInstance()).setStringList('bny_gem_ml', L); }
      }
    } catch (_) {}
  }
  static Future<List<String>> models({bool lite = false, bool smart = false}) async {
    // ⚡ القايمة محفوظة على الموبايل: مانستناش جوجل كل مرة — بتتجدد في الخلفية
    if (_ml == null) { try { final l = (await SharedPreferences.getInstance()).getStringList('bny_gem_ml'); if (l != null && l.isNotEmpty) _ml ??= l; } catch (_) {} }
    if (_mt == null || DateTime.now().difference(_mt!).inHours > 6) {
      final f = _fl ??= _fetch().whenComplete(() => _fl = null);
      if (_ml == null) await f.timeout(const Duration(seconds: 3), onTimeout: () {});
    }
    final all = <String>[...(_ml ?? const <String>[]), ...fall.where((m) => !(_ml ?? const <String>[]).contains(m))];
    final pro = all.where((m) => m.contains('pro')).toList(), flash = all.where((m) => m.contains('flash') && !m.contains('lite')).toList(), lt = all.where((m) => m.contains('lite')).toList();
    if (lite) return [...lt, ...flash].take(6).toList();
    // smart: أذكى موديل مجاني الأول (Pro)، ولو الحد خلص (429) بيكمل على Flash
    return (smart ? [...pro.take(2), ...flash.take(3), ...lt.take(2)] : [...flash.take(4), ...lt.take(3)]).toList(); // لازم يبقى فيه Lite دايماً كاحتياطي سريع
  }

  static String key() {
    final g = Store.I.cfg['g'];
    if (g is Map) return str(g['key']);
    if (g is String && g.isNotEmpty) { try { final o = jsonDecode(g); if (o is Map) return str(o['key']); } catch (_) {} if (g.startsWith('AIza')) return g; }
    return '';
  }
  static bool get on => key().isNotEmpty;
  /// 🔑 مفتاح جديد من جوه البرنامج: بنجرّبه الأول، ولو شغال يتحفظ. بيرجّع رسالة الغلط أو null
  static Future<String?> setKey(String v) async {
    final k = v.trim(); if (k.length < 20 || k.contains(' ')) return 'ده مش مفتاح كامل. انسخه تاني من صفحة جوجل';
    try {
      final r = await http.get(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models?key=$k')).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return 'جوجل رفض المفتاح (${r.statusCode}). انسخه تاني أو اعمل واحد جديد';
    } catch (_) { return 'مفيش نت دلوقتي. جرّب تاني'; }
    Map<String, dynamic> g = {}; final o = Store.I.cfg['g'];
    if (o is Map) { g = Map<String, dynamic>.from(o); } else if (o is String) { try { final j = jsonDecode(o); if (j is Map) g = Map<String, dynamic>.from(j); } catch (_) {} }
    g['key'] = k; Store.I.cfg['g'] = o is String ? jsonEncode(g) : g; await Store.I.keepCfg(); return null;
  }

  static String _r(num v) => v.round().toString();

  /// ملخص أرقام البرنامج اللي المساعد بيجاوب منه (محسوب بنفس محرك الحسابات)
  static String context(String ws) {
    final S = Store.I.S; final e = Engine(S, WS: ws); final b = StringBuffer();
    final f = e.fpos(); final an = e.annW();
    const wd = ['الاتنين', 'التلات', 'الأربع', 'الخميس', 'الجمعة', 'السبت', 'الحد'];
    b.writeln('النهارده: ${wd[DateTime.now().weekday - 1]} ${iso(today())} الساعة ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')} • المجموعة: ${ws == 'all' ? 'كل المجموعات' : ws}');
    b.writeln('الرصيد النقدي: ${_r(e.cashNow())} • صافي الحقوق: ${_r(f['eq'] ?? 0)} • الربح المتوقع على مدة العقود: ${_r(an['p'] as double)} • الإشغال: ${((an['occ'] as double) * 100).round()}%');
    b.writeln('قاعدة أسامه في أي مكسب: الإيجار بيرجّع الأول إيجار الشركة والمصاريف وتمن الفرش كله، والمكسب بيبدأ بعد كده بس. ممنوع تقسّم الفرش على الشهور.');
    final ff = {for (final x in e.rcvPUnits()) (x['u'] as Map)['id']: x};
    for (final u in e.SU()) {
      final o = e.occ(u);
      final ce = str(u['start']).isEmpty ? '' : iso(addM(pd(u['start']), n0(u['cm'])));
      b.writeln('\n🏠 استديو ${str(u['name'])} • أثاث ${_r(n0(u['furn']))} • أيام فاضية ${o['vac']}');
      b.writeln('  🏢 عقد أسامه مع الشركة (${str(u['company']).isEmpty ? 'صاحب الاستديو' : str(u['company'])}): من ${str(u['start'])} لمدة ${str(u['cm'])} شهر${ce.isEmpty ? '' : ' • بيخلص $ce'} • إجمالي ${_r(truthy(u['total']) ? n(u['total']) : Engine.isumOf(u))}');
      final fx = ff[u['id']]; if (fx != null) b.writeln('  📈 مكسب الاستديو لحد النهارده: ${_r(fx['p'] as double)} • فاضل من الفرش: ${_r(fx['left'] as double)}');
      final un = objs(u['inst']).where((i) => !truthy(i['p'])).take(3).map((i) => '${i['d']}: ${_r(n0(i['a']))}').join('، ');
      if (un.isNotEmpty) b.writeln('  💳 دفعات الشركة الجاية (أسامه بيدفعها): $un');
      for (final L in objs(u['leases'])) {
        final late = <String>[]; for (var i = 0; i < Engine.months(L); i++) { if (!Engine.rcv(L).contains(i) && !Engine.payD(L, i).isAfter(today())) late.add(iso(Engine.payD(L, i))); }
        b.writeln('  👤 عقد عميل (مستأجر عند أسامه): ${str(L['tenant'])} ${str(L['phone'])} • إيجار ${_r(n0(L['rent']))} • من ${str(L['start'])} لـ ${iso(Engine.lend(L))}${truthy(L['exit']) ? ' • خرج ${L['exit']}' : ''} • استلم ${Engine.rcv(L).length} من ${Engine.months(L)}${late.isNotEmpty ? ' • متأخر: ${late.join('، ')}' : ''}');
      }
    }
    // 📅 عقود بتخلص قريب + استديوهات فاضية
    final soon = <String>[], vac = <String>[];
    for (final u in e.SU()) {
      final act = objs(u['leases']).where((L) => !truthy(L['exit']) && !Engine.lend(L).isBefore(today())).toList();
      if (act.isEmpty) vac.add(str(u['name']));
      for (final L in act) { final d = Engine.lend(L); if (d.isBefore(addM(today(), 2))) soon.add('${str(L['tenant'])} (${str(u['name'])}) ${iso(d)}'); }
    }
    if (soon.isNotEmpty) b.writeln('\n👤 عقود العملاء (المستأجرين عند أسامه) اللي بتخلص خلال شهرين: ${soon.join(' | ')}');
    final cs = <String>[];
    for (final u in e.SU()) { if (str(u['start']).isEmpty || n0(u['cm']) <= 0) continue; final ce = addM(pd(u['start']), n0(u['cm'])); if (!ce.isBefore(today()) && ce.isBefore(addM(today(), 3))) cs.add('${str(u['name'])} مع ${str(u['company']).isEmpty ? 'الشركة' : str(u['company'])} ${iso(ce)}'); }
    if (cs.isNotEmpty) b.writeln('🏢 عقود أسامه مع الشركات (اللي مأجّر منها الاستديوهات) اللي بتخلص خلال 3 شهور: ${cs.join(' | ')}');
    if (vac.isNotEmpty) b.writeln('استديوهات فاضية دلوقتي (مفيش مستأجر ساري): ${vac.join('، ')}');
    // 🧾 المصاريف شهر بشهر (آخر 3 شهور)
    final byM = <String, double>{};
    for (final x in e.SE()) { final m = str(x['d']).length >= 7 ? str(x['d']).substring(0, 7) : ''; if (m.isNotEmpty) byM[m] = (byM[m] ?? 0) + n0(x['a']); }
    final ms = byM.keys.toList()..sort(); if (ms.isNotEmpty) b.writeln('إجمالي المصاريف بالشهر: ${ms.reversed.take(3).map((m) => '$m: ${_r(byM[m]!)}').join(' | ')}');
    // 🚗 مصاريف السيارة (منفصلة عن الشغل)
    final car = objs(S['car']); final m0 = iso(today()).substring(0, 7), d30 = iso(today().subtract(const Duration(days: 30)));
    if (car.isNotEmpty) {
      final cm = car.where((x) => str(x['d']).startsWith(m0)).fold<double>(0, (s, x) => s + n0(x['a'])), c30 = car.where((x) => str(x['d']).compareTo(d30) >= 0).fold<double>(0, (s, x) => s + n0(x['a']));
      final fm = car.where((x) => str(x['d']).startsWith(m0) && x['k'] == 'fuel').fold<double>(0, (s, x) => s + n0(x['a']));
      b.writeln('🚗 مصاريف السيارة (منفصلة عن الشغل، بالنص مع حكيم): الشهر ده ${_r(cm)} (منها بنزين ${_r(fm)}) • آخر 30 يوم ${_r(c30)} • الإجمالي ${_r(car.fold<double>(0, (s, x) => s + n0(x['a'])))} • ${car.length} مصروف');
    }
    // 💳 ديون عليّ ومستحقات ليّ
    final db = objs(S['debts']), rv = objs(S['recv']);
    if (db.isNotEmpty) b.writeln('💳 دفعات عليّ: ${db.take(8).map((x) => '${x['d']} ${x['w']} ${_r(n0(x['a']))}').join(' | ')}');
    if (rv.isNotEmpty) b.writeln('💵 مستحقات ليّ: ${rv.take(8).map((x) => '${x['d']} ${x['w']} ${_r(n0(x['a']))}').join(' | ')}');
    // ⏰ تذكيراتي الجاية
    final rem = objs(S['rem']).where((r) => r['on'] != false && Rem.mine(r) && !pd(str(r['d']).isEmpty ? '2000-01-01' : str(r['d'])).isBefore(today())).take(8).map((r) => '${r['d']} ${r['tm'] ?? ''} ${str(r['t'])}').join(' | ');
    if (rem.isNotEmpty) b.writeln('تذكيراتي الجاية: $rem');
    final ex = e.SE().toList()..sort((a, b) => str(b['d']).compareTo(str(a['d'])));
    if (ex.isNotEmpty) b.writeln('\nآخر المصاريف: ${ex.take(12).map((x) => '${x['d']} ${x['w']} ${_r(n0(x['a']))}').join(' | ')}');
    final up = e.items().where((x) => !pd(x['d']).isBefore(today()) && pd(x['d']).isBefore(addM(today(), 1))).take(20).map((x) => '${x['d']} ${x['label']} ${_r(x['amt'] as num)}').join(' | ');
    if (up.isNotEmpty) b.writeln('\nالجاي خلال شهر: $up');
    return b.toString();
  }

  static Future<String> ask(String q, List<Map<String, String>> hist, String ws) async {
    final k = key(); if (k.isEmpty) return '⚠️ مفتاح Gemini المجاني مش موجود على الجهاز ده. افتح «المساعد الشخصي» ودوس «حط المفتاح».';
    final sys = 'إنت مساعد بنيان Furnished لأسامه (تأجير استديوهات مفروشة في الإمارات، العملة درهم). جاوب بالعامية المصرية باختصار وبوضوح، ومن الأرقام دي بس — متخترعش أرقام. لو المعلومة مش موجودة قول كده.\n\n${context(ws)}';
    final contents = [for (final h in hist.take(10)) {'role': h['r'] == 'u' ? 'user' : 'model', 'parts': [{'text': h['t']}]}, {'role': 'user', 'parts': [{'text': q}]}];
    final body = jsonEncode({'systemInstruction': {'parts': [{'text': sys}]}, 'contents': contents, 'generationConfig': {'temperature': 0.3}});
    final errs = <String>[];
    for (final m in await models()) {
      for (var tr = 0; tr < 2; tr++) {
        try {
          final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'}, body: body).timeout(const Duration(seconds: 40));
          if (r.statusCode == 200) { final o = jsonDecode(utf8.decode(r.bodyBytes)); final t = (((o['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List?) ?? []).map((p) => str(p['text'])).join(); if (t.trim().isNotEmpty) return t.trim(); errs.add('${m.replaceFirst('gemini-', '')}: رد فاضي'); break; }
          errs.add('${m.replaceFirst('gemini-', '')}: ${r.statusCode}');
          if (r.statusCode == 400 || r.statusCode == 403) return why(errs);
          if (r.statusCode == 503 || r.statusCode == 500 || r.statusCode == 429) { if (tr == 0) { await Future.delayed(const Duration(milliseconds: 1500)); continue; } }
          break;
        } catch (e) { errs.add('${m.replaceFirst('gemini-', '')}: نت'); break; }
      }
    }
    return why(errs);
  }

  /// رسالة واضحة بالمصري لما كل الموديلات تفشل، ومعاها السبب التقني صغير في الآخر عشان التصليح
  static String why(List<String> errs) {
    final e = errs.join(' ');
    final String msg;
    if (e.contains('400') || e.contains('403')) {
      msg = 'مفتاح Gemini فيه مشكلة (يمكن اتلغى أو اتقفل). افتح «المساعد الشخصي» ودوس 🔑 وحط مفتاح جديد مجاني.';
    } else if (errs.isNotEmpty && errs.every((x) => x.endsWith('429'))) {
      msg = 'الحد المجاني بتاع جوجل خلص دلوقتي. استنى دقيقة وجرّب، ولو فضل كده يبقى خلص لحد بكرة.';
    } else if (e.contains('503') || e.contains('500')) {
      msg = 'سيرفرات جوجل عليها ضغط دلوقتي. جرّب تاني بعد دقيقة.';
    } else if (e.contains('نت') || e.contains('مهلة')) {
      msg = 'النت ضعيف أو مقطوع. اتأكد من النت وجرّب تاني.';
    } else {
      msg = 'المساعد مش رادد دلوقتي. جرّب تاني بعد شوية.';
    }
    return '⚠️ $msg\n(${errs.take(6).join('، ')})';
  }
}
