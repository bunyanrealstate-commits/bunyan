import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/js.dart';
import 'theme.dart';
import 'shell.dart';
import '../core/actions.dart';
import 'dialogs.dart';
import 'lease_edit.dart';
import 'cheques.dart';
import 'unit_boxes.dart';
import 'unit_edit.dart';

/// حالة الاستديو — نفس unitRow في القديم
class _St {
  final String st; final bool soon; final Obj? L; final int od; final DateTime e;
  _St(this.st, this.soon, this.L, this.od, this.e);
  bool get rented => st == 'rent'; bool get late => st == 'late'; bool get ending => soon;
  static _St of(Obj u) {
    final t = today(); final ls = objs(u['leases']);
    Obj? L = ls.where((L) => !pd(L['start']).isAfter(t) && Engine.lend(L).isAfter(t)).firstOrNull;
    if (L == null && truthy(u['onb']) && ls.isNotEmpty) { final f = ([...ls]..sort((a, b) => str(a['start']).compareTo(str(b['start'])))).first; final st = pd(f['start']); if (st.isAfter(t) && st.difference(t).inDays <= 75) L = f; }
    var od = 0; for (final x in ls) { final rc = Engine.rcv(x); for (var i = 0; i < Engine.months(x); i++) { if (!rc.contains(i) && !Engine.payD(x, i).isAfter(t)) od++; } }
    final e = addM(pd(u['start']), n0(u['cm']));
    return _St(od > 0 ? 'late' : (L != null ? 'rent' : 'vac'), !e.isBefore(t) && !e.isAfter(addM(t, 2)), L, od, e);
  }
}

/// للداشبورد: حالة الاستديو (rent/vac/late) والعقد الحالي
String unitStatus(Obj u) => _St.of(u).st;
Obj? unitLease(Obj u) => _St.of(u).L;

class UnitsPage extends StatefulWidget {
  const UnitsPage({super.key});
  @override
  State<UnitsPage> createState() => _UnitsState();
}

class _UnitsState extends State<UnitsPage> {
  String q = '', f = 'all';
  @override
  Widget build(BuildContext context) {
    final e = Engine(Store.I.S, WS: Ws.I.resolve());
    final all = e.SU(); final st = {for (final u in all) u['id']: _St.of(u)};
    bool ok(Obj u) { final s = st[u['id']]!; return f == 'all' || (f == 'r' && s.rented) || (f == 'v' && s.st == 'vac') || (f == 'l' && s.late) || (f == 'e' && s.ending); }
    final us = all.where((u) => ok(u) && (q.isEmpty || '${u['name']} ${u['company']} ${objs(u['leases']).map((L) => L['tenant']).join(' ')}'.toLowerCase().contains(q.toLowerCase()))).toList();
    Widget chip(String k, String l, int n, Color c) => Padding(padding: const EdgeInsetsDirectional.only(end: 6, bottom: 6), child: ChoiceChip(
          label: Text('$l $n', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: f == k ? Colors.white : kInk)), selected: f == k, showCheckmark: false,
          avatar: k == 'all' ? null : CircleAvatar(radius: 5, backgroundColor: c), selectedColor: kAc, backgroundColor: Colors.white, onSelected: (_) => setState(() => f = k)));
    return Stack(children: [
      ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 96), children: [
        TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: Tr.t('ابحث: استديو، شركة، مستأجر'), isDense: true), onChanged: (v) => setState(() => q = v.trim())),
        const SizedBox(height: 10),
        Wrap(children: [
          chip('all', Tr.t('الكل'), all.length, kAc),
          chip('r', Tr.t('مؤجر'), all.where((u) => st[u['id']]!.rented).length, kOk),
          chip('v', Tr.t('شاغر'), all.where((u) => st[u['id']]!.st == 'vac').length, Colors.grey),
          chip('l', Tr.t('متأخر'), all.where((u) => st[u['id']]!.late).length, kRed),
          chip('e', Tr.t('ينتهي قريب'), all.where((u) => st[u['id']]!.ending).length, Colors.orange),
        ]),
        Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 8), child: Text('${us.length} ${Tr.t('استديو')}', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700, fontSize: 13))),
        if (us.isEmpty) Padding(padding: const EdgeInsets.all(40), child: Text(Tr.t('مفيش وحدات في المجموعة دي'), textAlign: TextAlign.center)),
        for (final u in us) Padding(padding: const EdgeInsets.only(bottom: 10), child: _UnitCard(u, st[u['id']]!)),
      ]),
      PositionedDirectional(end: 16, bottom: 16, child: FloatingActionButton.extended(heroTag: 'nu', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UnitEdit(null))), icon: const Icon(Icons.add), label: Text(Tr.t('استديو')))),
    ]);
  }
}

