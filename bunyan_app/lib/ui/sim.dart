import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/js.dart';
import 'theme.dart';
import 'shell.dart';
import 'dash.dart' show qoVerdict, qoMonth;

/// 🧮 المحاكي: أفتح استديو جديد؟ — نفس sim() في القديم
class SimPage extends StatefulWidget {
  const SimPage({super.key});
  @override
  State<SimPage> createState() => _SimState();
}

class _SimState extends State<SimPage> {
  static const F = [['fi', 'الدفعة الأولى للشركة (متوسط 8000)'], ['total', 'إجمالي إيجار الشركة طول العقد'], ['cm', 'مدة العقد (أشهر)'], ['n', 'عدد الدفعات'], ['furn', 'تكلفة الأثاث (متوسط 7000)'], ['salv', 'قيمة الأثاث اللي هتسترده آخر العقد'], ['rent', 'الإيجار الشهري المتوقع'], ['rm', 'أشهر هتتأجر فعلاً'], ['share', 'حصتي % (100 = لوحدك، 50 = مع شريك)'], ['me', 'من أموالي الخاصة (مش بيتخصم من النقدي)']];
  late final Map<String, dynamic> s;
  late final Map<String, TextEditingController> c;

  @override
  void initState() {
    super.initState();
    final S = Store.I.S;
    s = S['sim'] is Map<String, dynamic> ? S['sim'] as Map<String, dynamic> : (S['sim'] = <String, dynamic>{'total': 0, 'cm': 12, 'n': 4, 'furn': 0, 'share': 50, 'rent': 0, 'rm': 12});
    s['salv'] ??= 0; if (!truthy(s['fi'])) { s['fi'] = 8000; if (!truthy(s['furn'])) s['furn'] = 7000; } if (!truthy(s['share'])) s['share'] = 100; s['me'] ??= 0; s['adv'] ??= 1;
    c = {for (final f in F) f[0]: TextEditingController(text: '${s[f[0]] ?? 0}')};
  }

  void _ch(String k, String v) { final d = double.tryParse(v) ?? 0; s[k] = d == d.roundToDouble() ? d.toInt() : d; setState(() {}); }

