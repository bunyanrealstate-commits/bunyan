import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/js.dart';
import 'theme.dart';
import 'shell.dart';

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

  /* ⚡ الإجابة السريعة: «أقدر أفتح استديو جديد النهارده؟» */
  late final Map<String, dynamic> qo = Store.I.S['qo'] is Map<String, dynamic> ? Store.I.S['qo'] as Map<String, dynamic> : (Store.I.S['qo'] = <String, dynamic>{});
  late final Map<String, TextEditingController> qc = {for (final k in Engine.qoDef.keys) k: TextEditingController(text: '${n0(qo[k]) > 0 ? qo[k] : Engine.qoDef[k]}')};
  bool qAll = false;
  static String dm(DateTime d) { const ms = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر']; return '${d.day} ${ms[d.month - 1]}'; }
  List<Widget> _quick(Engine e) {
    final q = e.quickOpen(); final ok = q['ok'] == true, okMy = q['okMy'] == true;
    final col = ok ? kGreen : (okMy ? const Color(0xFFB7791F) : kRed);
    final res = q['res'] as double, cash = q['cash'] as double, c = q['c'] as double, r = q['r'] as double, after = q['after'] as double;
    final days = (q['days'] as List).cast<Map<String, dynamic>>(); final mnD = q['minD'] as DateTime?;
    Widget line(String l, double v, {bool bold = false, Color? cl, String sign = ''}) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
      Expanded(child: Text(l, style: TextStyle(fontSize: bold ? 15 : 14, fontWeight: bold ? FontWeight.w900 : FontWeight.w600))),
      ptxt('$sign${moneyRaw(v.abs())}', style: TextStyle(fontSize: bold ? 17 : 15, fontWeight: FontWeight.w900, color: cl ?? kInk)),
    ]));
    Widget fld(String k, String l) => Padding(padding: const EdgeInsets.only(bottom: 8), child: TextField(controller: qc[k], keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l, border: const OutlineInputBorder(), isDense: true),
      onChanged: (v) { qo[k] = double.tryParse(v)?.round() ?? 0; setState(() {}); }));
    final shown = qAll ? days : days.take(8).toList();
    return [
      // ① الإجابة
      Card(color: col.withOpacity(.09), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(ok ? '✅ أيوه، تقدر تفتح استديو النهارده' : okMy ? '✅ تقدر تفتح النهارده — بفلوس من جيبك' : '❌ لأ، مش النهارده', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: col)),
        const SizedBox(height: 10),
        if (ok) Text('من غير ما تحط حاجة من جيبك. وأقل رصيد هتوصله في الـ ${q['h']} شهور الجايين: ${money(q['min'] as double)}${mnD != null ? ' (${dm(mnD)})' : ''}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.5))
        else if (okMy) Text('💰 هتحط حوالي ${money(q['need'] as double)} من جيبك${q['neg'] != null ? ' يوم ${dm(q['neg'] as DateTime)}' : ''} (أول يوم الرصيد يقع فيه)، ودا جوه اللي قلت تقدر تحطه (${money(q['my'] as double)}).', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.6))
        else ...[
          Text((q['my'] as double) > 0 ? '💰 العجز ${money(q['need'] as double)} — حتى بعد ${money(q['my'] as double)} من جيبك ناقصك ${money(q['left'] as double)}' : '💰 ناقصك ${money(q['need'] as double)} علشان تفتح النهارده', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, height: 1.5)),
          const SizedBox(height: 4),
          Text(q['wait'] != null ? '📅 أو من غير فلوس زيادة: تقدر تفتح يوم ${dm(q['wait'] as DateTime)}' : '📅 ومن غير فلوس زيادة مش هتقدر خلال السنة الجاية', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.5)),
        ],
      ]))),
      // ② الحسبة ببساطة
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('🧮 الحسبة يوم الفتح', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 6),
        line('معاك دلوقتي', cash),
        line('فتح الاستديو (دفعة الشركة الأولى + العفش)', c, cl: kRed, sign: '− '),
        line('أول إيجار (بيتدفع مقدم)', r, cl: kGreen, sign: '+ '),
        const Divider(height: 14),
        line('يفضل معاك', after, bold: true, cl: after < res ? kRed : kGreen, sign: after < 0 ? '− ' : ''),
        if (!ok) Padding(padding: const EdgeInsets.only(top: 6), child: Text(after < res ? 'الرصيد بيقع تحت الصفر من أول يوم.' : 'يوم الفتح تمام، بس الرصيد بيقع تحت الصفر يوم ${mnD != null ? dm(mnD) : ''} — شوف الحركات تحت.', style: const TextStyle(fontSize: 13, color: kMuted, fontWeight: FontWeight.w600))),
      ]))),
      // ③ الحركات يوم بيوم
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('📅 الرصيد يوم بيوم لو فتحت النهارده (${q['h']} شهور لقدام)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const Text('الأخضر داخل • الأحمر خارج • الرقم الكبير = الرصيد آخر اليوم', style: TextStyle(fontSize: 12, color: kMuted)),
        const SizedBox(height: 8),
        for (final dy in shown) Builder(builder: (_) {
          final b = dy['b'] as double; final low = mnD != null && iso(dy['d'] as DateTime) == iso(mnD); final neg = b < res;
          return Container(
            margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: neg ? const Color(0xFFFDECEC) : const Color(0xFFF6F8FA), borderRadius: BorderRadius.circular(12), border: Border.all(color: low ? kRed : (neg ? const Color(0xFFF3C2C2) : const Color(0xFFE6EAEF)), width: low ? 1.6 : 1)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(dm(dy['d'] as DateTime), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                if (low) const Text('   ⬇️ أقل رصيد', style: TextStyle(color: kRed, fontWeight: FontWeight.w900, fontSize: 12.5)),
                const Spacer(),
                ptxt(moneyRaw(b), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: neg ? kRed : kInk)),
              ]),
              const SizedBox(height: 4),
              for (final it in (dy['it'] as List).cast<Map>()) Row(children: [
                Expanded(child: Text(str(it['l']), style: TextStyle(fontSize: 13, color: const Color(0xFF4A5060), fontWeight: it['new'] == true ? FontWeight.w800 : FontWeight.w500))),
                ptxt('${(it['a'] as double) >= 0 ? '+' : '−'}${moneyRaw((it['a'] as double).abs())}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: (it['a'] as double) >= 0 ? kGreen : kRed)),
              ]),
            ]),
          );
        }),
        if (days.length > 8) TextButton(onPressed: () => setState(() => qAll = !qAll), child: Text(qAll ? 'اعرض أقل' : 'اعرض السنة كلها (${days.length} يوم فيهم حركة)')),
      ]))),
      // ④ الأرقام
      Card(child: ExpansionTile(
        title: const Text('⚙️ الأرقام اللي بحسب عليها', style: TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('تكلفة ${money(c)} • إيجار ${money(r)} • الشركة ${money(q['ct'] as double)} على ${q['n']} دفعات • ${q['h']} شهور لقدام • من جيبك لحد ${money(q['my'] as double)}', style: const TextStyle(fontSize: 12)),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          fld('c', 'تكلفة فتح الاستديو (دفعة الشركة الأولى + العفش)'),
          fld('r', 'الإيجار الشهري من المستأجر'),
          fld('ct', 'إيجار الشركة في السنة'),
          fld('f1', 'دفعة الشركة الأولى (من ضمن التكلفة)'),
          fld('n', 'عدد دفعات الشركة في السنة'),
          fld('h', 'يبص لقدام كام شهر'),
          fld('my', 'أقدر أحط من جيبي لحد (لو حصل عجز)'),
          const Text('• الزبون اللي عقده بيخلص بيتحسب كأن زبون جديد دخل مكانه على طول بنفس السعر.\n• الاستديو الفاضي بيتحسب كأنه اتأجر من النهارده بنفس سعره.\n• عقد الشركة اللي بيخلص بيتحسب إنه اتجدد بنفس الدفعات ونفس مواعيدها، وبتتخصم في ميعادها.\n• الحساب على رصيد المجموعة اللي فاتحها، ومع كل الأقساط والإيجارات المسجلة في الشهور اللي انت محددها.', style: TextStyle(fontSize: 12, color: kMuted, height: 1.6)),
        ],
      )),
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
