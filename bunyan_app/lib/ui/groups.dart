import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/actions.dart';
import '../core/js.dart';
import 'theme.dart';
import 'shell.dart';
import 'dialogs.dart';

/// 📂 المجموعات (الشراكات) + 🤝 فلوس الشراكة + طريقة الحساب (للمجموعة / حصتي)
class GroupsPage extends StatefulWidget {
  final bool inTab;
  const GroupsPage({super.key, this.inTab = false});
  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  @override
  void initState() { super.initState(); Store.I.addListener(_r); }
  void _r() { if (mounted) setState(() {}); }
  @override
  void dispose() { Store.I.removeListener(_r); super.dispose(); }

  Map<String, dynamic> get S => Store.I.S;
  List<Obj> get gs => objs(S['groups']);
  List<dynamic> pots(String id) { final gp = (S['gp'] as Map?) ?? (S['gp'] = <String, dynamic>{}); return (gp[id] as List?) ?? (gp[id] = <dynamic>[]); }
  double tot(String id) => pots(id).fold(0.0, (s, x) => s + n0(obj(x)?['a']));
  List<String> names(Obj g) {
    final a = str(g['pn']).split(RegExp(r'[,،\n]+')).map((x) => x.trim()).where((x) => x.isNotEmpty).toList();
    final nn = (truthy(g['n']) ? n(g['n']).toInt() : 2).clamp(2, 99);
    return [for (var i = 0; i < nn; i++) i < a.length ? a[i] : (i == 0 ? Tr.t('أنا') : 'شريك $i')];
  }