  @override
  void dispose() { Store.I.save(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final e = Engine(Store.I.S, WS: Ws.I.resolve());
    final r = e.sim(s); final pw = r['pw'] as Map, pb = r['pb'] as Map;
    final f = n0(s['share']) / 100; final up = r['up'] as double, inj = r['inj'] as double, res = r['res'] as double;
    final pay = r['pay'] as int;
    String mn(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: AppBar(title: Text(Tr.t('🧮 أفتح استديو جديد؟'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        ..._quick(e),
        const SizedBox(height: 14),
        Text(Tr.t('🔧 حساب مفصل لاستديو معين'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        const SizedBox(height: 6),
        Card(color: r['has'] != true ? kSand : (r['ok'] == true ? const Color(0xFFE6F4EC) : const Color(0xFFFDECEA)), child: Padding(padding: const EdgeInsets.all(14), child: Text(
          r['has'] != true ? Tr.t('اكتب إجمالي إيجار الشركة والإيجار الشهري المتوقع علشان تشوف النتيجة.')
              : '${r['ok'] == true ? '✅ تقدر تفتحه. الرصيد مش هينزل تحت الاحتياطي حتى مع الدفعات الجاية.' : '⚠️ مش مناسب دلوقتي. الرصيد هينزل ${money(res - (pw['min'] as double))} تحت الاحتياطي في ${mn(pw['minD'] as DateTime)}.'}${r['low'] == true ? ' وربح الاستديو أقل من هدفك.' : ''}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _st(Tr.t('المبلغ المطلوب دلوقتي'), money(up), 'دفعة أولى + أثاث${f < 1 ? ' (حصتك)' : ''}${inj > 0 ? ' • من النقدي ${money(up - inj)} ومن أموالي ${money(inj)}' : ''}'),
          _st(Tr.t('إجمالي ربح الاستديو'), money(r['gain'] as double), Tr.t('آخر العقد'), cv: r['gain'] as double),
          _st(Tr.t('متوسط الربح الشهري'), money(r['mavg'] as double), '', cv: r['mavg'] as double),
          _st(Tr.t('العائد على الاستثمار'), up > 0 ? '${(r['roi'] as double).toStringAsFixed(0)}%' : '—', '', cv: r['roi'] as double),
          _st(Tr.t('استرداد الفلوس'), pay < 0 ? Tr.t('مش هيتسدد') : pay == 0 ? Tr.t('فوراً') : 'بعد $pay شهر', Tr.t('لحد ما الاستديو يرجّع اللي اتصرف'), cv: pay < 0 ? -1 : null),
          _st(Tr.t('أقل رصيد بعد الاستديو'), money(pw['min'] as double), '${mn(pw['minD'] as DateTime)}${pb['min'] != pw['min'] ? ' • من غيره ${money(pb['min'] as double)}' : ''}', cv: (pw['min'] as double) - res),
          _st(Tr.t('أقل إيجار شهري يحقق هدفك'), money(r['mr'] as double), 'هدف الربح ${(r['tp'] as double).round()}%'),
        ]),
        const SizedBox(height: 10),
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(Tr.t('رصيدي: مع الاستديو ومن غيره'), style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          SizedBox(height: 180, child: CustomPaint(size: Size.infinite, painter: _Chart(e.cashNow(), pw['rows'] as List, pb['rows'] as List, res))),
          Text(Tr.t('الخط الأخضر = لو فتحته • الرمادي = من غيره • الأحمر المنقط = الاحتياطي'), style: TextStyle(fontSize: 12, color: kMuted)),
        ]))),
        const SizedBox(height: 6),
        Text(Tr.t('بيانات الاستديو'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        const SizedBox(height: 6),
        for (final x in F) Padding(padding: const EdgeInsets.only(bottom: 8), child: TextField(controller: c[x[0]], keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: x[1], border: const OutlineInputBorder(), isDense: true), onChanged: (v) => _ch(x[0], v))),
      ]),
    ));
  }

  /* ⚡ الإجابة السريعة: تكلفة 13–16 ألف وإيجار 3200–3500 (تتعدل) */
  late final Map<String, dynamic> qo = Store.I.S['qo'] is Map<String, dynamic> ? Store.I.S['qo'] as Map<String, dynamic> : (Store.I.S['qo'] = <String, dynamic>{...Engine.qoDef});
  late final Map<String, TextEditingController> qc = {for (final k in Engine.qoDef.keys) k: TextEditingController(text: '${qo[k] ?? Engine.qoDef[k]}')};
  List<Widget> _quick(Engine e) {
    final q = e.quickOpen(); final ok = q['ok'] == true, mb = q['maybe'] == true;
    final col = ok ? kGreen : (mb ? const Color(0xFFD08A1E) : kRed);
    final w = q['w'] as Map, b = q['b'] as Map; final pww = w['pw'] as Map, pwb = b['pw'] as Map;
    final res = q['res'] as double;
    Widget sc(String t, double cost, double rent, Map r) { final p = r['pw'] as Map; final good = r['ok'] == true; return Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900)),
      Text('${Tr.t('تكلفة')} ${money(cost)} • ${Tr.t('إيجار')} ${money(rent)}', style: const TextStyle(fontSize: 11.5, color: kMuted)),
      const SizedBox(height: 6),
      Text(Tr.t('أقل رصيد هتوصله'), style: const TextStyle(fontSize: 11.5, color: kMuted, fontWeight: FontWeight.bold)),
      Text(money(p['min'] as double), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: good ? kGreen : kRed)),
      Text(qoMonth(p['minD'] as DateTime), style: const TextStyle(fontSize: 11.5, color: kMuted)),
    ])))); }
    Widget fld(String k, String l) => Expanded(child: Padding(padding: const EdgeInsets.all(3), child: TextField(controller: qc[k], keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l, border: const OutlineInputBorder(), isDense: true),
      onChanged: (v) { qo[k] = double.tryParse(v)?.round() ?? 0; setState(() {}); })));
    return [
      Card(color: col.withOpacity(.09), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(Tr.t(qoVerdict(q)), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: col)),
        const SizedBox(height: 6),
        Text(ok ? 'حتى لو الاستديو كلّف ${money(q['c1'] as double)} واتأجر بـ ${money(q['r0'] as double)} بس، رصيدك مش هينزل تحت ${res > 0 ? 'الاحتياطي (${money(res)})' : 'الصفر'} مع كل الأقساط اللي عليك.'
            : mb ? 'لو كلّف ${money(q['c0'] as double)} واتأجر بـ ${money(q['r1'] as double)} يعدّي، بس لو كلّف ${money(q['c1'] as double)} واتأجر بـ ${money(q['r0'] as double)} رصيدك هينزل لـ ${money(pww['min'] as double)} في ${qoMonth(pww['minD'] as DateTime)}.'
            : 'لو فتحته دلوقتي رصيدك هينزل لـ ${money(pww['min'] as double)} في ${qoMonth(pww['minD'] as DateTime)} — حتى في أحسن حالة هينزل لـ ${money(pwb['min'] as double)}.',
          style: const TextStyle(fontSize: 13.5, height: 1.6, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text('${Tr.t('الكاش دلوقتي')}: ${money(q['cash'] as double)}', style: const TextStyle(fontSize: 12.5, color: kMuted, fontWeight: FontWeight.bold)),
        if (!ok) ...[
          const SizedBox(height: 8),
          Text('💰 علشان تفتح دلوقتي محتاج تزوّد حوالي ${money(((q['needW'] as double) / 100).ceil() * 100)} على اللي معاك (أسوأ حالة)${(q['needB'] as double) > 0 ? '، أو ${money(((q['needB'] as double) / 100).ceil() * 100)} في أحسن حالة' : '، وفي أحسن حالة مش محتاج حاجة'}.${q['wait'] != null ? '\nأو من غير فلوس زيادة: استنى لحد ${qoMonth(addM(today(), q['wait'] as int))}.' : ''}',
            style: TextStyle(fontSize: 14, height: 1.6, fontWeight: FontWeight.w900, color: col)),
        ],
      ]))),
      Row(children: [sc('😟 أسوأ حالة', q['c1'] as double, q['r0'] as double, w), sc('😊 أحسن حالة', q['c0'] as double, q['r1'] as double, b)]),
      Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('📋 الحركات بالترتيب لو فتحت النهارده (تكلفة ${money(q['c1'] as double)} • إيجار ${money(q['r0'] as double)})', style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Row(children: [const Expanded(child: Text('الرصيد دلوقتي', style: TextStyle(fontWeight: FontWeight.w800))), Text(money(q['cash'] as double), style: const TextStyle(fontWeight: FontWeight.w900))]),
        const Divider(height: 10),
        for (final x in (q['tl'] as List).cast<Map>()) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 74, child: Text('${(x['d'] as DateTime).day}/${(x['d'] as DateTime).month}', style: const TextStyle(fontSize: 12, color: kMuted, fontWeight: FontWeight.bold))),
          Expanded(child: Text(str(x['l']), style: const TextStyle(fontSize: 12.5))),
          const SizedBox(width: 6),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${(x['a'] as double) >= 0 ? '+' : ''}${money(x['a'] as double)}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: (x['a'] as double) >= 0 ? kGreen : kRed)),
            Text('= ${money(x['b'] as double)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: (x['b'] as double) < res ? kRed : kInk)),
          ]),
        ])),
      ]))),
      Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(Tr.t('الأرقام اللي بحسب عليها'), style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Row(children: [fld('c0', 'تكلفة من'), fld('c1', 'تكلفة لحد')]),
        Row(children: [fld('r0', 'إيجار من'), fld('r1', 'إيجار لحد')]),
        Row(children: [fld('ct', 'إيجار الشركة في السنة'), fld('f1', 'دفعة الشركة الأولى')]),
        const SizedBox(height: 6),
        Text('التكلفة = دفعة الشركة الأولى (${money(q['f1'] as double)}) + العفش. والإيجار بيتدفع مقدم من يوم الفتح.\nالزبون اللي عقده بيخلص بنحسبه كأن زبون جديد دخل مكانه على طول بنفس السعر (لحد آخر عقد الشركة).\nباقي الشركة ${money((q['ct'] as double) - (q['f1'] as double))} على السنة: أسوأ حالة على دفعتين (3 دفعات)، وأحسن حالة على 3 (4 دفعات).\nالحساب على كاش المجموعة اللي انت فاتحها، ومع كل الأقساط والإيجارات الجاية لسنة.',
          style: const TextStyle(fontSize: 12, color: kMuted, height: 1.6)),
      ]))),
    ];
  }

  Widget _st(String l, String v, String sub, {double? cv}) => SizedBox(width: 170, child: Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l, style: const TextStyle(fontSize: 12, color: kMuted, fontWeight: FontWeight.bold)),
        Text(v, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: cv == null ? kInk : sign(cv))),
        if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 11, color: kMuted)),
      ]))));
}