/// حرف/رقم مميز للاستديو في المربع (لو الاسم فيه رقم ناخد الرقم)
String _ini(String nm) { if (nm.trim().isEmpty || nm.startsWith('•')) return '•'; final d = RegExp(r'\d+').firstMatch(nm)?.group(0); return d != null && d.length <= 3 ? d : nm.trim().characters.first; }

class _UnitCard extends StatelessWidget {
  final Obj u; final _St s;
  const _UnitCard(this.u, this.s);
  @override
  Widget build(BuildContext context) {
    final L = s.L;
    final c = s.late ? kRed : (s.rented ? kOk : const Color(0xFF94A3B8));
    final badge = s.late ? '${s.od} ${Tr.t('متأخر')}' : (s.rented ? Tr.t('مؤجر') : Tr.t('شاغر'));
    final nm = Priv.un(u['name']);
    return Surf(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => UnitDetail(u))),
      pad: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      child: Row(children: [
        Container(width: 46, height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
          child: Text(_ini(nm),
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: deep(c)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(nm, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kInk))),
            const SizedBox(width: 8),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(99)), child: Text(badge, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: deep(c)))),
          ]),
          const SizedBox(height: 3),
          Text([if (L != null && truthy(L['tenant'])) str(L['tenant']), str(u['company'])].where((x) => x.isNotEmpty).join(' • '), style: const TextStyle(color: Color(0xFF475569), fontSize: 12.5, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text('${s.soon ? '⏳ ' : ''}${Tr.t('عقد الشركة لحد')} ${iso(s.e)}', style: TextStyle(color: s.soon ? kTerra : kMuted, fontSize: 11.5, fontWeight: s.soon ? FontWeight.w700 : FontWeight.w500)),
          if (L == null) Text(Tr.t('فاضية — مفيش مستأجر'), style: const TextStyle(color: kTerra, fontSize: 12, fontWeight: FontWeight.w700)),
        ])),
        if (L != null) Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          ptxt(moneyRaw(n0(L['rent'])), style: const TextStyle(color: kInk, fontWeight: FontWeight.w800, fontSize: 17)),
          Text(Tr.t('شهرياً'), style: const TextStyle(color: kMuted, fontSize: 11)),
        ]),
      ]),
    );
  }
}

class UnitDetail extends StatefulWidget {
  final Obj u;
  const UnitDetail(this.u, {super.key});
  @override
  State<UnitDetail> createState() => _UnitDetailState();
}

class _UnitDetailState extends State<UnitDetail> {
  @override
  void initState() { super.initState(); Store.I.addListener(_r); }
  void _r() { if (mounted) setState(() {}); }
  @override
  void dispose() { Store.I.removeListener(_r); super.dispose(); }

  Obj get u => Act.unit(str(widget.u['id'])) ?? widget.u;
  bool _showOld = false; // العقود اللي خلصت مستخبية لحد ما تدوس «إظهار»

