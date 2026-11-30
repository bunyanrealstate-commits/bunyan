/// 📖 الأحاديث والرقائق — نفس hdx3js في بنيان القديم:
/// منتقيات + رياض الصالحين + القرآن وكتب الحديث (الصحيح والحسن) + أقوال السلف والرقائق وطبقات الصوفية
/// بتظهر مرة كل ساعة بس (لما تفتح أو ترجع للتطبيق بعد ساعة)، وبتبدّل بين حديث وقول
import 'dart:convert';
import 'dart:io' show File;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai.dart';

class HQItem { final String id, t, s, k; HQItem(this.id, this.t, this.s, this.k); }

class HQ {
  static const _web = 'https://bunyanrealstate-commits.github.io/bunyan/';
  static const gap = Duration(hours: 1);
  static const books = ['quran', 'bukhari', 'muslim', 'nasai', 'abudawud', 'tirmidhi', 'ibnmajah', 'malik', 'nawawi', 'qudsi'];
  /// اللي ظاهر دلوقتي على الشاشة (null = مخفي)
  static final cur = ValueNotifier<HQItem?>(null);

  static List _h = [], _q = [];
  static Map? _riyad, salaf;
  static final Map<String, Map> _bk = {};
  static bool _started = false;
  static final _r = math.Random();

  static String _hk(String t) { var x = 0; for (final c in t.codeUnits) { x = (x * 31 + c) & 0xFFFFFFFF; } return x.toRadixString(36); }