class _Chart extends CustomPainter {
  final double now, res; final List A, B;
  _Chart(this.now, this.A, this.B, this.res);
  @override
  void paint(Canvas c, Size sz) {
    final t0 = today().millisecondsSinceEpoch.toDouble();
    List<Offset> pts(List r) => [Offset(t0, now), for (final x in r) Offset(((x as Map)['d'] as DateTime).millisecondsSinceEpoch.toDouble(), x['end'] as double)];
    final a = pts(A), b = pts(B); final all = [...a, ...b];
    final lo = [0.0, res, ...all.map((p) => p.dy)].reduce((x, y) => x < y ? x : y), hi = [1.0, res, ...all.map((p) => p.dy)].reduce((x, y) => x > y ? x : y);
    final t1 = [t0 + 1, ...all.map((p) => p.dx)].reduce((x, y) => x > y ? x : y);
    if (b.length < 2) b.add(Offset(t1, b[0].dy));
    Offset m(Offset p) => Offset(sz.width * (1 - (p.dx - t0) / (t1 - t0)), sz.height * (1 - (p.dy - lo) / ((hi - lo) == 0 ? 1 : hi - lo))); // RTL: الآن يمين
    Path pa(List<Offset> l) { final p = Path(); for (var i = 0; i < l.length; i++) { final q = m(l[i]); i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy); } return p; }
    final y0 = m(Offset(t0, 0)).dy; c.drawLine(Offset(0, y0), Offset(sz.width, y0), Paint()..color = Colors.grey.shade400);
    if (res > 0) { final yr = m(Offset(t0, res)).dy; for (var x = 0.0; x < sz.width; x += 8) { c.drawLine(Offset(x, yr), Offset(x + 4, yr), Paint()..color = kRed..strokeWidth = 1.2); } }
    c.drawPath(pa(b), Paint()..color = Colors.grey..style = PaintingStyle.stroke..strokeWidth = 2);
    c.drawPath(pa(a), Paint()..color = kGreen..style = PaintingStyle.stroke..strokeWidth = 3);
  }
  @override
  bool shouldRepaint(covariant CustomPainter o) => true;
}
