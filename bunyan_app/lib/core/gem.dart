/// ⚡ سرعة المساعد: لو موديل اتأخر أو جوجل مزنوقة، موديل تاني يشتغل معاه وأول رد سليم هو اللي ييجي
/// (من غير أي مكتبات — علشان يتجرّب لوحده: dart run tool/gem_test.dart)
import 'dart:async';
import 'dart:convert';

class GemRes { final String model; final List parts; GemRes(this.model, this.parts); }
typedef GemPost = Future<(int, String)> Function(String model, String body);

class Gem {
  /// موديل وقع أو بطيء → يتأخر في الترتيب لحد الوقت ده (مايتشالش خالص)
  static final Map<String, DateTime> _bad = {};
  static final Set<String> _noThink = {};
  static void reset() { _bad.clear(); _noThink.clear(); }
  static void _cool(String m, Duration d) => _bad[m] = DateTime.now().add(d);
  static bool isBad(String m) => _bad[m]?.isAfter(DateTime.now()) ?? false;
  static String short(String m) => m.replaceFirst('gemini-', '');

  /// التفكير: Gemini 3 وأحدث بـ thinkingLevel، و2.5 بـ thinkingBudget، والأقدم مابيفكرش
  static Map<String, dynamic>? think(String m, {bool light = false}) {
    if (_noThink.contains(m) || m.contains('pro')) return null;
    if (RegExp(r'gemini-([3-9]|\d{2})').hasMatch(m) || m.contains('latest')) return {'thinkingLevel': light ? 'minimal' : 'medium'};
    if (m.contains('gemini-2.5')) return {'thinkingBudget': light ? 0 : (m.contains('lite') ? 1024 : 4096)};
    return null;
  }

  /// السليم الأول واللي وقع قريب في الآخر. للأسئلة: 2 Flash وبعدهم Lite احتياطي سريع
  static List<String> order(List<String> ms, {bool light = false, String? first}) {
    final lt = ms.where((m) => m.contains('lite')).toList(), fl = ms.where((m) => !m.contains('lite')).toList();
    final all = light ? [...lt, ...fl] : [...fl.take(2), ...lt.take(1), ...fl.skip(2), ...lt.skip(1)];
    return {if (first != null) first, ...all.where((m) => !isBad(m)), ...all.where(isBad)}.toList();
  }

  static List _parts(String b) {
    try { final o = jsonDecode(b); final c = (o['candidates'] as List?)?.firstOrNull?['content']; return ((c is Map ? c['parts'] : null) as List?) ?? []; } catch (_) { return []; }
  }
  static bool _ok(List p) => p.any((x) => x is Map && (x['functionCall'] is Map || (x['thought'] != true && '${x['text'] ?? ''}'.trim().isNotEmpty)));

  /// بيبعت لأول موديل، ولو عدّى [hedge] من غير رد يشغّل اللي بعده معاه. اللي يقع ينقل للي بعده فوراً من غير انتظار
  static Future<GemRes?> race(List<String> ms, Map<String, dynamic> base, GemPost post, List<String> errs,
      {bool light = false, Duration hedge = const Duration(seconds: 9), Duration each = const Duration(seconds: 30), Duration total = const Duration(seconds: 45)}) {
    final done = Completer<GemRes?>(); final live = <String>{}; var i = 0; Timer? h;
    void end(GemRes? r) { if (!done.isCompleted) { h?.cancel(); done.complete(r); } }
    late void Function() next;
    Future<void> one(String m) async {
      live.add(m);
      try {
        final t = think(m, light: light);
        final gc = {...?(base['generationConfig'] as Map<String, dynamic>?), if (t != null) 'thinkingConfig': t};
        final (st, b) = await post(m, jsonEncode({...base, 'generationConfig': gc})).timeout(each);
        if (done.isCompleted) return;
        if (st == 200) {
          final p = _parts(b);
          if (_ok(p)) {
            _bad.remove(m); live.remove(m);
            for (final x in live) { _cool(x, const Duration(minutes: 5)); } // لسه مارديش وغيره سبقه = بطيء
            end(GemRes(m, p)); return;
          }
          errs.add('${short(m)}: رد فاضي');
        } else if (st == 400 && t != null) {
          _noThink.add(m); live.remove(m); return one(m); // الموديل مش قابل إعداد التفكير → من غيره
        } else {
          errs.add('${short(m)}: $st');
          _cool(m, st == 429 ? const Duration(minutes: 2) : st == 404 ? const Duration(hours: 6) : const Duration(minutes: 1));
        }
      } catch (e) {
        if (done.isCompleted) return;
        errs.add('${short(m)}: ${e is TimeoutException ? 'مهلة' : 'نت'}');
        if (e is TimeoutException) _cool(m, const Duration(minutes: 5));
      }
      live.remove(m); next();
    }
    next = () {
      if (done.isCompleted) return; h?.cancel();
      if (i >= ms.length) { if (live.isEmpty) end(null); return; }
      unawaited(one(ms[i++]));
      if (i < ms.length) h = Timer(hedge, () { if (live.length < 3) next(); });
    };
    next();
    return done.future.timeout(total, onTimeout: () { errs.add('مهلة'); end(null); return null; });
  }

  static const _hi = {'هلا', 'هلو', 'اهلا', 'مرحبا', 'السلام', 'سلام', 'سلامو', 'صباح', 'مساء', 'ازيك', 'هاي', 'hi', 'hello', 'hey', 'شكرا', 'تسلم', 'مشكور'};
  static const _with = {'يا', 'و', 'عليكم', 'ورحمه', 'الله', 'وبركاته', 'الخير', 'الفل', 'النور', 'وسهلا', 'عامل', 'ايه', 'اخبارك', 'بيك', 'جدا', 'والله', 'مساعد', 'بنيان', 'باشا', 'صاحبي', 'there'};
  /// سلام أو شكر وبس (مفيهوش سؤال ولا طلب). [t] متنضّف بـ Agent._nz — «تمام» و«اه» مش هنا لأنهم ممكن يكونوا موافقة على حاجة
  static bool greeting(String t) {
    final w = t.split(' ').where((x) => x.isNotEmpty).toList();
    return w.isNotEmpty && w.length <= 7 && w.any(_hi.contains) && w.every((x) => _hi.contains(x) || _with.contains(x));
  }
}
