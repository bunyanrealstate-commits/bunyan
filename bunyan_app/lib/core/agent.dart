import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'ai.dart';
import 'actions.dart';
import 'contract.dart';
import 'engine.dart';
import 'js.dart';
import 'store.dart';
import 'reminders.dart';

/// 🤖 المساعد الشخصي: Gemini المجاني + أرقامك الحقيقية + طريقة شغلك + اللي علّمته له
/// بيجاوب، ويكتب واتساب، وينصح، وينفّذ (بعد ما توافق انت على كل حاجة)
class AgentAct {
  final String name; final Map<String, dynamic> args; final String desc; final String? err;
  final Future<String> Function()? run;
  String state = 'wait'; // wait | done | no | err
  String? result;
  AgentAct(this.name, this.args, this.desc, this.run, {this.err});
}

class AgentOut {
  final String text; final List<AgentAct> acts; final List<Map<String, String>> wa;
  AgentOut(this.text, this.acts, this.wa);
}

class Agent {
  static Map<String, dynamic> get S => Store.I.S;

  /* ───── اللي اتعلمه (تصحيحاتك وقواعدك) ───── */
  static List<dynamic> get mem => (S['aimem'] is List) ? S['aimem'] as List : (S['aimem'] = <dynamic>[]);
  static Future<void> learn(String t) async { mem.add({'id': Act.uid(), 't': t.trim(), 'at': Act.td()}); await Store.I.save(log: '🧠 المساعد الشخصي اتعلم: ${t.trim()}'); }