  static Future<String?> _get(String name) async {
    // نسخة محفوظة على الجهاز أولاً
    if (!kIsWeb) {
      try { final f = File('${(await getApplicationDocumentsDirectory()).path}/hq_${name.replaceAll('/', '_')}'); if (await f.exists()) return await f.readAsString(); } catch (_) {}
    }
    final urls = kIsWeb ? [Uri.base.resolve('../$name').toString(), '$_web$name'] : ['$_web$name'];
    for (final u in urls) {
      try {
        final r = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 60));
        if (r.statusCode != 200) continue;
        final t = utf8.decode(r.bodyBytes);
        if (!kIsWeb) { try { await File('${(await getApplicationDocumentsDirectory()).path}/hq_${name.replaceAll('/', '_')}').writeAsString(t); } catch (_) {} }
        return t;
      } catch (_) {}
    }
    return null;
  }

  /// بيتحمّل في الخلفية: المنتقيات فوراً، وبعدين رياض الصالحين والرقائق وطبقات الصوفية، وبعدين الكتب كتاب كتاب
  static Future<void> start() async {
    if (_started) return; _started = true;
    try { final d = jsonDecode(await rootBundle.loadString('assets/hq.json')); _h = d['h']; _q = List.of(d['q']); } catch (_) {}
    Future(() async {
      try { final t = await _get('hadith.json'); if (t != null) _riyad = jsonDecode(t); } catch (_) {}
      try {
        final t = await _get('raqaiq.json');
        if (t != null) { final d = jsonDecode(t); final have = {for (final q in _q) _hk(q[0].toString().replaceAll(RegExp('[«»]'), ''))};
          for (final x in d['q'] as List) { if (frag(x[0]) || !have.add(_hk(x[0]))) continue; final n = d['n'][x[1]], h = d['h'][x[1]];
            _q.add([x[2] == 1 ? x[0] : '«${x[0]}»', n, h, '📜 من أخبار $n $h', d['s'][x[3]], x[4]]); } }
      } catch (_) {}
      try {
        final t = await _get('salaf.json');
        if (t != null) { final d = jsonDecode(t) as Map; salaf = d; final have = {for (final q in _q) q[0].toString().replaceAll(RegExp('[«»]'), '').substring(0, math.min(40, q[0].toString().replaceAll(RegExp('[«»]'), '').length))};
          for (final p in d['p'] as List) { for (final x in p['q'] as List) { final s = x[0] as String; final k = s.substring(0, math.min(40, s.length)); if (s.length > 900 || s.trim().length < 35 || !have.add(k)) continue;
            _q.add([x[1] == 1 ? s : '«$s»', p['n'], 'رحمه الله', '📜 من أخبار ${p['n']} رحمه الله', d['s'][x[2]], 1]); } } }
      } catch (_) {}
      for (final b in books) {
        try { final t = await _get('hd/$b.json'); if (t != null) _bk[b] = jsonDecode(t); } catch (_) {}
        await Future.delayed(const Duration(seconds: 20));
      }
    });
  }

  static Map<String, List<HQItem>> _pool() {
    final P = <String, List<HQItem>>{};
    _bk.forEach((b, d) { final k = '📖 ${d['n']}'; P[k] = [for (final h in d['h'] as List) HQItem('${b.substring(0, 3)}${h[1]}', h[0], '${d['n']} (${h[1]})', k)]; });
    for (final h in _h) { (P['منتقيات'] ??= []).add(HQItem('c${_hk(h[0])}', '«${h[0]}»', h[1], 'قال رسول الله ﷺ')); }
    final R = _riyad;
    if (R != null) { final hs = R['h'] as List; for (var i = 0; i < hs.length; i++) { final h = hs[i]; final kk = (R['k'] as List).length > h[2] ? R['k'][h[2]] : 'رياض الصالحين'; (P[kk] ??= []).add(HQItem('r$i', h[0], '${h[1]} — رياض الصالحين', '📖 $kk')); } }
    return P;
  }

  static HQItem? _pickQ(SharedPreferences p) {
    if (_q.isEmpty) return null;
    final seen = (p.getStringList('hq_qseen') ?? []).toSet(), bad = (p.getStringList('hq_bad') ?? []).toSet();
    var L = [for (var i = 0; i < _q.length; i++) if (!seen.contains('q${_hk(_q[i][0])}') && !bad.contains('q${_hk(_q[i][0])}')) i];
    if (L.isEmpty) { seen.clear(); L = [for (var i = 0; i < _q.length; i++) if (!bad.contains('q${_hk(_q[i][0])}')) i]; }
    if (L.isEmpty) return null;
    final pr = L.where((i) => _q[i].length > 5 && _q[i][5] == 1).toList();
    if (pr.isNotEmpty && _r.nextDouble() < .7) L = pr;
    final q = _q[L[_r.nextInt(L.length)]]; final id = 'q${_hk(q[0])}';
    seen.add(id); p.setStringList('hq_qseen', seen.toList());
    return q.length > 3 && q[3] != null && q[3] != '' ? HQItem(id, q[0], q.length > 4 ? (q[4] ?? '') : '', q[3]) : HQItem(id, '«${q[0]}»', '', '💬 قال ${q[1]} ${q[2]}');
  }

  static HQItem? _pickH(SharedPreferences p) {
    final P = _pool(); if (P.isEmpty) return null;
    final seen = (p.getStringList('hq_hseen') ?? []).toSet(); final last = p.getString('hq_last') ?? '', lastK = p.getString('hq_lk') ?? '';
    Map<String, List<HQItem>> av(bool useSeen) => {for (final e in P.entries) if (e.value.any((o) => (!useSeen || !seen.contains(o.id)) && o.id != last)) e.key: e.value.where((o) => (!useSeen || !seen.contains(o.id)) && o.id != last).toList()};
    var L = av(true); if (L.isEmpty) { seen.clear(); L = av(false); }
    var ks = L.keys.toList(); if (ks.length > 1) ks = ks.where((k) => k != lastK).toList();
    final k = ks[_r.nextInt(ks.length)], l = L[k]!, o = l[_r.nextInt(l.length)];
    seen.add(o.id); final sl = seen.toList(); p.setStringList('hq_hseen', sl.length > 6000 ? sl.sublist(sl.length - 6000) : sl);
    p.setString('hq_last', o.id); p.setString('hq_lk', k);
    return o;
  }

  /// حديث مرة وقول مرة (زي القديم)
  static Future<HQItem?> pick() async {
    final p = await SharedPreferences.getInstance();
    final nx = (p.getString('hq_alt') ?? 'h') == 'h' ? 'q' : 'h'; await p.setString('hq_alt', nx);
    return (nx == 'q' ? _pickQ(p) : _pickH(p)) ?? _pickH(p) ?? _pickQ(p);
  }

  /// يظهر لو عدّت ساعة من آخر مرة
  static Future<void> maybeShow({bool force = false}) async {
    await start();
    final p = await SharedPreferences.getInstance(); final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - (p.getInt('hq_t') ?? 0) < gap.inMilliseconds) return;
    _skips = 0;
    await p.setInt('hq_t', now);
    final o = await pick(); if (o != null) cur.value = o;
  }

  static void hide() => cur.value = null;

  /// الأقوال المقصوصة من سياق أكبر (بتبدأ بـ «فقال/وكان/ثم/هذا…» أو قصيرة أوي أو سؤال من غير جواب) — مبتظهرش
  static final _fragRe = RegExp(r'^(?:(?:و|ف)(?:كان|كانت|قال|قالت|لما|إن|إذا|لم|لا|ما|هو|هي|ذلك|هذا|هذه|عزم|قد|لقد|لو|كيف|إني|أنا|منها|منهم|بينما|جعل|أخذ|رأى|رأيت|قلت|قيل)|ثم|أو|بل|يعني|أي|قال|قالت|قلت|قيل|فقلت|فقال|هذا|هذه|ذلك|هو|هي|هم|إليه|عليه|منه|له|حتى|لكن|ولكن|أنه|أنها|إنه|إنها)(?=\s|[:،,])');
  static bool frag(dynamic s) { final t = '$s'.trim(); return t.length < 35 || _fragRe.hasMatch(t) || t.endsWith('؟') || t.endsWith('?'); }

  /// قول (مش حديث ولا آية) — آيات القرآن الـ id بتاعها بيبدأ بـ qur فبنفرّقها بالعنوان
  static bool isQuote(HQItem o) => o.id.startsWith('q') && !o.k.startsWith('📖');

  static int _skips = 0;
  static Future<void> markBad(String id) async {
    final p = await SharedPreferences.getInstance(); final b = p.getStringList('hq_bad') ?? [];
    if (!b.contains(id)) { b.add(id); await p.setStringList('hq_bad', b); }
  }
  /// القول طلع مقصوص ومعناه مش واضح → نجيب غيره
  static Future<void> skip() async {
    final p = await SharedPreferences.getInstance();
    final o = ++_skips > 4 ? _pickH(p) : (_pickQ(p) ?? _pickH(p));
    cur.value = o;
  }

  /// 💡 شرح الحديث/القول (Gemini المجاني) — بيتحفظ على الجهاز، ومن غير نت أو مفتاح بيرجع null
  static Future<Map?> sharh(HQItem o) async {
    final p = await SharedPreferences.getInstance(); final ck = 'hq_sh_${o.id}';
    final c = p.getString(ck); if (c != null) { try { return jsonDecode(c); } catch (_) {} }
    final k = Ai.key(); if (k.isEmpty) return null;
    final isQ = isQuote(o);
    final prompt = 'ده نص بيظهر في تطبيق كتذكير يومي.\nالعنوان: ${o.k}\nالمصدر: ${o.s.isEmpty ? 'غير مذكور' : o.s}\nالنص: ${o.t}\n\n'
        '${isQ ? '1) احكم الأول: هل النص مفهوم ومكتمل المعنى لوحده؟ لو مقطوع من كلام أو قصة أكبر لدرجة إن القارئ مش هيفهم المقصود، أو ممكن يتفهم غلط، أو مجرد كلام عن رجال أو أسانيد أو مسألة جزئية مش نافعة للقارئ العادي ← ok=false.\n2) لو ok=true' : 'ok=true دايماً، و'} '
        'اكتب شرح في 2 لـ 4 جمل قصيرة بلغة عربية بسيطة قريبة من العامية المصرية: مين القائل باختصار لو معروف، والمقصود بالكلام، ومعنى أي كلمة صعبة، وإزاي الواحد يطبّقه في حياته وشغله. '
        'لو النص جزء من كلام أطول اشرح المعنى الكامل اللي يقصده القائل بكلامك إنت. ممنوع تخترع قصة أو تزوّد كلام على لسان حد أو تنسب حاجة مش متأكد منها؛ لو السياق مش معروف اشرح المعنى الظاهر بس.\n'
        'رجّع JSON بس بالشكل ده: {"ok": true, "sharh": "..."}';
    final body = jsonEncode({'contents': [{'role': 'user', 'parts': [{'text': prompt}]}], 'generationConfig': {'temperature': 0.2, 'responseMimeType': 'application/json'}});
    for (final m in await Ai.models(lite: true)) {
      try {
        final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'}, body: body).timeout(const Duration(seconds: 30));
        if (r.statusCode == 400 || r.statusCode == 403) break;
        if (r.statusCode != 200) continue;
        final o2 = jsonDecode(utf8.decode(r.bodyBytes));
        var t = ((((o2['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List?) ?? []).map((x) => '${x['text'] ?? ''}').join()).trim();
        final a = t.indexOf('{'), b = t.lastIndexOf('}'); if (a < 0 || b <= a) continue; t = t.substring(a, b + 1);
        final j = jsonDecode(t); if (j is! Map) continue;
        final res = {'ok': j['ok'] != false, 'sharh': '${j['sharh'] ?? ''}'.trim()};
        if (res['ok'] == true && (res['sharh'] as String).isEmpty) continue;
        await p.setString(ck, jsonEncode(res));
        return res;
      } catch (_) {}
    }
    return null;
  }
}