  @override
  Widget build(BuildContext context) {
    final t = today();
    final insts = objs(u['inst']);
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: AppBar(title: Text(Priv.un(u['name'])), actions: [IconButton(tooltip: Tr.t('حذف الاستديو'), icon: const Icon(Icons.delete_outline, color: kRed), onPressed: () async {
        if (!await confirmDlg(context, Tr.t('هل تريد حذف الاستديو بكل دفعاتها وعقودها ومصاريفها وتمويلها وتأميناته؟ الرصيد النقدي هيرجع زي ما كان قبل ما تضيفه.'), ok: Tr.t('🗑 احذف')) || !context.mounted) return;
        await Act.delUnit(u, Ws.I.resolve()); if (context.mounted) Navigator.pop(context);
      }), IconButton(tooltip: Tr.t('تعديل الاستديو'), icon: const Icon(Icons.edit), onPressed: () async {
        final ds = [for (final i in objs(u['inst'])) if (truthy(i['p'])) str(i['d'])];
        if (!await lockOk(context, ds) || !context.mounted) return;
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => UnitEdit(str(u['id']))));
      })]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaseEdit(u, null))), icon: const Icon(Icons.person_add), label: Text(Tr.t('عقد مستأجر جديد'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 90), children: [
        RenBox(u, () { if (mounted) setState(() {}); }),
        GraceBox(u),
        Builder(builder: (_) { final e = Engine(Store.I.S, WS: 'all'); final p = e.projU(u); final a = e.ua(u); final o = e.occ(u);
          final paid = insts.where((x) => truthy(x['p'])).length; final nx = insts.where((x) => !truthy(x['p'])).firstOrNull;
          Widget st(String l, String v, Color c) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: const TextStyle(fontSize: 11.5, color: kMuted)), ptxt(v, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: deep(c)))]));
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Surf(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [IcoBox(icon: Icons.business_rounded, c: const Color(0xFF4F46E5), size: 34), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(Priv.on ? '••' : str(u['company']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text('${str(u['start'])} • ${str(u['cm'])} ${Tr.t('شهر')}', style: const TextStyle(fontSize: 12, color: kMuted)),
              ]))]),
              const Divider(height: 22),
              Row(children: [
                st(Tr.t('إجمالي الإيجار'), money(truthy(u['total']) ? n(u['total']) : Engine.isumOf(u)), kInk),
                st(Tr.t('الأثاث'), money(n0(u['furn'])), kInk),
                if (p != null) st(Tr.t('الربح المتوقع'), money(p['p'] as double), (p['p'] as double) < 0 ? kRed : kGreen),
              ]),
              if (p != null && (p['left'] as double) > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text('🛋️ العقود المتسجلة هترجّع ${money((p['fu'] as double) - (p['left'] as double))} من الفرش، وفاضل ${money(p['left'] as double)} قبل ما المكسب يبدأ', style: const TextStyle(fontSize: 12, color: kMuted))),
            ])),
            Fold(Tr.t('📊 تفاصيل أكتر'), sub: '${Tr.t('أيام فاضية')}: ${o['vac']} • ${Tr.t('شهور مأجّرة')}: ${((a['occ']! * 10).round() / 10)}', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _kv(Tr.t('📉 سعر اليوم عند الشركة'), money(o['c'] as double)),
              _kv(Tr.t('أيام فاضية'), '${o['vac']} يوم'),
              if ((o['lossPast'] as double) > 0) _kv(Tr.t('اتخسر في أيام فاتت'), money(o['lossPast'] as double)),
              if ((o['lossFut'] as double) > 0) _kv(Tr.t('هيتخسر لو فضل فاضي'), money(o['lossFut'] as double)),
              if ((o['free'] as int) > 0) _kv(Tr.t('🎁 أيام إيجار قبل بداية الشركة'), '${o['free']} يوم = ${money(o['freeVal'] as double)}'),
              for (final g in (o['gaps'] as List).take(6)) Text('   • فاضي من ${g['a']} لـ ${g['b']} (${g['dys']} يوم)', style: const TextStyle(fontSize: 12, color: kMuted)),
              _kv(Tr.t('🏠 شهور مأجّرة'), '${((a['occ']! * 10).round() / 10)} من ${str(u['cm'])}'),
              if (a['vac']! > 0 && a['need']! > 0) _kv(Tr.t('أقل إيجار للشهور الفاضية'), '${money(a['need']!)} / شهر'),
            ])),
            Fold(Tr.t('💳 دفعات الشركة'), sub: '$paid ${Tr.t('من')} ${insts.length} ${Tr.t('مدفوعة')}${nx == null ? '' : ' • ${Tr.t('الجاية')} ${str(nx['d'])}'}', child: Column(children: [
              for (var k = 0; k < insts.length; k++) InkWell(
                onTap: () => _inst(k),
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
                  Expanded(child: Text(str(insts[k]['d']))), ptxt(moneyRaw(n0(insts[k]['a']))), const SizedBox(width: 8),
                  _pill(truthy(insts[k]['p']) ? Tr.t('✅ مدفوعة') : (pd(insts[k]['d']).isAfter(t) ? Tr.t('⏳ لسه') : Tr.t('⚠️ مستحقة')), truthy(insts[k]['p']) ? kGreen : kTerra),
                ])),
              ),
            ])),
            const SizedBox(height: 10),
          ]); }),
        // 👤 الساكن دلوقتي (أو اللي جاي) دايماً فوق، واللي عقودهم خلصت مستخبية ورا زرار «إظهار»
        ...() {
          final ls = objs(u['leases']);
          bool ended(int k) { final L = ls[k]; return truthy(L['exit']) || !Engine.lend(L).isAfter(t); }
          final cur = [for (var k = 0; k < ls.length; k++) if (!ended(k)) k]..sort((a, b) => str(ls[a]['start']).compareTo(str(ls[b]['start'])));
          final old = [for (var k = 0; k < ls.length; k++) if (ended(k)) k]..sort((a, b) => str(ls[b]['start']).compareTo(str(ls[a]['start'])));
          return <Widget>[
            for (final k in cur) _lease(k, t),
            if (cur.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(Tr.t('🏠 الاستديو فاضي دلوقتي — مفيش مستأجر ساكن'), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700))),
            if (old.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Center(child: TextButton.icon(
              onPressed: () => setState(() => _showOld = !_showOld),
              icon: Icon(_showOld ? Icons.visibility_off_outlined : Icons.history_rounded, size: 18),
              label: Text(_showOld ? Tr.t('إخفاء العقود اللي خلصت') : '${Tr.t('إظهار العقود اللي خلصت')} (${old.length})')))),
            if (_showOld) for (final k in old) Opacity(opacity: .6, child: _lease(k, t)),
          ];
        }(),
      ]),
    ));
  }

  Widget _lease(int k, DateTime t) {
    final L = objs(u['leases'])[k];
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('👤 ${str(L['tenant'])}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
        PopupMenuButton<String>(itemBuilder: (_) => [
          if (!truthy(L['exit'])) PopupMenuItem(value: 'stop', child: Text(Tr.t('⛔ وقف العقد (خروج المستأجر)'))),
          if (truthy(L['exit'])) PopupMenuItem(value: 'resume', child: Text(Tr.t('▶️ استئناف العقد'))),
          if (truthy(L['exit']) && n0(L['pen']) > 0) PopupMenuItem(value: 'pen', child: Text(truthy(L['penp']) ? Tr.t('↩️ لغي استلام الشرط الجزائي') : Tr.t('💰 استلمت الشرط الجزائي'))),
          PopupMenuItem(value: 'renew', child: Text(Tr.t('🔄 تجديد العقد (عقد جديد بعده)'))),
          PopupMenuItem(value: 'chq', child: Text(Tr.t('📑 شيك جديد'))),
          if (_depOf(L) != null && !truthy(_depOf(L)!['r'])) PopupMenuItem(value: 'refund', child: Text('🔐 رد التأمين (${money(n0(_depOf(L)!['a']))})')),
          PopupMenuItem(value: 'del', child: Text(Tr.t('🗑 حذف العقد'), style: TextStyle(color: kRed))),
        ], onSelected: (v) => _leaseMenu(k, v)),
        IconButton(tooltip: Tr.t('تعديل العقد'), icon: const Icon(Icons.edit_outlined), onPressed: () async {
          if (truthy(L['exit'])) { toast(context, Tr.t('العقد موقوف — استأنفه الأول')); return; }
          if (!truthy(L['sch'])) { toast(context, Tr.t('العقد ده معمول بالطريقة القديمة — عدّله من بنيان القديم')); return; }
          final ds = [str(L['start']), for (final i in Engine.rcv(L)) iso(Engine.payD(L, i))];
          if (!await lockOk(context, ds) || !context.mounted) return;
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaseEdit(u, k)));
        }),
      ]),
      if (truthy(L['phone'])) Text(str(L['phone']), style: const TextStyle(color: kMuted)),
      _kv(Tr.t('من'), '${str(L['start'])} لـ ${iso(Engine.lend(L))}'),
      _kv(Tr.t('الإيجار'), money(n0(L['rent']))),
      if (_depOf(L) != null) _kv(Tr.t('🔐 التأمين'), '${money(n0(_depOf(L)!['a']))} ${str(_depOf(L)!['mode']) == 'chq' ? '(شيك ضمان)' : 'كاش'}${truthy(_depOf(L)!['r']) ? ' • اترد ${_depOf(L)!['r']}' : ''}'),
      if (Chq.list(L).isNotEmpty) Fold('📑 ${Tr.t('الشيكات')}', sub: '${Chq.list(L).length}', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (q, c) in Chq.list(L).indexed) InkWell(onTap: () async { await Chq.edit(context, L, q); if (mounted) setState(() {}); }, onLongPress: () async { await Chq.del(context, L, q); if (mounted) setState(() {}); },
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text('📑 ${str(c['no']).isEmpty ? 'شيك' : 'شيك ${c['no']}'} • ${c['d']} • ${money(n0(c['a']))}', style: const TextStyle(fontSize: 12, color: kMuted)))),
      ])),
      Builder(builder: (_) { final rc = Engine.rcv(L); final nm = Engine.months(L); int? nx; for (var i = 0; i < nm; i++) { if (!rc.contains(i)) { nx = i; break; } }
        return Fold('🗓 ${Tr.t('دفعات المستأجر')}', sub: '${rc.length} ${Tr.t('من')} $nm ${Tr.t('اتدفعت')}${nx == null ? '' : ' • ${Tr.t('الجاية')} ${iso(Engine.payD(L, nx))}'}', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(Tr.t('دوس على الشهر علشان تسجّل إنه اتدفع'), style: const TextStyle(color: kMuted, fontSize: 12)),
      for (var i = 0; i < Engine.months(L); i++) Builder(builder: (_) {
        final d = Engine.payD(L, i); final got = Engine.rcv(L).contains(i);
        return InkWell(onTap: () => _rent(k, i, got), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
          Text(got ? '✅' : (d.isAfter(t) ? '⏳' : '⚠️')),
          const SizedBox(width: 8),
          Expanded(child: Text('${iso(d)}  •  دفعة ${i + 1}')),
          ptxt(moneyRaw(Engine.rv(L, i) + Engine.ppA(L, i)), style: TextStyle(fontWeight: FontWeight.bold, color: got ? kGreen : kInk)),
        ])));
      }),
      ])); }),
    ])));
  }

  Obj? _depOf(Obj L) { final D = objs(Store.I.S['dep']); return D.where((x) => x['lid'] == L['id'] && !truthy(x['r'])).firstOrNull ?? D.where((x) => x['lid'] == L['id']).firstOrNull; }

  Future<void> _leaseMenu(int k, String v) async {
    final L = objs(u['leases'])[k];
    if (v == 'renew') { Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaseEdit(u, null, renew: L))); return; }
    if (v == 'chq') { await Chq.edit(context, L, null); if (mounted) setState(() {}); return; }
    if (v == 'refund') {
      final d = _depOf(L)!;
      final o = await formDlg(context, 'رد التأمين — ${str(L['tenant'])}', [FieldSpec('r', Tr.t('تاريخ الرد'), type: 'd', v: Act.td())]);
      if (o == null) return;
      d['r'] = truthy(o['r']) ? o['r'] : Act.td(); d['rat'] = str(d['mode']) == 'chq' ? 0 : Act.now();
      await Store.I.save(log: '🔐 رديت التأمين ${money(n0(d['a']))} — ${str(L['tenant'])}');
      if (mounted) { setState(() {}); toast(context, Tr.t('✅ اتسجل رد التأمين')); }
      return;
    }
    final ds = [str(L['start']), for (final i in Engine.rcv(L)) iso(Engine.payD(L, i))];
    if (!await lockOk(context, ds) || !mounted) return;
    if (v == 'stop') {
      final o = await formDlg(context, 'وقف العقد — ${str(L['tenant'])}', [FieldSpec('exit', Tr.t('تاريخ وقف العقد (خروج المستأجر)'), type: 'd', v: truthy(L['exit']) ? L['exit'] : Act.td()), FieldSpec('pen', Tr.t('غرامة الخروج المبكر (الشرط الجزائي) — 0 إن لم توجد'), type: 'n', v: str(L['pen'] ?? 0))]);
      if (o == null || !mounted) return;
      final pen = double.tryParse(o['pen'] ?? '') ?? 0;
      final paid = pen > 0 && await confirmDlg(context, 'هل دفع المستأجر الغرامة (${money(pen)})؟', ok: Tr.t('أيوه دفع'));
      await Act.stopLease(u, k, o['exit'] ?? Act.td(), pen, paid);
    } else if (v == 'resume') { if (await confirmDlg(context, Tr.t('استئناف العقد وإلغاء الوقف والغرامة؟'))) await Act.resumeLease(u, k); }
    else if (v == 'pen') { await Act.togPen(u, k); }
    else if (v == 'del') { if (await confirmDlg(context, 'حذف عقد «${str(L['tenant'])}»؟\n(تقدر ترجعه بعدين من «🗑 سلة المحذوفات»)', ok: Tr.t('🗑 احذف'))) await Act.delLease(u, k, Ws.I.resolve()); }
  }

  Future<void> _rent(int k, int i, bool got) async {
    final L = objs(u['leases'])[k];
    if (!await lockOk(context, [iso(Engine.payD(L, i))])) return;
    if (!mounted) return;
    if (got) {
      if (await confirmDlg(context, 'إلغاء استلام دفعة ${i + 1} من ${str(L['tenant'])}؟', ok: Tr.t('إلغاء الاستلام'))) await Act.rentUnpaid(u, k, i);
    } else {
      if (await confirmDlg(context, 'تأكيد استلام ${money(Engine.la(L, i))} من ${str(L['tenant'])} — ${str(u['name'])} (دفعة ${i + 1})؟')) {
        await Act.rentPaid(u, k, i);
        if (mounted) toast(context, '✅ اتسجل: استلمت ${money(Engine.la(L, i))}');
      }
    }
  }

  Future<void> _inst(int k) async {
    final i = objs(u['inst'])[k];
    if (!await lockOk(context, [str(i['d'])])) return;
    if (!mounted) return;
    if (truthy(i['p'])) { if (await confirmDlg(context, 'إلغاء تسجيل دفعة الشركة ${money(n0(i['a']))}؟', ok: Tr.t('إلغاء'))) await Act.instUnpay(u, k); return; }
    final opts = <List<String>>[['', Tr.t('دون خصم من الرصيد (دُفعت من بره البرنامج)')], ['cash', Tr.t('من الرصيد النقدي في البرنامج')], if (Act.gpOK(u)) ['gp', Tr.t('من فلوس الشراكة (دعم الشركاء)')]];
    final def = (k == 0 && Act.gpOK(u) && !objs(u['inst']).asMap().entries.any((e) => e.key != 0 && truthy(e.value['p']))) ? 'gp' : '';
    final src = await pickDlg(context, 'تسجيل دفعة للشركة — ${money(n0(i['a']))}\nمن أين دُفعت؟', opts, def);
    if (src != null) await Act.instPay(u, k, src);
  }

  Widget _pill(String t, Color c) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(10)), child: Text(t, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.bold)));
  Widget _kv(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Flexible(child: Text('$k: ', style: const TextStyle(color: kMuted))), Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.bold)))]));
}
