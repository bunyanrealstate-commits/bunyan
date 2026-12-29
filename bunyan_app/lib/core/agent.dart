import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'ai.dart';
import 'actions.dart';
import 'contract.dart';
import 'edit.dart';
import 'engine.dart';
import 'gem.dart';
import 'js.dart';
import 'lease.dart';
import 'moves.dart';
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
    {'name': 'money_moves', 'description': 'كشف الحركات الحقيقي: كل فلوس دخلت أو خرجت من الرصيد باليوم اللي حصلت فيه فعلاً (إيجارات مقبوضة، دفعات شركات، فرش، مصاريف، سحوبات، تأمين كاش، نت) والمجاميع. استخدمها لأي سؤال عن: حركات، دخل كام، قبضت كام، مين دفع، صرفت كام، الرصيد نقص/زاد ليه.', 'parameters': {'type': 'OBJECT', 'properties': {'from': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'to': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'group': {'type': 'STRING', 'description': 'اسم المجموعة (فاضي = كل المجموعات)'}, 'text': {'type': 'STRING', 'description': 'مستأجر أو استديو أو نوع (اختياري)'}, 'direction': {'type': 'STRING', 'description': 'in دخل / out خرج (اختياري)'}}}},
    {'name': 'rent_cancel', 'description': 'الغي استلام إيجار اتسجل غلط (بيتشال من الرصيد).', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING'}, 'tenant': {'type': 'STRING'}, 'month_date': {'type': 'STRING', 'description': 'YYYY-MM-DD ميعاد الدفعة (اختياري: آخر دفعة متسجلة)'}}, 'required': ['unit']}},
    {'name': 'change_rent_day', 'description': 'غيّر يوم دفع الإيجار الشهري لمستأجر (الدفعات اللي لسه ما اتقبضتش بس، والشيكات بتفضل بتواريخها).', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING'}, 'tenant': {'type': 'STRING'}, 'day': {'type': 'INTEGER', 'description': '1 لـ 31'}}, 'required': ['unit', 'day']}},
    {'name': 'add_tenant', 'description': 'سجّل مستأجر جديد (عقد عميل) في استديو. لازم يكون دفع أول شهر. لو ناقص اسم أو تاريخ أو إيجار أو مدة اسأل عنه الأول.', 'parameters': {'type': 'OBJECT', 'properties': {'unit': {'type': 'STRING'}, 'tenant': {'type': 'STRING'}, 'phone': {'type': 'STRING'}, 'start': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'months': {'type': 'NUMBER'}, 'rent': {'type': 'NUMBER'}, 'day': {'type': 'INTEGER', 'description': 'يوم الدفع الشهري (اختياري)'}, 'cheques': {'type': 'BOOLEAN', 'description': 'باقي الشهور بشيكات'}, 'deposit_type': {'type': 'STRING', 'description': 'cash / chq / فاضي = مفيش تأمين'}, 'deposit_amount': {'type': 'NUMBER'}}, 'required': ['unit', 'tenant', 'start', 'months', 'rent']}},
    {'name': 'withdraw', 'description': 'سجّل سحب فلوس من رصيد مجموعة (لأسامه أو لشريك).', 'parameters': {'type': 'OBJECT', 'properties': {'group': {'type': 'STRING'}, 'who': {'type': 'STRING', 'description': 'me = أسامه، أو اسم الشريك'}, 'amount': {'type': 'NUMBER'}, 'date': {'type': 'STRING', 'description': 'YYYY-MM-DD'}, 'note': {'type': 'STRING'}}, 'required': ['group', 'who', 'amount']}},
    {'name': 'undo_last', 'description': 'الغي آخر تعديل حصل في البرنامج.', 'parameters': {'type': 'OBJECT', 'properties': {'reason': {'type': 'STRING'}}}},
    {'name': 'edit_data', 'description': 'عدّل أي معلومة تانية متسجلة ملهاش أداة مخصوصة (إيجار، موبايل، تاريخ، مبلغ دفعة، فرش، نت، تأمين، مصروف، تذكير…) أو امسح بند. لازم الأول تجيب الـ id والقيمة الحالية بـ lookup_unit أو search_data. المسار بالـ id: units/<id>/rent… أمثلة: units/U/leases/L/rent ، units/U/leases/L/sch/1/d (الدفعة التانية) ، units/U/leases/L/chq/0/d ، units/U/inst/2/a ، units/U/furn ، exp/<id>/a ، dep/<id>/a ، rem/<id>/tm ، car/<id>/a. لو غيرت الإيجار غيّر كمان مبلغ كل دفعة sch لسه ما اتقبضتش.', 'parameters': {'type': 'OBJECT', 'properties': {'changes': {'type': 'ARRAY', 'items': {'type': 'OBJECT', 'properties': {'op': {'type': 'STRING', 'description': 'set أو delete'}, 'path': {'type': 'STRING'}, 'value': {'type': 'STRING', 'description': 'القيمة الجديدة'}}, 'required': ['op', 'path']}}}, 'required': ['changes']}},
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
- أي سؤال عن حركات أو فلوس دخلت/خرجت/اتقبضت في فترة: money_moves دايماً، واذكر كل الحركات اللي رجعت ومجموعها. ماتستنتجش الحركات من بداية العقود.
- أسئلة قصيرة زي «حركات يومين» وبعدها «أسبوع» = نفس السؤال بفترة جديدة.
- قبل ما تعرض تسجّل حاجة اتأكد إنها مش متسجلة. إيجار ظاهر في الحركات أو paid = متسجل خلاص، ماتعرضش تسجله تاني.
- ماتقولش «سجلت» أو «عدّلت» أو «اتعمل» أبداً: إنت بتجهّز التعديل بالأداة وأسامه بيوافق، فقول «جهزتلك… وافق عليه». من غير أداة يبقى مفيش تعديل حصل.
- عندك صلاحية تعدّل أي حاجة بموافقته: الأداة المخصوصة الأول، ولو مفيش استخدم edit_data. ماتقولش «مقدرش» ولا تبعته يعملها بإيده غير لو الأداة رفضت، وساعتها قول السبب.
- الشيك مش كاش ومش داخل الرصيد. دفعة الشركة المدفوعة «من بره» مش مخصومة من الرصيد.
- الأسماء: «حكيم» (مش عبد الحكيم).
${m.isEmpty ? '' : '\nقواعد وتصحيحات أسامه (لازم تمشي عليها):\n$m\n'}${_gemPart()}
الأرقام دلوقتي:
${Ai.context(ws)}
${Moves.brief(S)}''';
  }

  /* ───── أدوات القراية (بتشتغل لوحدها من غير موافقة لأنها مابتغيرش حاجة) ───── */
  static const _look = {'lookup_unit', 'search_expenses', 'search_car', 'search_data', 'money_moves'};
  static dynamic _slim(dynamic v) => v is Map ? {for (final e in v.entries) if (!(e.value is String && (e.value as String).length > 400)) '${e.key}': _slim(e.value)} : v is List ? [for (final x in v.take(80)) _slim(x)] : v;
  static Map<String, dynamic> _lookup(String name, Map<String, dynamic> a, String ws) {
    if (name == 'lookup_unit') {
      final u = _unit(str(a['unit'])); if (u == null) return {'error': 'ملقيتش استديو أو مستأجر بالاسم ده', 'units': [for (final x in Engine(S, WS: ws).SU()) str(x['name'])]};
      final ls = [for (final L in objs(u['leases'])) {
        'tenant': str(L['tenant']), 'phone': str(L['phone']), 'rent': n0(L['rent']), 'start': str(L['start']), 'end': iso(Engine.lend(L)), 'exit': str(L['exit']),
        'months': [for (var i = 0; i < Engine.months(L); i++) {'n': i + 1, 'due': iso(Engine.payD(L, i)), 'amount': Engine.la(L, i), 'paid': Engine.rcv(L).contains(i), if (n0(idx(L['rat'], i)) > 0) 'received_on': iso(DateTime.fromMillisecondsSinceEpoch(n0(idx(L['rat'], i)).toInt()))}],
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
    if (name == 'money_moves') return Moves.query(S, a, _nz);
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

  /// سؤال/طلب → رد + حاجات مستنية موافقتك
  static Future<AgentOut> run(String q, List<Map<String, String>> hist, String ws) async {
    final k = Ai.key();
    if (k.isEmpty) return AgentOut('⚠️ مفتاح Gemini المجاني مش موجود على الجهاز ده. افتح «المساعد الشخصي» ودوس «حط المفتاح».', [], []);
    final light = Gem.greeting(_nz(q)); // «هلا» مش محتاجة كل أرقام البرنامج
    final contents = <Map<String, dynamic>>[for (final h in hist.where((h) => (h['t'] ?? '').isNotEmpty).toList().reversed.take(light ? 4 : 20).toList().reversed) {'role': h['r'] == 'u' ? 'user' : 'model', 'parts': [{'text': h['t']}]}, {'role': 'user', 'parts': [{'text': q}]}];
    final ms = await Ai.models(); // ⚡ Flash الأول (أسرع بكتير من Pro)
    Future<(int, String)> post(String m, String body) async {
      final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'}, body: body);
      return (r.statusCode, utf8.decode(r.bodyBytes, allowMalformed: true));
    }
    final text = StringBuffer(); final acts = <AgentAct>[]; final wa = <Map<String, String>>[]; final errs = <String>[];
    void add(List parts) { for (final p in parts) { if (p is Map && p['text'] != null && p['thought'] != true) text.write(str(p['text'])); } }
    if (light) {
      final r = await Gem.race(Gem.order(ms, light: true), {
        'systemInstruction': {'parts': [{'text': 'إنت المساعد الشخصي في برنامج بنيان (تأجير استديوهات). المستخدم بيسلّم أو بيشكر بس: رد بالعامية المصرية بسطر واحد ودود، واعرض تساعده. ممنوع تقول أي رقم أو معلومة عن الشغل.'}]},
        'contents': contents, 'generationConfig': <String, dynamic>{'temperature': 0.6},
      }, post, errs, light: true, hedge: const Duration(seconds: 2), each: const Duration(seconds: 6), total: const Duration(seconds: 6));
      if (r != null) add(r.parts);
      final t = text.toString().trim();
      return AgentOut(t.isEmpty ? 'أهلاً بيك 👋 أؤمرني، عايز تعرف إيه؟' : t, [], []);
    }
    final sys = _sys(ws); String? last;
    // لحد 5 لفّات: يقرا التفاصيل اللي محتاجها (lookup) وبعدين يجاوب/يجهّز التنفيذ
    for (var round = 0; round < 5; round++) {
      final res = await Gem.race(Gem.order(ms, first: last), {'systemInstruction': {'parts': [{'text': sys}]}, 'contents': contents, 'tools': [{'functionDeclarations': _tools}], 'generationConfig': <String, dynamic>{'temperature': 0.35}}, post, errs);
      if (res == null) break;
      last = res.model; add(res.parts);
      final looks = <Map<String, dynamic>>[];
      for (final p in res.parts) {
        final fc = p is Map ? p['functionCall'] : null;
        if (fc is! Map) continue;
        final name = str(fc['name']); final args = (fc['args'] is Map) ? Map<String, dynamic>.from(fc['args']) : <String, dynamic>{};
        if (_look.contains(name)) { looks.add({'functionResponse': {if (fc['id'] != null) 'id': fc['id'], 'name': name, 'response': _lookup(name, args, ws)}}); continue; }
        if (name == 'whatsapp_message') { wa.add({'text': str(args['text']), 'phone': str(args['phone']), 'to': str(args['to'])}); continue; }
        acts.add(_make(name, args, ws));
      }
      if (looks.isEmpty) break;
      contents.add({'role': 'model', 'parts': res.parts}); contents.add({'role': 'user', 'parts': looks});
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
        final hasM = RegExp(r'^\d{4}-\d{2}').hasMatch(str(a['month_date']));
        if (ix.isEmpty && got.isNotEmpty) {
          final li = got.reduce((x, y) => x > y ? x : y), la = n0(idx(L['rat'], li)).toInt(); final nx = [for (var i = 0; i < Engine.months(L); i++) if (!got.contains(i)) i].firstOrNull;
          final said = hasM && [for (final i in got) iso(Engine.payD(L, i)).substring(0, 7)].contains(str(a['month_date']).substring(0, 7));
          if (said || (!hasM && nx != null && Engine.payD(L, nx).difference(today()).inDays > 10)) return bad('إيجار ${str(L['tenant'])} متسجل خلاص (آخر دفعة ${li + 1}${la > 0 ? ' اتقبضت ${Ct.dm(iso(DateTime.fromMillisecondsSinceEpoch(la)))}' : ''})${nx == null ? '' : ' — الجاي ميعاده ${Ct.dm(iso(Engine.payD(L, nx)))}. لو دفعه بدري قولي الشهر'}');
        }
        for (var i = 0; i < Engine.months(L) && ix.length < cnt; i++) { if (!got.contains(i) && !ix.contains(i)) ix.add(i); }
        if (ix.isEmpty) return bad('${str(L['tenant'])} دافع كل الشهور');
        final tot = ix.fold<double>(0, (s, i) => s + Engine.la(L, i));
        return AgentAct(name, a, '✅ استلام إيجار من ${str(L['tenant'])} — ${str(u['name'])}: ${ix.map((i) => 'دفعة ${i + 1} (${Ct.dm(iso(Engine.payD(L, i)))})').join('، ')} = ${_f(tot)} درهم', () async { for (final i in ix) { await Act.rentPaid(u, k, i); } return 'اتسجل'; });
      case 'rent_cancel':
        final u = _unit(str(a['unit']).isEmpty ? str(a['tenant']) : str(a['unit'])); if (u == null) return bad('ملقيتش الاستديو «${str(a['unit'])}»');
        final k = _lease(u, str(a['tenant'])); if (k < 0) return bad('ملقيتش المستأجر'); final L = objs(u['leases'])[k]; final got = Engine.rcv(L); if (got.isEmpty) return bad('مفيش إيجار متسجل لـ ${str(L['tenant'])}');
        final md = str(a['month_date']); final i = md.length >= 7 ? got.where((x) => iso(Engine.payD(L, x)).startsWith(md.substring(0, 7))).firstOrNull : got.reduce((x, y) => x > y ? x : y); if (i == null) return bad('الشهر ده مش متسجل إنه اتقبض');
        return AgentAct(name, a, '↩️ إلغاء استلام دفعة ${i + 1} من ${str(L['tenant'])} — ${str(u['name'])}: ${_f(Engine.rv(L, i))} درهم${n0(idx(L['rat'], i)) > 0 ? ' (هتتشال من الرصيد)' : ''}', () async { await Act.rentUnpaid(u, k, i); return 'اتلغت'; });
      case 'change_rent_day':
        final u = _unit(str(a['unit']).isEmpty ? str(a['tenant']) : str(a['unit'])); if (u == null) return bad('ملقيتش الاستديو «${str(a['unit'])}»');
        final k = _lease(u, str(a['tenant'])); if (k < 0) return bad('ملقيتش المستأجر'); final L = objs(u['leases'])[k]; final day = n0(a['day']).round(); if (day < 1 || day > 31) return bad('اليوم لازم من 1 لـ 31');
        if (!Engine.hasSch(L)) return bad('العقد ده من غير جدول دفعات — عدّله من صفحته'); final got = Engine.rcv(L);
        final nw = <int, String>{for (var i = 1; i < Engine.sch(L).length; i++) if (!got.contains(i)) i: Moves.moveDay(str(Engine.sch(L)[i]['d']), day)}; if (nw.isEmpty) return bad('مفيش دفعات جاية لـ ${str(L['tenant'])}');
        return AgentAct(name, a, '📅 يوم دفع ${str(L['tenant'])} يبقى $day في الشهر: ${nw.values.take(6).map(Ct.dm).join('، ')}${nw.length > 6 ? '…' : ''} • الشيكات زي ما هي', () async { final sc = L['sch'] as List; nw.forEach((i, d) => (sc[i] as Map)['d'] = d); L['day'] = day; await Store.I.save(log: '📅 ${str(L['tenant'])} — ${str(u['name'])}: الدفع يوم $day (المساعد الشخصي)'); return 'اتعدل'; });
      case 'add_tenant':
        final u = _unit(str(a['unit'])); if (u == null) return bad('ملقيتش الاستديو «${str(a['unit'])}»');
        final st = str(a['start']); if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(st)) return bad('تاريخ البداية مش واضح'); if (str(a['tenant']).trim().isEmpty) return bad('اسم المستأجر ناقص');
        final cl = objs(u['leases']).where((l) => !truthy(l['exit']) && Engine.lend(l).isAfter(pd(st))).firstOrNull; if (cl != null) return bad('${str(u['name'])} عليه عقد ${str(cl['tenant'])} لحد ${Ct.dm(iso(Engine.lend(cl)))}');
        final f = LeaseForm()..tenant = str(a['tenant'])..phone = str(a['phone'])..start = st..cmo = n0(a['months'])..rent = n0(a['rent'])..day = n0(a['day']) > 0 ? '${n0(a['day']).round()}' : ''..chqOn = a['cheques'] == true..dk = const {'cash': 'cash', 'chq': 'chq'}[str(a['deposit_type'])] ?? ''..da = n0(a['deposit_amount']) > 0 ? n0(a['deposit_amount']) : null;
        if (!(f.rent > 0) || !(f.cmo > 0) || f.cmo > 60) return bad('الإيجار أو المدة مش واضحين');
        final bl = LeaseB.build(start: f.start, cmo: f.cmo, rent: f.rent, day: f.day); f.rows = [for (var i = 0; i < bl.length; i++) LRow(str(bl[i]['d']), bl[i]['a'] as num, first: i == 0)];
        final er = LeaseSave.validate(f, edit: false); if (er != null) return bad(er);
        return AgentAct(name, a, '➕ مستأجر جديد: ${f.tenant} — ${str(u['name'])}\n${_f(f.rent)} × ${str(f.cmo)} شهر من ${Ct.dm(st)}\nالدفعات: ${f.rows.take(8).map((r) => '${Ct.dm(r.d)} ${_f(r.a)}').join('، ')}\nأول دفعة ${_f(f.rows[0].a)} هتدخل الرصيد كاش${f.dk.isEmpty ? '\nمن غير تأمين' : '\nتأمين ${f.dk == 'cash' ? 'كاش' : 'شيك'} ${_f(f.da ?? f.rent)}'}', () async { LeaseSave.save(S, u, null, f, uid: Act.uid, now: Act.now()); await Store.I.save(log: '➕ عقد مستأجر: ${f.tenant} — ${str(u['name'])} (المساعد الشخصي)'); return 'اتسجل'; });
      case 'withdraw':
        final amt = n0(a['amount']).toDouble(); if (amt <= 0) return bad('المبلغ مش واضح'); final gq = _nz(str(a['group'])).replaceFirst('مع ', '');
        final g = objs(S['groups']).where((x) => _nz(str(x['name'])).replaceFirst('مع ', '') == gq).firstOrNull; if (g == null) return bad('أي مجموعة؟ ${objs(S['groups']).map((x) => str(x['name'])).join('، ')}');
        final me = str(a['who']) == 'me' || _nz(str(a['who'])) == 'اسامه'; final who = me ? '__me' : str(a['who']); final nt = str(a['note']); final d = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(str(a['date'])) ? str(a['date']) : Act.td(); final bal = Engine(S, WS: str(g['id'])).cashNow();
        return AgentAct(name, a, '💸 سحب ${_f(amt)} ${me ? 'لأسامه' : 'لـ $who'} من «${str(g['name'])}» • ${Ct.dm(d)}\nالرصيد: ${_f(bal)} ← ${_f(bal - amt)}${amt > bal ? ' ⚠️ أكتر من الرصيد' : ''}', () async {
          final l = S['adj'] is List ? S['adj'] as List : (S['adj'] = <dynamic>[]);
          l.add({'id': Act.uid(), 'at': d == Act.td() ? Act.now() : pd(d).millisecondsSinceEpoch + 12 * 3600000, 'a': -(amt == amt.roundToDouble() ? amt.toInt() : amt), 'k': 'draw', 'p': who, 'g': str(g['id']), 'w': 'سحب ${me ? 'شخصي (أسامه)' : 'لـ $who'}${nt.isEmpty ? '' : ' — $nt'}', 'n': nt});
          await Store.I.save(log: '💸 سحب ${_f(amt)} — ${me ? 'أسامه' : who} (المساعد الشخصي)'); return 'اتسجل';
        });
      case 'undo_last':
        final h = objs(S['hist']).where((x) => x['rev'] != true && !str(x['d']).startsWith('↩ إلغاء')).firstOrNull; if (h == null) return bad('مفيش تعديل أرجع فيه');
        if (!Store.I.canUndo(h)) return bad('آخر تعديل «${str(h['d'])}» مينفعش يترجع لوحده — قولي ترجّع إيه بالظبط');
        return AgentAct(name, a, '↩️ أرجع في آخر تعديل: «${str(h['d'])}»', () async { final x = (S['hist'] as List).whereType<Map>().where((e) => e['id'] == h['id']).firstOrNull; if (x == null || !Store.I.canUndo(x)) throw 'التعديل ده اترجع أو اتغير خلاص'; await Store.I.undo(x); return 'رجع زي ما كان'; });
      case 'edit_data':
        final p = Edit.plan(S, a['changes']); if (p.err != null) return bad(p.err!);
        return AgentAct(name, a, p.lines.join('\n'), () async { final now = Edit.plan(S, p.ch); if (now.err != null) throw 'ما اتنفذش: ${now.err}'; if (now.lines.join() != p.lines.join()) throw 'ما اتنفذش: البيانات اتغيرت بعد ما جهزته، اطلبه تاني'; final l = <String>[]; Edit.apply(S, p.ch, l); await Store.I.save(log: '${l.first}${l.length > 1 ? ' (+${l.length - 1})' : ''} (المساعد الشخصي)'); return 'اتعدل'; });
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
