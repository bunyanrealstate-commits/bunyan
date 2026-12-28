// تجربة سرعة المساعد من غير نت: dart run tool/gem_test.dart
import 'dart:async';
import 'dart:convert';
import '../lib/core/gem.dart';
String ok(String t) => jsonEncode({'candidates': [{'content': {'parts': [{'text': t}]}}]});
const s = Duration(milliseconds: 100); // ثانية = 100ms في التجربة
var bad = 0;
void t(String n, bool c, [Object? x]) { print('${c ? '✅' : '❌'} $n ${x ?? ''}'); if (!c) bad++; }
Future<void> main() async {
  const ms = ['gemini-flash-latest', 'gemini-3.6-flash', 'gemini-3.5-flash', 'gemini-2.5-flash', 'gemini-3.5-flash-lite', 'gemini-2.5-flash-lite'];
  Future<(GemRes?, int, List<String>, List<String>)> go(GemPost f, {List<String>? l, bool light = false}) async {
    final e = <String>[], c = <String>[]; final w = Stopwatch()..start();
    final r = await Gem.race(l ?? Gem.order(ms, light: light), {'contents': [], 'generationConfig': {'temperature': .3}}, (m, b) { c.add(m); return f(m, b); }, e, light: light, hedge: s * 6, each: s * 30, total: s * 45);
    return (r, w.elapsedMilliseconds ~/ 100, e, c);
  }
  var (r, sec, e, c) = await go((m, b) async { await Future.delayed(s * 2); return (200, ok('تمام')); });
  t('الأول رد: موديل واحد بس', r!.model == ms[0] && c.length == 1 && sec <= 3, '$sec ث');
  Gem.reset(); (r, sec, e, c) = await go((m, b) async { await Future.delayed(m == ms[0] ? s * 40 : s * 2); return (200, ok('x')); });
  t('الأول معلّق: التاني ينقذه', r!.model == ms[1] && sec <= 9, '$sec ث (كان 60+)');
  t('والسؤال اللي بعده مايبدأش بالبطيء', Gem.order(ms).first == ms[1]);
  Gem.reset(); (r, sec, e, c) = await go((m, b) async { await Future.delayed(s ~/ 2); return m.contains('lite') ? (200, ok('x')) : (503, ''); });
  t('ضغط 503: نقل فوري', r!.model == ms[4] && sec <= 3, '$sec ث $e');
  Gem.reset(); (r, sec, e, c) = await go((m, b) async => b.contains('thinkingConfig') ? (400, '') : (200, ok('x')));
  t('400 من التفكير: نفس الموديل من غيره', r!.model == ms[0] && c.length == 2 && e.isEmpty);
  Gem.reset(); (r, sec, e, c) = await go((m, b) async => (429, ''));
  t('كله 429: يقف ويقول السبب', r == null && e.length == ms.length && c.length == ms.length && e.every((x) => x.endsWith('429')));
  Gem.reset(); (r, sec, e, c) = await go((m, b) async => throw Exception('no net'));
  t('مفيش نت: يقف فوراً', r == null && sec <= 1 && e.every((x) => x.endsWith('نت')));
  Gem.reset(); (r, sec, e, c) = await go((m, b) => Completer<(int, String)>().future);
  t('كله معلّق: مايزيدش عن الحد', r == null && sec <= 46, '$sec ث، $e');
  Gem.reset(); (r, sec, e, c) = await go((m, b) async => m == ms[0] ? (200, '{}') : (200, ok('x')));
  t('رد فاضي: اللي بعده', r!.model == ms[1]);
  t('الخفيف يبدأ بـ Lite من غير تفكير', Gem.order(ms, light: true).first == ms[4] && Gem.think(ms[4], light: true)!['thinkingLevel'] == 'minimal' && Gem.think(ms[5], light: true)!['thinkingBudget'] == 0);
  t('أسئلة الشغل بتفكير قليل (السرعة أهم)', Gem.think(ms[1])!['thinkingLevel'] == 'low' && Gem.think(ms[3])!['thinkingBudget'] == 512);
  t('2.0 من غير تفكير', Gem.think('gemini-2.0-flash') == null);
  t('اللفة التانية بنفس الموديل', Gem.order(ms, first: ms[3]).first == ms[3] && Gem.order(ms, first: ms[3]).length == ms.length);
  for (final q in ['هلا', 'السلام عليكم ورحمه الله', 'صباح الخير يا باشا', 'شكرا', 'hi', 'ازيك عامل ايه']) t('سلام: $q', Gem.greeting(q));
  for (final q in ['تمام', 'اه', 'ايه', 'هلا رصيدي كام', 'مين متاخر', 'عامل ايه الرصيد', '']) t('مش سلام: $q', !Gem.greeting(q));
  print(bad == 0 ? 'ALL GOOD' : 'FAILED $bad'); if (bad > 0) throw 'fail';
}