  @override
  Widget build(BuildContext context) {
    final mine = S['pmode'] == 'me';
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: widget.inTab ? null : AppBar(title: Text(Tr.t('📂 المجموعات والشراكة'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Row(children: [Text(Tr.t('🧮 الأرقام محسوبة:'), style: const TextStyle(fontWeight: FontWeight.w700, color: kMuted, fontSize: 13)), const SizedBox(width: 8), Expanded(child: Align(alignment: AlignmentDirectional.centerEnd, child: 
          SegmentedButton<String>(segments: [ButtonSegment(value: 'grp', label: Text(Tr.t('للمجموعة'))), ButtonSegment(value: 'me', label: Text(Tr.t('حصتي بس')))], selected: {mine ? 'me' : 'grp'},
            onSelectionChanged: (v) async { S['pmode'] = v.first; await Store.I.save(); })))]),
        const SizedBox(height: 6),
        for (final g in gs) _group(g),
        if (objs(S['units']).any((u) => !truthy(u['g']))) Card(child: ListTile(title: Text(Tr.t('بدون مجموعة')), subtitle: Text('${objs(S['units']).where((u) => !truthy(u['g'])).length} استديو يحتاج ينتقل لمجموعة (افتح الاستديو ← ✎ ← اختار المجموعة)'))),
        const SizedBox(height: 8),
        Center(child: OutlinedButton.icon(onPressed: () => _edit(null), icon: const Icon(Icons.add, size: 18), label: Text(Tr.t('مجموعة جديدة')))),
        const SizedBox(height: 30),
      ]),
    ));
  }

  Widget _group(Obj g) {
    final id = str(g['id']); final cnt = objs(S['units']).where((u) => u['g'] == id).length;
    final t = tot(id); final nm = names(g); final sh = Engine.shares(g);
    final e = Engine(S, WS: id); final cashAll = e.cashNow(); final cashMine = e.cashBase() + e.mvO(0, true);
    final P = pots(id);
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: Surf(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        IcoBox(icon: Icons.groups_rounded, c: const Color(0xFF0891B2), size: 36),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(Priv.on ? '••' : str(g['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
          Text('$cnt ${Tr.t('استديو')} • ${Tr.t('حصتي')} ${str(truthy(g['share']) ? g['share'] : 100)}%', style: const TextStyle(fontSize: 12, color: kMuted)),
        ])),
        PopupMenuButton<String>(icon: const Icon(Icons.more_vert_rounded, color: kMuted), onSelected: (v) { if (v == 'o') { Ws.I.pick(id); if (!widget.inTab) Navigator.pop(context); } else if (v == 'e') { _edit(g); } else if (v == 'n') { _names(g); } else { _del(g); } }, itemBuilder: (_) => [
          PopupMenuItem(value: 'o', child: Text(Tr.t('فتح'))),
          PopupMenuItem(value: 'e', child: Text(Tr.t('تعديل'))),
          PopupMenuItem(value: 'n', child: Text(Tr.t('👥 الأسماء'))),
          PopupMenuItem(value: 'd', child: Text(Tr.t('حذف'), style: const TextStyle(color: kRed))),
        ]),
      ]),
      const Divider(height: 20),
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(Tr.t('الرصيد النقدي'), style: const TextStyle(fontSize: 11.5, color: kMuted)), ptxt(money(S['pmode'] == 'me' ? cashMine : cashAll), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: deep(cashAll < 0 ? kRed : kGreen)))])),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(Tr.t('🤝 فلوس الشراكة'), style: const TextStyle(fontSize: 11.5, color: kMuted)), ptxt(money(t), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: sign(t)))])),
        SizedBox(width: 62, child: MiniBtn(Tr.t('دعم'), Icons.add_rounded, () => _pot(id, 1, str(g['name'])), c: kGreen)),
        const SizedBox(width: 6),
        SizedBox(width: 62, child: MiniBtn(Tr.t('سحب'), Icons.remove_rounded, () => _pot(id, -1, str(g['name'])), c: kTerra)),
      ]),
      const SizedBox(height: 8),
      // 🔁 تحويل فلوس للمجموعة دي: من نقدي مجموعة تانية، أو من فلوسي الخاصة، أو من فلوس شريك/حد تاني
      SizedBox(width: double.infinity, child: MiniBtn(Tr.t('🔁 حوّل فلوس للمجموعة دي'), Icons.swap_horiz_rounded, () => _xfer(g), c: const Color(0xFF0891B2))),
      if (t != 0 && nm.length > 1) Padding(padding: const EdgeInsets.only(top: 6), child: Text([for (var i = 0; i < nm.length; i++) '${nm[i]}: ${money(t * sh[i] / 100)}'].join(' • '), style: const TextStyle(fontSize: 12, color: kMuted))),
      if (P.isNotEmpty) ExpansionTile(tilePadding: EdgeInsets.zero, title: Text('الحركات (${P.length})'), children: [
        for (var i = P.length - 1; i >= 0; i--) Builder(builder: (_) { final x = obj(P[i]) ?? {}; final a = n0(x['a']); return ListTile(dense: true, contentPadding: EdgeInsets.zero,
          title: Text(str(x['w']).isEmpty ? (a > 0 ? Tr.t('دعم مالي') : Tr.t('سحب/صرف')) : str(x['w'])), subtitle: Text(str(x['d'])),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('${a > 0 ? '+' : ''}${money(a)}', style: TextStyle(color: sign(a), fontWeight: FontWeight.bold)),
            IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () async { if (await confirmDlg(context, Tr.t('حذف هذه الحركة؟'))) { P.removeAt(i); await Store.I.save(log: Tr.t('🗑 حذفت حركة من فلوس الشراكة')); } })])); }),
      ]),
    ])));
  }

  /// 🔁 تحويل فلوس لمجموعة: بيزوّد نقدي المجموعة دي (ولو من مجموعة تانية بيقلل نقديها بنفس المبلغ)
  /// بعدها تقدر تفرش أو تدفع دفعات الشركة من نقدي المجموعة زي العادي
  Future<void> _xfer(Obj g) async {
    final dst = str(g['id']), dn = str(g['name']);
    final src = await pickDlg(context, '🔁 الفلوس جاية منين؟ ← «$dn»', [
      for (final x in gs) if (x['id'] != dst) ['g:${x['id']}', 'من نقدي «${str(x['name'])}» (بيتخصم منها)'],
      ['me', Tr.t('💼 من فلوسي الخاصة')],
      ['p', Tr.t('🤝 من فلوس شريك / حد تاني')],
    ], 'me');
    if (src == null || !mounted) return;
    final o = await formDlg(context, '🔁 تحويل لـ «$dn»', [
      if (src == 'p') FieldSpec('x', Tr.t('اسمه')),
      FieldSpec('a', Tr.t('المبلغ'), type: 'n'), FieldSpec('w', Tr.t('علشان إيه؟ (مثلاً: فرش / دفعة شركة)')),
    ]);
    if (o == null) return;
    final a = (double.tryParse(o['a'] ?? '') ?? 0).abs(); if (a == 0) return;
    final av = a == a.roundToDouble() ? a.toInt() : a; final note = (o['w'] ?? '').trim(); final nt = note.isEmpty ? '' : ' — $note';
    final now = DateTime.now().millisecondsSinceEpoch; final ref = Act.uid();
    final adj = (S['adj'] as List?) ?? (S['adj'] = <dynamic>[]);
    String from;
    if (src.startsWith('g:')) {
      final sid = src.substring(2); final sn = str(gs.where((x) => x['id'] == sid).firstOrNull?['name']); from = '«$sn»';
      adj.add({'id': Act.uid(), 'at': now, 'a': -av, 'k': 'xout', 'g': sid, 'ref': ref, 'w': '🔁 تحويل لـ «$dn»$nt'});
    } else if (src == 'me') {
      from = Tr.t('فلوسي الخاصة');
      ((S['tx'] as List?) ?? (S['tx'] = <dynamic>[])).add({'id': Act.uid(), 'k': 'me', 'd': Act.td(), 'w': 'تحويل لـ «$dn» من أموالي الخاصة$nt', 'a': -av, 'c': 'تمويل استديو', 'ref': ref});
    } else {
      final who = (o['x'] ?? '').trim(); from = who.isEmpty ? Tr.t('فلوس حد تاني') : 'فلوس $who';
    }
    adj.add({'id': Act.uid(), 'at': now, 'a': av, 'k': 'xin', 'g': dst, 'ref': ref, if (src == 'p') 'p': (o['x'] ?? '').trim(), 'w': '🔁 تحويل من $from$nt'});
    await Store.I.save(log: '🔁 حوّلت ${money(a)} من $from لـ «$dn»$nt');
    if (mounted) toast(context, '✅ اتحوّل ${money(a)} لـ «$dn»');
  }

  Future<void> _pot(String id, int sign, String gname) async {
    final o = await formDlg(context, '${sign > 0 ? '➕ دعم مالي للشراكة — ' : '➖ سحب/صرف من فلوس الشراكة — '}$gname', [FieldSpec('a', Tr.t('المبلغ'), type: 'n'), FieldSpec('w', Tr.t('البيان (مثلاً: دعم من فلان)')), FieldSpec('d', Tr.t('التاريخ'), type: 'd', v: Act.td())]);
    if (o == null) return; final a = (double.tryParse(o['a'] ?? '') ?? 0).abs(); if (a == 0) return;
    final v = sign * a; pots(id).add({'id': Act.uid(), 'd': (o['d'] ?? '').isEmpty ? Act.td() : o['d'], 'a': v == v.roundToDouble() ? v.toInt() : v, 'w': (o['w'] ?? '').trim()});
    await Store.I.save(log: '🤝 ${sign > 0 ? 'دعم مالي' : 'سحب'} ${money(a)} — $gname');
  }

  Future<void> _names(Obj g) async {
    final o = await formDlg(context, '👥 أسماء الشركاء — ${str(g['name'])}', [FieldSpec('pn', Tr.t('الأسماء مفصولة بفاصلة، أولهم أنت (مثلاً: أسامة، عمرو)'), v: truthy(g['pn']) ? str(g['pn']) : names(g).join(Tr.t('، ')))]);
    if (o == null) return; g['pn'] = o['pn'];
    final c = str(o['pn']).split(RegExp(r'[,،\n]+')).map((x) => x.trim()).where((x) => x.isNotEmpty).length;
    if (c >= 2) { g['n'] = c; if (!truthy(g['custom'])) g['share'] = (10000 / c).round() / 100; }
    await Store.I.save(log: '👥 عدّلت أسماء الشركاء — ${str(g['name'])}');
  }

  Future<void> _edit(Obj? g) async {
    final o = await formDlg(context, g == null ? Tr.t('مجموعة جديدة') : Tr.t('تعديل مجموعة'), [
      FieldSpec('name', Tr.t('اسم المجموعة (مثلاً: مع محمد، أو: وحدي)'), v: g?['name'] ?? ''),
      FieldSpec('n', Tr.t('عدد الشركاء بما فيهم أنت (1 = وحدك • 2 = معك شريك)'), type: 'n', v: g == null ? '1' : str(truthy(g['n']) ? g['n'] : (100 / (truthy(g['share']) ? n(g['share']) : 100)).round().clamp(1, 99))),
      FieldSpec('share', Tr.t('حصتي % (فاضي = بالتساوي، أو اكتب نسبة زي 60)'), type: 'n', v: g != null && truthy(g['custom']) ? str(g['share']) : ''),
    ]);
    if (o == null) return;
    final nn = (double.tryParse(o['n'] ?? '') ?? 1).round().clamp(1, 99); final shv = double.tryParse(o['share'] ?? '') ?? 0; final custom = shv > 0;
    final share = custom ? shv.clamp(1, 100) : (10000 / nn).round() / 100;
    final m = {'name': (o['name'] ?? '').trim().isEmpty ? Tr.t('مجموعة') : o['name']!.trim(), 'n': nn, 'share': share == share.roundToDouble() ? share.toInt() : share, 'custom': custom};
    if (g != null) { g.addAll(m); } else { ((S['groups'] as List?) ?? (S['groups'] = <dynamic>[])).add({'id': 'g${Act.uid()}', ...m}); }
    await Store.I.save(log: g == null ? '📂 مجموعة جديدة: ${m['name']}' : '✏️ عدّلت المجموعة: ${m['name']}');
  }

  Future<void> _del(Obj g) async {
    if (!await confirmDlg(context, Tr.t('هل تريد حذف المجموعة؟ ستبقى استديوهاتها وتتحول إلى "بدون مجموعة".'), ok: Tr.t('حذف'))) return;
    final id = g['id'];
    S['groups'] = gs.where((x) => x['id'] != id).toList();
    for (final u in objs(S['units'])) { if (u['g'] == id) u['g'] = ''; }
    final gc = S['gc']; if (gc is Map) gc.remove(id);
    if (Ws.I.value == id) Ws.I.value = '';
    await Store.I.save(log: '🗑 حذفت مجموعة: ${str(g['name'])}');
  }
}