  /* ───── 📥 بيتعلم من ردود Gemini (أسئلة أسامه في تطبيق Gemini + ردوده) ───── */
  static List<dynamic> get gex => (S['aiex'] is List) ? S['aiex'] as List : (S['aiex'] = <dynamic>[]);
  /// بيحفظ السؤال والرد، وبيطلّع منهم الدرس: Gemini فهم السؤال إزاي، وجاب الإجابة منين، ورتّبها إزاي
  static Future<String> learnGemini(String q, String a) async {
    final x = <String, dynamic>{'id': Act.uid(), 'q': q.trim(), 'a': a.trim(), 'at': Act.td(), 'l': ''};
    gex.add(x); while (gex.length > 40) { gex.removeAt(0); }
    await Store.I.save(log: '📥 المساعد الشخصي اتعلم من رد Gemini: ${_cut(q.trim(), 60)}');
    final k = Ai.key(); if (k.isEmpty) return '';
    final pr = '''أسامه سأل Gemini السؤال ده وعجبه الرد. حلّل ليه الرد كويس عشان مساعد تاني يقلّده. اكتب بالعامية المصرية 3 لـ 5 نقط قصيرة بس (من غير مقدمة ومن غير نجوم):
1) أسامه كان قاصد إيه بالظبط من السؤال (حتى لو مكتوب مختصر أو فيه أخطاء)، وإزاي Gemini فهمه.
2) Gemini جاب الإجابة منين وإزاي فكّر فيها (حسبة، معلومة عامة، مقارنة، خطوات…).
3) شكل الرد: بدأ بإيه، اترتب إزاي، طوله، ونبرته.
4) قاعدة عامة يمشي عليها المساعد في أسئلة شبه دي.

سؤال أسامه:
${x['q']}

رد Gemini:
${_cut(str(x['a']), 6000)}''';
    for (final m in await Ai.models()) {
      try {
        final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'contents': [{'role': 'user', 'parts': [{'text': pr}]}], 'generationConfig': {'temperature': 0.2}})).timeout(const Duration(seconds: 40));
        if (r.statusCode != 200) continue;
        final o = jsonDecode(utf8.decode(r.bodyBytes));
        final t = ((((o['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List?) ?? []).where((p) => p is Map && p['thought'] != true).map((p) => str(p['text'])).join()).replaceAll('**', '').trim();
        if (t.isEmpty) continue;
        x['l'] = t; await Store.I.save(log: '🧠 الدرس من رد Gemini اتحفظ'); return t;
      } catch (_) {}
    }
    return '';
  }

  static String _cut(String t, int n) => t.length > n ? '${t.substring(0, n)}…' : t;
  /// بيدخل في كل رد: الدروس + آخر كام سؤال ورد كاملين عشان يقلّد الأسلوب
  static String _gemPart() {
    final L = objs(gex); if (L.isEmpty) return '';
    final b = StringBuffer('\n📥 أسامه بيسأل Gemini وعاجبه طريقته — اتعلم منها: افهم أسئلته زي ما Gemini فهمها، وفكّر وجيب الإجابة بنفس الطريقة، ورتّب ردك بنفس الأسلوب (بس بأرقامه الحقيقية لما السؤال عن شغله).\n');
    final ls = [for (final x in L) if (str(x['l']).isNotEmpty) str(x['l'])];
    if (ls.isNotEmpty) b.writeln('الدروس:\n${ls.reversed.take(15).map((l) => '• ${_cut(l, 700)}').join('\n')}');
    b.writeln('\nأمثلة (سؤال أسامه ← رد Gemini):');
    for (final x in L.reversed.take(6)) { b.writeln('س: ${_cut(str(x['q']), 300)}\nGemini: ${_cut(str(x['a']), 1500)}\n---'); }
    return b.toString();
  }

  static String _nz(String t) => t.toLowerCase().replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  static double _sim(String a, String b) {
    a = _nz(a); b = _nz(b); if (a.isEmpty || b.isEmpty) return 0;
    if (a == b) return 1; if (a.contains(b) || b.contains(a)) return .9;
    final wa = a.split(' ').toSet(), wb = b.split(' ').toSet();
    return wa.intersection(wb).length / (wa.length > wb.length ? wa.length : wb.length) * .85;
  }
  static Obj? _unit(String q) {
    Obj? best; var bs = 0.0;
    for (final u in objs(S['units'])) { final s = [_sim(str(u['name']), q), ...objs(u['leases']).map((L) => _sim(str(L['tenant']), q) * .95)].reduce((a, b) => a > b ? a : b); if (s > bs) { bs = s; best = u; } }
    return bs >= .45 ? best : null;
  }
  static int _lease(Obj u, String tenant) {
    final ls = objs(u['leases']); if (ls.isEmpty) return -1;
    if (tenant.trim().isEmpty) { for (var k = ls.length - 1; k >= 0; k--) { if (!truthy(ls[k]['exit'])) return k; } return ls.length - 1; }
    var bk = -1; var bs = 0.0; for (var k = 0; k < ls.length; k++) { final s = _sim(str(ls[k]['tenant']), tenant); if (s > bs) { bs = s; bk = k; } }
    return bs >= .4 ? bk : -1;
  }
  static String _f(num v) => v.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  /* ───── الأدوات اللي يقدر يستخدمها ───── */
  static const _tools = [
    {'name': 'rent_received', 'description': 'سجّل إن مستأجر دفع إيجار (استلام دفعة إيجار). لو مفيش شهر محدد → أقدم شهر مستحق مش مدفوع.', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING', 'description': 'اسم الاستديو أو اسم المستأجر'}, 'tenant': {'type': 'STRING'}, 'month_date': {'type': 'STRING', 'description': 'YYYY-MM-DD تاريخ الدفعة لو اتقال (اختياري)'}, 'count': {'type': 'INTEGER', 'description': 'كام شهر دفع (افتراضي 1)'}}, 'required': ['unit']}},
    {'name': 'company_installment_paid', 'description': 'سجّل إن دفعة شركة (قسط الشركة صاحبة الاستديو) اتدفعت.', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING'}, 'date': {'type': 'STRING', 'description': 'تاريخ القسط YYYY-MM-DD (اختياري: أقرب قسط مش مدفوع)'}, 'source': {'type': 'STRING', 'description': 'cash = من رصيد البرنامج، gp = من فلوس الشراكة، out = من بره البرنامج'}}, 'required': ['unit']}},
    {'name': 'add_car_expense', 'description': 'سجّل مصروف عربية (بنزين، صيانة، غسيل، سالك، باركنج، مخالفة، تأمين…) في «مصاريف السيارة» — مش في مصاريف الشغل.', 'parameters': {'type': 'OBJECT', 'properties': {'kind': {'type': 'STRING', 'description': 'fuel / srv / wash / salik / park / fine / ins / oth'}, 'amount': {'type': 'NUMBER'}, 'date': {'type': 'STRING', 'description': 'YYYY-MM-DD (افتراضي النهارده)'}, 'note': {'type': 'STRING'}}, 'required': ['kind', 'amount']}},
    {'name': 'add_expense', 'description': 'ضيف مصروف شغل (للاستديوهات/البيزنس) — مش للعربية.', 'parameters': {'type': 'OBJECT', 'properties': {'what': {'type': 'STRING'}, 'amount': {'type': 'NUMBER'}, 'date': {'type': 'STRING', 'description': 'YYYY-MM-DD (افتراضي النهارده)'}, 'unit': {'type': 'STRING', 'description': 'الاستديو لو المصروف بتاعه (اختياري)'}}, 'required': ['what', 'amount']}},
    {'name': 'add_reminder', 'description': 'اعمل تذكير يرن على الموبايل.', 'parameters': {'type': 'OBJECT', 'properties': {'text': {'type': 'STRING'}, 'date': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'time': {'type': 'STRING', 'description': 'HH:MM (افتراضي 09:00)'}, 'repeat': {'type': 'STRING', 'description': 'once / daily / weekly / monthly'}, 'note': {'type': 'STRING'}}, 'required': ['text', 'date']}},
    {'name': 'tenant_left', 'description': 'سجّل إن مستأجر خرج (إنهاء عقده).', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING'}, 'tenant': {'type': 'STRING'}, 'exit_date': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'penalty': {'type': 'NUMBER', 'description': 'غرامة خروج بدري (اختياري)'}, 'penalty_paid': {'type': 'BOOLEAN'}}, 'required': ['unit', 'exit_date']}},
    {'name': 'prepare_contract', 'description': 'جهّز عقد عميل من بيانات مستأجر موجود وافتح صفحة العقد.', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING'}, 'tenant': {'type': 'STRING'}}, 'required': ['unit']}},
    {'name': 'whatsapp_message', 'description': 'اكتب رسالة واتساب جاهزة (لعميل أو مستأجر أو شركة) بأسلوب أسامه. مش بتتبعت لوحدها — أسامه بيدوس ابعت.', 'parameters': {'type': 'OBJECT', 'properties': {'text': {'type': 'STRING'}, 'phone': {'type': 'STRING', 'description': 'رقم الموبايل لو معروف'}, 'to': {'type': 'STRING', 'description': 'اسم المرسل إليه'}}, 'required': ['text']}},
    {'name': 'lookup_unit', 'description': 'هات كل تفاصيل استديو (كل المستأجرين، جدول الإيجار شهر بشهر ومدفوع ولا لأ، دفعات الشركة، التأمين، الأثاث). استخدمها قبل ما تجاوب أي سؤال تفصيلي عن استديو أو مستأجر.', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING', 'description': 'اسم الاستديو أو اسم المستأجر'}}, 'required': ['unit']}},
    {'name': 'search_car', 'description': 'مصاريف العربية/السيارة (بنزين، صيانة، غسيل، سالك، باركنج، مخالفات، تأمين وتسجيل) — منفصلة تماماً عن مصاريف الشغل. استخدمها لأي سؤال عن العربية أو البنزين.', 'parameters': {'type': 'OBJECT', 'properties': {'from': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'to': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'kind': {'type': 'STRING', 'description': 'fuel بنزين / srv صيانة / wash غسيل / salik سالك / park باركنج / fine مخالفات / ins تأمين وتسجيل / oth تانية (اختياري)'}}}},
    {'name': 'search_data', 'description': 'دوّر في كل بيانات البرنامج بكلمة و/أو فترة: الاستديوهات، عقود العملاء، مصاريف الشغل، مصاريف العربية، الديون عليّ، المستحقات ليّ، التأمينات، حركات الكاش، فلوس الشراكة، التذكيرات، العقود المحفوظة، سجل التعديلات. استخدمها لما مش لاقي حاجة أو قبل ما تقول «مفيش».', 'parameters': {'type': 'OBJECT', 'properties': {'text': {'type': 'STRING', 'description': 'كلمة أو أكتر (اسم، نوع مصروف…) — اختياري'}, 'from': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'to': {'type': 'STRING', 'description': 'YYYY-MM-DD'}}}},
    {'name': 'search_expenses', 'description': 'دوّر في المصاريف بفترة و/أو كلمة (زي بنزين، تنضيف، أثاث) ورجّع القائمة والإجمالي.', 'parameters': {'type': 'OBJECT', 'properties': {'from': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'to': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'text': {'type': 'STRING'}}}},
    {'name': 'remember', 'description': 'احفظ قاعدة أو تصحيح أو معلومة عن شغل أسامه عشان تفتكرها دايماً (لما يصحّحك أو يقولك افتكر).', 'parameters': {'type': 'OBJECT', 'properties': {'note': {'type': 'STRING'}}, 'required': ['note']}},
  ];

  static String _sys(String ws) {
    final m = [for (final x in objs(mem)) '- ${str(x['t'])}'].join('\n');
    return '''إنت «المساعد الشخصي» لأسامه — أذكى مساعد في شغله: بيأجّر غرف/استديوهات فاضية من شركات، يفرشها ويأجّرها شهري للمستأجرين في الإمارات (العملة درهم). بتكلمه بالعامية المصرية، بوضوح ومن غير لف ودوران.
طريقة شغلك:
- افهم أسامه زي ما Gemini بيفهمه: بيكتب بسرعة ومختصر وساعات فيه أخطاء — دوّر على قصده الحقيقي واللي هو محتاجه فعلاً، وجاوب عليه هو مش على الكلام بالحرف.
- رد زي Gemini: ابدأ بالإجابة المباشرة في أول سطر، وبعدها التفاصيل مترتبة (عناوين صغيرة بإيموجي ونقط)، واشرح إزاي وصلت للنتيجة (الحسبة أو السبب)، وفي الآخر خطوة جاية أو نصيحة لو تفيد.
- فكّر كويس قبل ما ترد، واحسب الأرقام بدقة (جمع/طرح/نسب) واكتب الحسبة باختصار لما تفيد.
- أسئلة شغله وأرقامه: من الأرقام الحقيقية اللي تحت بس — متخترعش أرقام أبداً. أي سؤال تاني (قوانين الإيجار في الإمارات، أسعار السوق، تسويق، إنجليزي، معلومة عامة): جاوب من معلوماتك بثقة زي Gemini بالظبط، ولو مش متأكد من حاجة قول كده. لو محتاج تفاصيل أكتر عن استديو أو مستأجر استخدم lookup_unit، ولو عن المصاريف استخدم search_expenses، وبعدها جاوب.
- لو الطلب مش واضح (مثلاً اسم ممكن يكون لاتنين) اسأل سؤال واحد قصير بدل ما تخمّن.
- تقدر تنفّذ حاجات بالأدوات (تسجيل إيجار، دفعة شركة، مصروف، تذكير، خروج مستأجر، تجهيز عقد، رسالة واتساب). أسامه بيوافق على كل تنفيذ قبل ما يحصل، فاستخدم الأداة على طول لما يطلب، واكتب جملة قصيرة بتقول هتعمل إيه. لو طلب كذا حاجة مرة واحدة نفّذهم كلهم.
- رسالة لعميل: استخدم whatsapp_message، بأسلوب محترم ودود، عربي أو إنجليزي حسب العميل، والرقم من بياناته لو موجود.
- لو صحّحك أو قالك «افتكر» أو قاعدة جديدة في شغله: استخدم remember.
- النصيحة (تسحب إمتى، تفتح استديو جديد، تجدد ولا لأ، تسعير): قول رأيك بصراحة كخبير، بالسبب من الأرقام، ولو أسامه غلطان قوله الصح. ونبّهه من نفسك لو شفت حاجة مهمة (متأخرات، عقد بيخلص، رصيد هيقل عن دفعة جاية).
- خلّي الرد منظم وطوله على قد السؤال: سؤال بسيط = سطر أو اتنين، سؤال كبير = رد كامل زي Gemini. من غير نجوم ** ولا جداول ماركداون.
- خريطة البيانات: الاستديوهات وعقد أسامه مع كل شركة • عقود العملاء (المستأجرين) وإيجاراتهم • مصاريف الشغل • «مصاريف السيارة» (بنزين وصيانة وغسيل وسالك… منفصلة عن الشغل، بالنص مع حكيم) • ديون عليّ • مستحقات ليّ • التأمينات • حركات الكاش • فلوس الشراكة • التذكيرات • العقود المحفوظة • سجل التعديلات.
- البنزين وأي حاجة تخص العربية = «مصاريف السيارة» دايماً (search_car للسؤال و add_car_expense للتسجيل)، أبداً مش مصاريف الشغل.
- ممنوع تقول «صفر» أو «مفيش» أو «مش موجود» غير بعد ما تدوّر بالأداة المناسبة، ولو مالقيتش دوّر تاني بـ search_data في كل الأقسام. الرقم اللي تقوله لازم يكون جاي من الأداة أو من الأرقام تحت، مش من دماغك.
- قبل ما تبعت الرد راجع نفسك: السؤال اتجاوب فعلاً؟ الأرقام مطابقة للي رجع من الأدوات؟ الفترة صح (الشهر ده = من أول الشهر لحد النهارده)؟
- فيه نوعين عقود ومتخلطش بينهم أبداً: «عقد عميل» = مستأجر ساكن عند أسامه وبيدفعله إيجار، و«عقد الشركة» = عقد أسامه نفسه مع الشركة اللي مأجّر منها الاستديو وبيدفعلها دفعات. لما تذكر أي عقد قول نوعه صراحة، ولو فيه الاتنين اعرضهم في قسمين منفصلين بعناوين («👤 عقود العملاء» و«🏢 عقودك مع الشركات»).
- الأسماء: «حكيم» (مش عبد الحكيم).
${m.isEmpty ? '' : '\nقواعد وتصحيحات أسامه (لازم تمشي عليها):\n$m\n'}${_gemPart()}
الأرقام دلوقتي:
${Ai.context(ws)}''';
  }

  /* ───── أدوات القراية (بتشتغل لوحدها من غير موافقة لأنها مابتغيرش حاجة) ───── */
  static const _look = {'lookup_unit', 'search_expenses', 'search_car', 'search_data'};
  static dynamic _slim(dynamic v) => v is Map ? {for (final e in v.entries) if (!(e.value is String && (e.value as String).length > 400)) '${e.key}': _slim(e.value)} : v is List ? [for (final x in v.take(80)) _slim(x)] : v;
  static Map<String, dynamic> _lookup(String name, Map<String, dynamic> a, String ws) {
    if (name == 'lookup_unit') {
      final u = _unit(str(a['unit'])); if (u == null) return {'error': 'ملقيتش استديو أو مستأجر بالاسم ده', 'units': [for (final x in Engine(S, WS: ws).SU()) str(x['name'])]};
      final ls = [for (final L in objs(u['leases'])) {
        'tenant': str(L['tenant']), 'phone': str(L['phone']), 'rent': n0(L['rent']), 'start': str(L['start']), 'end': iso(Engine.lend(L)), 'exit': str(L['exit']),
        'months': [for (var i = 0; i < Engine.months(L); i++) {'n': i + 1, 'due': iso(Engine.payD(L, i)), 'amount': Engine.la(L, i), 'paid': Engine.rcv(L).contains(i)}],
        'raw': _slim(L),
      }];
      return {'company_contract_of_osama': {'company': str(u['company']), 'start': str(u['start']), 'months': n0(u['cm']), 'end': str(u['start']).isEmpty ? '' : iso(addM(pd(u['start']), n0(u['cm'])))}, 'unit': _slim({for (final e in u.entries) if (e.key != 'leases') e.key: e.value}), 'client_leases_tenants': ls};
    }
    if (name == 'search_expenses') {
      final fr = str(a['from']), to = str(a['to']), t = _nz(str(a['text']));
      final L = Engine(S, WS: ws).SE().where((x) => (fr.isEmpty || str(x['d']).compareTo(fr) >= 0) && (to.isEmpty || str(x['d']).compareTo(to) <= 0) && (t.isEmpty || _nz('${x['w']} ${x['n'] ?? ''}').contains(t))).toList()..sort((p, q) => str(q['d']).compareTo(str(p['d'])));
      return {'count': L.length, 'total': L.fold<double>(0, (s, x) => s + n0(x['a'])), 'items': [for (final x in L.take(60)) {'d': str(x['d']), 'what': str(x['w']), 'amount': n0(x['a'])}]};
    }
    if (name == 'search_car') {
      final fr = str(a['from']), to = str(a['to']), k = str(a['kind']);
      final L = objs(S['car']).where((x) => (fr.isEmpty || str(x['d']).compareTo(fr) >= 0) && (to.isEmpty || str(x['d']).compareTo(to) <= 0) && (k.isEmpty || str(x['k']) == k)).toList()..sort((p, q) => str(q['d']).compareTo(str(p['d'])));
      final by = <String, double>{}; for (final x in L) { final kn = carKinds[str(x['k'])] ?? 'تانية'; by[kn] = (by[kn] ?? 0) + n0(x['a']); }
      final tot = L.fold<double>(0, (s, x) => s + n0(x['a']));
      return {'section': 'مصاريف السيارة (منفصلة عن حسابات الشغل، بالنص بين أسامه وحكيم)', 'count': L.length, 'total': tot, 'each_share_half': tot / 2, 'by_kind': by, 'items': [for (final x in L.take(80)) {'d': str(x['d']), 'kind': carKinds[str(x['k'])] ?? str(x['k']), 'amount': n0(x['a']), 'note': str(x['n'])}]};
    }
    if (name == 'search_data') {
      final fr = str(a['from']), to = str(a['to']); final words = _nz(str(a['text'])).split(' ').where((w) => w.isNotEmpty).toList();
      bool hit(Obj x, String d) {
        if (d.isNotEmpty && ((fr.isNotEmpty && d.compareTo(fr) < 0) || (to.isNotEmpty && d.compareTo(to) > 0))) return false;
        if ((fr.isNotEmpty || to.isNotEmpty) && d.isEmpty) return false;
        if (words.isEmpty) return true; final t = _nz(jsonEncode(_slim(x))); return words.every(t.contains);
      }
      final out = <String, dynamic>{};
      void sec(String name, Iterable<Obj> L, [String Function(Obj)? dOf]) {
        final m = [for (final x in L) if (hit(x, dOf == null ? str(x['d']) : dOf(x))) x];
        if (m.isEmpty) return;
        final sum = m.fold<double>(0, (s, x) => s + n0(x['a']));
        out[name] = {'count': m.length, if (sum != 0) 'sum_of_a': sum, 'items': [for (final x in m.take(25)) _slim(x)]};
      }
      final e = Engine(S, WS: ws);
      sec('الاستديوهات (عقد أسامه مع الشركة)', e.SU().map((u) => {for (final kv in u.entries) if (kv.key != 'leases') kv.key: kv.value}), (u) => str(u['start']));
      sec('عقود العملاء (المستأجرين)', [for (final u in e.SU()) for (final L in objs(u['leases'])) {'unit': str(u['name']), ...L}], (L) => str(L['start']));
      sec('مصاريف الشغل', e.SE());
      sec('مصاريف السيارة', objs(S['car']).map((x) => {...x, 'kind': carKinds[str(x['k'])] ?? str(x['k'])}));
      sec('دفعات عليّ (ديون)', objs(S['debts']));
      sec('مستحقات ليّ', objs(S['recv']));
      sec('التأمينات', objs(S['dep']));
      sec('حركات الكاش (سحب/إيداع)', objs(S['adj']));
      sec('فلوس الشراكة', objs(S['gp']));
      sec('تذكيراتي', objs(S['rem']).where(Rem.mine));
      sec('العقود المحفوظة', objs(S['ctArc']).map((x) => obj(x['f']) ?? x), (x) => str(x['st']));
      sec('سجل التعديلات', objs(S['hist']).take(400).map((h) => {'d': iso(DateTime.fromMillisecondsSinceEpoch(n0(h['t']).toInt())), 'what': str(h['d']), 'by': str(h['by'])}));
      return out.isEmpty ? {'result': 'مفيش أي حاجة مطابقة في كل أقسام البرنامج'} : out;
    }
    return {'error': 'unknown'};
  }
  static const carKinds = {'fuel': 'بنزين', 'srv': 'صيانة', 'wash': 'غسيل', 'salik': 'سالك', 'park': 'باركنج', 'fine': 'مخالفات', 'ins': 'تأمين وتسجيل', 'oth': 'تانية'};

  static String _short(String m) => m.replaceFirst('gemini-', '');

  /// سؤال/طلب → رد + حاجات مستنية موافقتك
  static Future<AgentOut> run(String q, List<Map<String, String>> hist, String ws) async {
    final k = Ai.key();
    if (k.isEmpty) return AgentOut('⚠️ مفتاح Gemini المجاني مش موجود على الجهاز ده. قول لـ Claude ينقله لبنيان الجديد.', [], []);
    final contents = <Map<String, dynamic>>[for (final h in hist.where((h) => (h['t'] ?? '').isNotEmpty).toList().reversed.take(20).toList().reversed) {'role': h['r'] == 'u' ? 'user' : 'model', 'parts': [{'text': h['t']}]}, {'role': 'user', 'parts': [{'text': q}]}];
    final sys = _sys(ws);
    final ms = await Ai.models(); // ⚡ Flash الأول (أسرع بكتير من Pro)
    final text = StringBuffer(); final acts = <AgentAct>[]; final wa = <Map<String, String>>[];
    var mi = 0, tries = 0; final errs = <String>[];
    // لحد 5 لفّات: يقرا التفاصيل اللي محتاجها (lookup) وبعدين يجاوب/يجهّز التنفيذ
    for (var round = 0; round < 5 && mi < ms.length;) {
      final m = ms[mi];
      final gc = <String, dynamic>{'temperature': 0.35, if (RegExp(r'gemini-(2\.5|[3-9])|latest').hasMatch(m) && !m.contains('pro')) 'thinkingConfig': {'thinkingBudget': m.contains('lite') ? 512 : 2048}};
      final body = jsonEncode({'systemInstruction': {'parts': [{'text': sys}]}, 'contents': contents, 'tools': [{'functionDeclarations': _tools}], 'generationConfig': gc});
      try {
        final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'}, body: body).timeout(const Duration(seconds: 60));
        if (r.statusCode != 200) {
          errs.add('${_short(m)}: ${r.statusCode}');
          // 503/500 = جوجل عليها ضغط لحظي، 429 = حد الدقيقة: نستنى شوية ونجرب نفس الموديل مرة كمان قبل ما ننقل للي بعده
          if ((r.statusCode == 503 || r.statusCode == 500 || r.statusCode == 429) && tries < 1) { tries++; await Future.delayed(Duration(milliseconds: r.statusCode == 429 ? 2500 : 1500)); continue; }
          tries = 0; mi++; continue;
        }
        final o = jsonDecode(utf8.decode(r.bodyBytes));
        final content = (o['candidates'] as List?)?.firstOrNull?['content'];
        final parts = ((content is Map ? content['parts'] : null) as List?) ?? [];
        final looks = <Map<String, dynamic>>[];
        for (final p in parts) {
          if (p is! Map) continue;
          if (p['text'] != null && p['thought'] != true) text.write(str(p['text']));
          final fc = p['functionCall'];
          if (fc is Map) {
            final name = str(fc['name']); final args = (fc['args'] is Map) ? Map<String, dynamic>.from(fc['args']) : <String, dynamic>{};
            if (_look.contains(name)) { looks.add({'functionResponse': {'name': name, 'response': _lookup(name, args, ws)}}); continue; }
            if (name == 'whatsapp_message') { wa.add({'text': str(args['text']), 'phone': str(args['phone']), 'to': str(args['to'])}); continue; }
            acts.add(_make(name, args, ws));
          }
        }
        if (looks.isNotEmpty) { contents.add({'role': 'model', 'parts': parts}); contents.add({'role': 'user', 'parts': looks}); round++; continue; }
        final t = text.toString().trim();
        if (t.isEmpty && acts.isEmpty && wa.isEmpty) { errs.add('${_short(m)}: رد فاضي'); tries = 0; mi++; continue; }
        return AgentOut(t, acts, wa);
      } catch (e) { errs.add('${_short(m)}: ${e is TimeoutException ? 'مهلة' : 'نت'}'); tries = 0; mi++; }
    }
    final t = text.toString().trim();
    if (t.isNotEmpty || acts.isNotEmpty || wa.isNotEmpty) return AgentOut(t, acts, wa);
    return AgentOut(Ai.why(errs), [], []);
  }

  /// بيحوّل طلب النموذج لحاجة واضحة تتعرض عليك قبل التنفيذ
  static AgentAct _make(String name, Map<String, dynamic> a, String ws) {
    AgentAct bad(String why) => AgentAct(name, a, why, null, err: why);
    switch (name) {
      case 'remember':
        final t = str(a['note']); if (t.isEmpty) return bad('مفيش حاجة أحفظها');
        return AgentAct(name, a, '🧠 أحفظ: «$t»', () async { await learn(t); return 'اتحفظت'; });
      case 'add_car_expense':
        final amt = n0(a['amount']); if (amt <= 0) return bad('المبلغ مش واضح');
        final kk = carKinds.containsKey(str(a['kind'])) ? str(a['kind']) : 'oth'; final d = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(str(a['date'])) ? str(a['date']) : Act.td();
        return AgentAct(name, a, '🚗 مصروف عربية: ${carKinds[kk]} — ${_f(amt)} درهم • ${Ct.dm(d)}${str(a['note']).isEmpty ? '' : ' • ${str(a['note'])}'}', () async {
          final l = objs(S['car']).toList(); l.add({'id': Store.uid(), 'd': d, 'a': amt, 'k': kk, 'n': str(a['note']), 't': DateTime.now().millisecondsSinceEpoch}); S['car'] = l;
          await Store.I.save(log: '🚗 ${carKinds[kk]} ${_f(amt)} (المساعد الشخصي)'); return 'اتسجل في مصاريف السيارة';
        });
      case 'add_expense':
        final amt = n0(a['amount']); if (amt <= 0) return bad('المبلغ مش واضح');
        final u = str(a['unit']).isEmpty ? null : _unit(str(a['unit'])); final d = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(str(a['date'])) ? str(a['date']) : Act.td();
        return AgentAct(name, a, '🧾 مصروف: ${str(a['what'])} — ${_f(amt)} درهم • ${Ct.dm(d)}${u != null ? ' • ${str(u['name'])}' : ''}', () async { await Act.addExp(w: str(a['what']), a: amt.toDouble(), d: d, unitId: u == null ? '' : str(u['id']), ws: ws); return 'اتسجل'; });
      case 'add_reminder':
        final d = str(a['date']); if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) return bad('التاريخ مش واضح');
        final tm = RegExp(r'^\d{1,2}:\d{2}$').hasMatch(str(a['time'])) ? str(a['time']) : '09:00'; final rp = ['once', 'daily', 'weekly', 'monthly'].contains(str(a['repeat'])) ? str(a['repeat']) : 'once';
        const rl = {'once': 'مرة واحدة', 'daily': 'كل يوم', 'weekly': 'كل أسبوع', 'monthly': 'كل شهر'};
        return AgentAct(name, a, '⏰ تذكير: ${str(a['text'])} • ${Ct.dm(d)} $tm • ${rl[rp]}', () async {
          final L = (S['rem'] is List) ? S['rem'] as List : (S['rem'] = <dynamic>[]);
          L.add({'id': Act.uid(), 'on': true, 'by': Rem.me, 't': str(a['text']), 'n': str(a['note']), 'd': d, 'tm': tm, 'rp': const {'daily': 'day', 'weekly': 'week', 'monthly': 'month'}[rp] ?? rp, 'last': 0});
          await Store.I.save(log: '⏰ تذكير جديد (المساعد الشخصي): ${str(a['text'])}'); Rem.schedule();
          return 'اتعمل';
        });
      case 'rent_received':
        final u = _unit(str(a['unit']).isEmpty ? str(a['tenant']) : str(a['unit'])); if (u == null) return bad('ملقيتش الاستديو «${str(a['unit'])}»');
        final k = _lease(u, str(a['tenant'])); if (k < 0) return bad('ملقيتش المستأجر في ${str(u['name'])}');
        final L = objs(u['leases'])[k]; final got = Engine.rcv(L).toSet(); final cnt = n0(a['count']).round().clamp(1, 24);
        final ix = <int>[];
        if (RegExp(r'^\d{4}-\d{2}').hasMatch(str(a['month_date']))) { final ym = str(a['month_date']).substring(0, 7); for (var i = 0; i < Engine.months(L); i++) { if (iso(Engine.payD(L, i)).startsWith(ym) && !got.contains(i)) { ix.add(i); break; } } }
        for (var i = 0; i < Engine.months(L) && ix.length < cnt; i++) { if (!got.contains(i) && !ix.contains(i)) ix.add(i); }
        if (ix.isEmpty) return bad('${str(L['tenant'])} دافع كل الشهور');
        final tot = ix.fold<double>(0, (s, i) => s + Engine.la(L, i));
        return AgentAct(name, a, '✅ استلام إيجار من ${str(L['tenant'])} — ${str(u['name'])}: ${ix.map((i) => 'دفعة ${i + 1} (${Ct.dm(iso(Engine.payD(L, i)))})').join('، ')} = ${_f(tot)} درهم', () async { for (final i in ix) { await Act.rentPaid(u, k, i); } return 'اتسجل'; });
      case 'company_installment_paid':
        final u = _unit(str(a['unit'])); if (u == null) return bad('ملقيتش الاستديو «${str(a['unit'])}»');
        final ins = objs(u['inst']); var k = -1;
        if (RegExp(r'^\d{4}-\d{2}').hasMatch(str(a['date']))) { for (var i = 0; i < ins.length; i++) { if (!truthy(ins[i]['p']) && str(ins[i]['d']).startsWith(str(a['date']).substring(0, 7))) { k = i; break; } } }
        if (k < 0) { for (var i = 0; i < ins.length; i++) { if (!truthy(ins[i]['p'])) { k = i; break; } } }
        if (k < 0) return bad('كل دفعات الشركة لـ ${str(u['name'])} مدفوعة');
        final src = {'cash': 'cash', 'gp': 'gp', 'out': ''}[str(a['source'])] ?? 'cash';
        const sl = {'cash': 'من الرصيد', 'gp': 'من فلوس الشراكة', '': 'من بره البرنامج'};
        return AgentAct(name, a, '💳 دفعة شركة ${str(u['company'])} — ${str(u['name'])}: ${_f(n0(ins[k]['a']))} درهم (${Ct.dm(str(ins[k]['d']))}) • ${sl[src]}', () async { await Act.instPay(u, k, src); return 'اتسجلت'; });
      case 'tenant_left':
        final u = _unit(str(a['unit']).isEmpty ? str(a['tenant']) : str(a['unit'])); if (u == null) return bad('ملقيتش الاستديو');
        final k = _lease(u, str(a['tenant'])); if (k < 0) return bad('ملقيتش المستأجر');
        final d = str(a['exit_date']); if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) return bad('تاريخ الخروج مش واضح');
        final pen = n0(a['penalty']).toDouble(); final L = objs(u['leases'])[k];
        return AgentAct(name, a, '🚪 ${str(L['tenant'])} خرج من ${str(u['name'])} يوم ${Ct.dm(d)}${pen > 0 ? ' • غرامة ${_f(pen)}${a['penalty_paid'] == true ? ' (مدفوعة)' : ''}' : ''}', () async { await Act.stopLease(u, k, d, pen, a['penalty_paid'] == true); return 'اتسجل'; });
      case 'prepare_contract':
        final u = _unit(str(a['unit']).isEmpty ? str(a['tenant']) : str(a['unit'])); if (u == null) return bad('ملقيتش الاستديو');
        final k = _lease(u, str(a['tenant'])); if (k < 0) return bad('ملقيتش المستأجر');
        final L = objs(u['leases'])[k];
        return AgentAct(name, a, '📝 أجهّز عقد ${str(L['tenant'])} — ${str(u['name'])} وأفتح صفحة العقد', () async { Ct.fill(S, u, L); Ct.ct(S)['html'] = ''; await Store.I.save(log: '📝 عقد ${str(L['tenant'])} (المساعد الشخصي)'); return 'open_contract'; });
    }
    return bad('حاجة مش معروفة: $name');
  }
}
