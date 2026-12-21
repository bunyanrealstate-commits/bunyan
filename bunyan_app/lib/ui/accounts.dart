import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/actions.dart';
import '../core/js.dart';
import 'theme.dart';
import 'dialogs.dart';
import 'shell.dart';
import 'explain.dart';
import 'dash.dart';
import '../core/unit.dart';

/// الحسابات: الرصيد النقدي، التأمينات، قفل الشهور، الدفتر — نفس accTab في القديم
class AccountsPage extends StatefulWidget {
  final bool inTab;
  const AccountsPage({super.key, this.inTab = false});
  @override
  State<AccountsPage> createState() => _AccState();
}

class _AccState extends State<AccountsPage> {
  String q = '';
  static const cl = {'co': '🏢', 'fu': '🛋', 'rn': '💵', 'is': '📶', 'pn': '⚖️', 'ex': '🧾'};

  Map<String, dynamic> get S => Store.I.S;
  String get ws => Ws.I.resolve();

  @override
  Widget build(BuildContext context) {
    final e = Engine(S, WS: ws);
    final lg = e.ledger().where((x) => q.isEmpty || '${x['w']} ${x['u']}'.contains(q)).toList();
    final ids = e.SU().map((u) => u['id']).toSet();
    final deps = objs(S['dep']).where((d) => ws == 'all' || !truthy(d['uid']) || ids.contains(d['uid'])).toList();
    final held = deps.where((d) => str(d['k']) != 'c' && str(d['mode']) != 'chq' && !truthy(d['r'])).fold<double>(0, (s, d) => s + n0(d['a']));
    final cash = e.cashNow();
    final months = <String, double>{};
    for (final x in Engine(S, WS: 'all').ledger()) { final ym = str(x['d']).substring(0, 7); months[ym] = (months[ym] ?? 0) + (x['a'] as double); }
    final locks = lst(S['locks']).map(str).toSet();
    final ymK = months.keys.toList()..sort((a, b) => b.compareTo(a));
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: widget.inTab ? null : AppBar(title: Text(Tr.t('الحسابات'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 40), children: [
        // ───── نفس ترتيب حسابات بنيان القديم ─────
        Builder(builder: (_) { final rp = e.rcvP(), an = e.annW(); final mine = S['pmode'] == 'me'; return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: BStat(mine ? Tr.t('ربحي حتى اليوم') : Tr.t('ربح المجموعة حتى اليوم'), rp['profit']!, c: rp['profit']! < 0 ? kRed : kOk, sub: 'على الإيجار المقبوض (${(rp['mo']! * 10).round() / 10} شهر): ${money(rp['rev']!)}${rp['fLeft']! > 0 ? ' · فرش لسه بيرجع ${money(rp['fLeft']!)}' : ''}', onTap: () => eqProfit(context, e))),
          const SizedBox(width: 10),
          Expanded(child: BStat(Tr.t('الربح المتوقع على مدة العقود'), an['p'] as double, c: const Color(0xFF2563EB), sub: (an['e'] as DateTime?) == null ? null : 'حتى ${fdd(an['e'] as DateTime)}', onTap: () => eqProj(context, e))),
        ]); }),
        SecHead(Tr.t('💼 النقدي: مصاريف وسحب')),
        BCard(c: const Color(0xFF7C3AED), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(onTap: () => eqCash(context, e), child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(Tr.t('💵 الرصيد النقدي'), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700, fontSize: 13)),
              ptxt(money(cash), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 26, height: 1.2, color: deep(cash < 0 ? kRed : kGreen))),
              Text('السيولة الصافية بعد التأمينات المحجوزة: ${money(cash - held)}', style: const TextStyle(color: kMuted, fontSize: 12.5)),
            ])),
            IconButton(onPressed: _setCash, tooltip: Tr.t('عدّل الرصيد'), icon: const Icon(Icons.edit_outlined)),
          ])),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: MiniBtn(Tr.t('مصروف'), Icons.receipt_long_rounded, () => Shell.go(3), c: const Color(0xFFEA580C))),
            const SizedBox(width: 6),
            Expanded(child: MiniBtn(Tr.t('سحب ليا'), Icons.account_balance_wallet_rounded, () => _draw(true), c: const Color(0xFF0F766E))),
            const SizedBox(width: 6),
            Expanded(child: MiniBtn(Tr.t('سحب لشريك'), Icons.handshake_rounded, () => _draw(false), c: const Color(0xFF4F46E5))),
            const SizedBox(width: 6),
            Expanded(child: MiniBtn(Tr.t('حجز استديو'), Icons.add_home_work_rounded, _hold, c: const Color(0xFF9333EA))),
          ]),
          Builder(builder: (_) {
            final hs = UnitOps.holds(S, (ws == 'all' || ws == '-') ? '' : ws);
            if (hs.isEmpty) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFBFD3F2))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('🏗️ ${Tr.t('محجوز لاستديو جديد')}: ${money(hs.fold(0.0, (s, a) => s - n0(a['a'])))}', style: const TextStyle(fontWeight: FontWeight.w900)),
                Text(Tr.t('بيتخصم من الرصيد دلوقتي، ولما تضيف الاستديو بيتحسب من دفعاته'), style: const TextStyle(fontSize: 12, color: kMuted)),
                for (final a in hs) Row(children: [
                  Expanded(child: Text('${money(-n0(a['a']))} • ${iso(DateTime.fromMillisecondsSinceEpoch(n0(a['at']).toInt()))}${str(a['n']).isEmpty ? '' : ' • ${str(a['n'])}'}', style: const TextStyle(fontSize: 13))),
                  TextButton(onPressed: () => _unhold(a), child: Text(Tr.t('رجعت الفلوس'))),
                ]),
              ]),
            );
          }),
          const SizedBox(height: 10),
          Builder(builder: (_) { final gk = (ws == 'all' || ws == '-') ? '' : ws; final nt = str(obj(S['cnote'])?[gk]);
            return InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _note(gk, nt), child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: const Color(0xFFFFF9E6), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF0D68A))),
              child: Text(nt.isEmpty ? Tr.t('📝 ملاحظة…') : '📝 $nt', style: TextStyle(color: nt.isEmpty ? kMuted : kInk, fontWeight: FontWeight.w700)),
            )); }),
        ])),
        Fold(Tr.t('🏦 وضعي المالي اليوم'), sub: Tr.t('كل اللي ليك واللي عليك'), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [kvTable(fpRows(e)), Builder(builder: (_) { final fu = e.fpos()['fut']!; return fu.abs() < 1 ? const SizedBox.shrink() : eqMu('دفعات شركة جاية عليك (لسه ميعادها مجاش): ${money(fu)}'); })])),
        ArrearsCard(e),
        Fold(Tr.t('📂 التقارير'), child: Column(children: [
        tRow([TCard('📊', Tr.t('التحليل المالي'), onTap: () => analysisSheet(context, e)), TCard('🏆', Tr.t('مقارنة الاستديوهات'), c: kOk, onTap: () => compareSheet(context, e))]),
        tRow([TCard('📤', Tr.t('تصدير للمحاسب'), sub: Tr.t('دفتر الحسابات CSV (يفتح في Excel)'), onTap: () => exportCsv(e)), TCard('📋', Tr.t('الحركة النقدية (ما دخل وخرج فعلياً)'), c: kOk, onTap: () => cashflowSheet(context, e))]),
        tRow([TCard('📋', Tr.t('الربح المحاسبي (موزع على الشهور)'), c: const Color(0xFF7C3AED), onTap: () => accrualSheet(context, e)), TCard('🧾', Tr.t('سندات القبض'), c: kTerra, onTap: () => receiptsSheet(context, e))]),
        ])),
        Builder(builder: (_) {
          final g = (ws == 'all' || ws == '-') ? '' : ws;
          final ad = objs(S['adj']).where((a) => ws == 'all' || str(a['g']) == g).toList()..sort((a, b) => n0(b['at']).compareTo(n0(a['at'])));
          if (ad.isEmpty) return const SizedBox.shrink();
          return Fold(Tr.t('💸 حركات النقدي'), sub: Tr.t('سحب / تمويل / دفعات'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final a in ad.take(60)) ListTile(dense: true, title: Text(str(a['w']), maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(iso(DateTime.fromMillisecondsSinceEpoch(n0(a['at']).toInt()))),
              trailing: ptxt(moneyRaw(n0(a['a'])), style: TextStyle(fontWeight: FontWeight.bold, color: n0(a['a']) < 0 ? kRed : kGreen)),
              onLongPress: (a['k'] == 'draw' || a['k'] == 'hold' || a['k'] == 'xin' || a['k'] == 'xout') ? () => _delAdj(a) : null),
          ]));
        }),
        Fold(Tr.t('🔐 التأمينات'), sub: 'محجوز عندك ${money(held)} • ${deps.length}', action: TextButton.icon(onPressed: () => _dep(null), icon: const Icon(Icons.add), label: Text(Tr.t('تأمين'))), child: Column(children: [
        for (final d in deps) Card(child: ListTile(
          dense: true,
          title: Text('${str(d['w'])} — ${money(n0(d['a']))}'),
          subtitle: Text('${str(d['k']) == 'c' ? 'دفعته أنا' : 'مستلم'} • ${str(d['mode']) == 'chq' ? 'شيك ${str(d['no'])}' : 'كاش'} • ${str(d['d'])}${truthy(d['r']) ? ' • اترد ${str(d['r'])}' : ''}'),
          onTap: () => _dep(d),
          onLongPress: () => _delDep(d),
        )),
        ])),
        Fold(Tr.t('🔒 قفل الشهور'), child: Align(alignment: AlignmentDirectional.centerStart, child:         Wrap(spacing: 6, runSpacing: 6, children: [
          for (final ym in ymK.take(18)) FilterChip(
            label: Text('$ym  ${money(months[ym]!)}'), selected: locks.contains(ym),
            avatar: Icon(locks.contains(ym) ? Icons.lock : Icons.lock_open, size: 16),
            onSelected: (_) => _lock(ym, months[ym]!),
          ),
        ]))),
        Fold('📒 ${Tr.t('الدفتر')}', sub: '${lg.length}', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(decoration: InputDecoration(prefixIcon: Icon(Icons.search), hintText: Tr.t('دوّر'), border: OutlineInputBorder(), isDense: true), onChanged: (v) => setState(() => q = v.trim())),
        const SizedBox(height: 6),
        for (final x in lg.take(400)) ListTile(
          dense: true,
          leading: Text(cl[x['c']] ?? '•', style: const TextStyle(fontSize: 18)),
          title: Text(str(x['w']), maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text('${x['d']}${str(x['u']).isEmpty ? '' : ' • ${x['u']}'}'),
          trailing: ptxt(moneyRaw(x['a'] as double), style: TextStyle(fontWeight: FontWeight.bold, color: (x['a'] as double) < 0 ? kRed : kGreen)),
        ),
        ])),
      ]),
    ));
  }

  Widget _h(String t, {Widget? action}) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Row(children: [Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))), if (action != null) action]));

  Future<void> _setCash() async {
    if (ws == 'all') { toast(context, Tr.t('اختر مجموعة أولاً من فوق، وبعدين اكتب رصيدها')); return; }
    final e = Engine(S, WS: ws);
    final r = await formDlg(context, Tr.t('الرصيد النقدي الفعلي دلوقتي'), [FieldSpec('v', Tr.t('الرصيد'), type: 'n', v: e.cashNow().round())]);
    if (r == null) return;
    final t = (double.tryParse(r['v'] ?? '') ?? 0) - e.mvO(0);
    final tv = t == t.roundToDouble() ? t.toInt() : t;
    if (ws == '-') { S['cash'] = tv; } else { final gc = S['gc'] is Map<String, dynamic> ? S['gc'] as Map<String, dynamic> : (S['gc'] = <String, dynamic>{}); gc[ws] = tv; }
    await Store.I.save(log: Tr.t('💰 عدّلت الرصيد النقدي'));
    if (mounted) setState(() {});
  }

  /// نفس cmDraw: سحب شخصي أو لشريك — بيتخصم من النقدي ومش بيأثر على الربح
  Future<void> _draw(bool mine) async {
    final g = (ws == 'all' || ws == '-') ? '' : ws;
    final gr = objs(S['groups']).where((x) => x['id'] == g).firstOrNull;
    final nm = str(gr?['name']).replaceFirst(RegExp(r'^\s*مع\s+'), '');
    final ps = <String>['__me', ...nm.isEmpty ? <String>[] : nm.split(RegExp(r'\s+و(?=\S)')).map((x) => x.trim()).where((x) => x.isNotEmpty)];
    for (final a in objs(S['adj'])) { if (truthy(a['p']) && truthy(a['k']) && str(a['g']) == g && !ps.contains(str(a['p']))) ps.add(str(a['p'])); }
    final me = str(Store.I.cfg['u']).isEmpty ? Tr.t('أنا') : str(Store.I.cfg['u']);
    String? p = '__me';
    if (!mine) {
      p = await pickDlg(context, Tr.t('مين اللي سحب؟'), [for (final x in ps.where((x) => x != '__me')) [x, x], ['__other', Tr.t('شخص تاني…')]], ps.length > 1 ? ps[1] : '__other');
      if (p == null || !mounted) return;
    }
    final o = await formDlg(context, mine ? Tr.t('🙋 سحب لحاجاتي الشخصية') : Tr.t('🤝 سحب لشريك'), [
      if (p == '__other') FieldSpec('x', Tr.t('اسمه')),
      FieldSpec('a', Tr.t('المبلغ'), type: 'n'), FieldSpec('d', Tr.t('التاريخ'), type: 'd', v: Act.td()), FieldSpec('w', Tr.t('السبب / ملاحظة')),
    ]);
    if (o == null) return;
    final a = (double.tryParse(o['a'] ?? '') ?? 0).abs();
    if (a == 0) { if (mounted) toast(context, Tr.t('اكتب المبلغ')); return; }
    final who = p == '__other' ? ((o['x'] ?? '').trim().isEmpty ? Tr.t('شخص') : o['x']!.trim()) : p!;
    final d = o['d'] ?? Act.td();
    final at = (d.isNotEmpty && d != Act.td()) ? pd(d).millisecondsSinceEpoch + 12 * 3600000 : Act.now();
    final w = o['w'] ?? '';
    final l = S['adj'] is List ? S['adj'] as List : (S['adj'] = <dynamic>[]);
    l.add({'id': Act.uid(), 'at': at, 'a': -(a == a.roundToDouble() ? a.toInt() : a), 'k': 'draw', 'p': who, 'g': g, 'w': 'سحب ${who == '__me' ? 'شخصي ($me)' : 'لـ $who'}${w.isNotEmpty ? ' — $w' : ''}', 'n': w});
    await Store.I.save(log: '💸 سحب ${money(a)} — ${who == '__me' ? me : who}');
    if (mounted) { setState(() {}); toast(context, 'اتسجل السحب: ${money(a)} — بيتخصم من النقدي ومش بيأثر على الربح'); }
  }

  /// 🏗️ حجز استديو جديد: بيتخصم من النقدي لحد ما الاستديو يتضاف
  Future<void> _hold() async {
    final g = (ws == 'all' || ws == '-') ? '' : ws;
    final o = await formDlg(context, Tr.t('🏗️ حجز استديو جديد'), [
      FieldSpec('a', Tr.t('المبلغ اللي سحبته للحجز'), type: 'n'), FieldSpec('d', Tr.t('التاريخ'), type: 'd', v: Act.td()), FieldSpec('w', Tr.t('ملاحظة (الشركة / الفيلا)')),
    ]);
    if (o == null) return;
    final a = (double.tryParse(o['a'] ?? '') ?? 0).abs();
    if (a == 0) { if (mounted) toast(context, Tr.t('اكتب المبلغ')); return; }
    final d = o['d'] ?? Act.td();
    final at = (d.isNotEmpty && d != Act.td()) ? pd(d).millisecondsSinceEpoch + 12 * 3600000 : Act.now();
    final w = (o['w'] ?? '').trim();
    final l = S['adj'] is List ? S['adj'] as List : (S['adj'] = <dynamic>[]);
    l.add({'id': Act.uid(), 'at': at, 'a': -(a == a.roundToDouble() ? a.toInt() : a), 'k': 'hold', 'g': g, 'n': w, 'w': '🏗️ حجز استديو جديد${w.isNotEmpty ? ' — $w' : ''}'});
    await Store.I.save(log: '🏗️ حجز استديو جديد ${money(a)}');
    if (mounted) { setState(() {}); toast(context, 'اتسحب ${money(a)} للحجز — لما تضيف الاستديو هيتحسب من دفعاته'); }
  }
  Future<void> _unhold(Obj a) async {
    if (!await confirmDlg(context, 'الحجز اتلغى والـ ${money(-n0(a['a']))} رجعوا للرصيد؟', ok: Tr.t('أيوه رجعوا'))) return;
    (S['adj'] as List).remove(a); await Store.I.save(log: '↩️ إلغاء حجز استديو ${money(-n0(a['a']))}');
    if (mounted) setState(() {});
  }

  /// 📝 ملاحظة دايمة (S.cnote زي القديم)
  Future<void> _note(String gk, String cur) async {
    final o = await formDlg(context, Tr.t('📝 ملاحظة دايمة'), [FieldSpec('t', Tr.t('الملاحظة (بتفضل ظاهرة هنا)'), v: cur)]);
    if (o == null) return;
    final m = S['cnote'] is Map<String, dynamic> ? S['cnote'] as Map<String, dynamic> : (S['cnote'] = <String, dynamic>{});
    final t = (o['t'] ?? '').trim();
    if (t.isEmpty) { m.remove(gk); } else { m[gk] = t.length > 600 ? t.substring(0, 600) : t; }
    await Store.I.save(log: '📝 ملاحظة النقدي');
    if (mounted) setState(() {});
  }

  Future<void> _delAdj(Obj a) async {
    if (!await confirmDlg(context, 'تمسح «${str(a['w'])}»؟', ok: Tr.t('امسح'))) return;
    (S['adj'] as List).remove(a);
    // 🔁 التحويل ليه طرفين: لما يتمسح، الطرف التاني (والقيد في فلوسي الخاصة) يتمسح معاه
    if (truthy(a['ref'])) { (S['adj'] as List).removeWhere((x) => x is Map && x['ref'] == a['ref']); final tx = S['tx']; if (tx is List) tx.removeWhere((x) => x is Map && x['ref'] == a['ref']); }
    await Store.I.save(log: '🗑 مسحت ${str(a['w'])}');
    if (mounted) setState(() {});
  }

  Future<void> _lock(String ym, double net) async {
    final l = S['locks'] is List ? S['locks'] as List : (S['locks'] = <dynamic>[]);
    final snap = S['lockSnap'] is Map<String, dynamic> ? S['lockSnap'] as Map<String, dynamic> : (S['lockSnap'] = <String, dynamic>{});
    if (l.contains(ym)) {
      if (!await confirmDlg(context, 'يفتح شهر $ym مرة تانية؟')) return;
      l.remove(ym); snap.remove(ym); await Store.I.save(log: 'فتح شهر $ym');
    } else {
      l.add(ym); snap[ym] = net == net.roundToDouble() ? net.toInt() : net; await Store.I.save(log: 'قفل شهر $ym');
    }
    if (mounted) setState(() {});
  }

  Future<void> _delDep(Obj d) async {
    if (!await confirmDlg(context, 'تمسح تأمين «${str(d['w'])}»؟', ok: Tr.t('امسح'))) return;
    (S['dep'] as List).remove(d); await Store.I.save(log: '🗑 حذفت تأمين ${str(d['w'])}');
    if (mounted) setState(() {});
  }

  /// نفس mDep: k t|c, mode cash|chq, w, a, d, r
  Future<void> _dep(Obj? d) async {
    final x = d ?? {};
    final k = await pickDlg(context, Tr.t('نوع التأمين'), [['t', Tr.t('مستلم من مستأجر (محجوز عندي)')], ['c', Tr.t('دفعته أنا لحد')]], truthy(x['k']) ? str(x['k']) : 't');
    if (k == null || !mounted) return;
    final md = await pickDlg(context, Tr.t('اتدفع إزاي؟'), [['cash', Tr.t('كاش')], ['chq', Tr.t('شيك')]], truthy(x['mode']) ? str(x['mode']) : 'cash');
    if (md == null || !mounted) return;
    final r0 = await formDlg(context, d == null ? Tr.t('تأمين جديد') : Tr.t('تعديل تأمين'), [
      FieldSpec('w', Tr.t('الاسم'), v: str(x['w'])),
      FieldSpec('a', Tr.t('المبلغ'), type: 'n', v: truthy(x['a']) ? x['a'] : ''),
      FieldSpec('d', Tr.t('التاريخ'), type: 'd', v: truthy(x['d']) ? str(x['d']) : Act.td()),
      FieldSpec('r', Tr.t('تاريخ الرد (فاضي = لسه)'), type: 'd', v: str(x['r'])),
    ]);
    if (r0 == null) return;
    final r = {...r0, 'k': k, 'mode': md};
    final l = S['dep'] is List ? S['dep'] as List : (S['dep'] = <dynamic>[]);
    final mode = r['mode'] == 'chq' ? 'chq' : 'cash'; final wasCash = d != null && str(d['mode']) != 'chq';
    final o = d ?? <String, dynamic>{};
    final a = double.tryParse(r['a'] ?? '') ?? 0;
    o['k'] = r['k'] == 'c' ? 'c' : 't'; o['mode'] = mode; o['w'] = r['w'] ?? ''; o['a'] = a == a.roundToDouble() ? a.toInt() : a; o['d'] = r['d'] ?? Act.td();
    final rr = (r['r'] ?? '').trim();
    o['at'] = mode == 'cash' ? (wasCash && truthy(o['at']) ? o['at'] : Act.now()) : 0;
    o['rat'] = (rr.isNotEmpty && mode == 'cash') ? (truthy(o['rat']) && truthy(o['r']) ? o['rat'] : Act.now()) : 0;
    o['r'] = rr;
    if (d == null) l.add(o);
    await Store.I.save(log: '🔐 ${d == null ? 'تأمين جديد' : 'عدّلت تأمين'}: ${str(o['w'])}');
    if (mounted) setState(() {});
  }
}
