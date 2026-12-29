import 'dart:convert';
import 'dart:typed_data';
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
import 'notif.dart' show sendWa, waPhone;
import '../core/build.dart';
import '../core/native.dart';
import '../core/ulist.dart';
import '../core/ctarc.dart';
import '../core/book.dart';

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
    final bk = L == null ? Book.of(Store.I.S, u) : const <Obj>[]; final badge = s.late ? '${s.od} ${Tr.t('متأخر')}' : (s.rented ? Tr.t('مؤجر') : bk.isNotEmpty ? Tr.t('محجوز') : Tr.t('شاغر'));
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
          if (L == null) Text(bk.isNotEmpty ? '🔖 ${Book.name(Store.I.S, u).isEmpty ? Tr.t('محجوز') : 'محجوز لـ ${Book.name(Store.I.S, u)}'} • عربون ${money(Book.sum(Store.I.S, u))}' : Tr.t('فاضية — مفيش مستأجر'), style: const TextStyle(color: kTerra, fontSize: 12, fontWeight: FontWeight.w700)),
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
  /// يفتح على «العقود اللي خلصت» على طول (من الأرشيف)
  final bool old;
  const UnitDetail(this.u, {super.key, this.old = false});
  @override
  State<UnitDetail> createState() => _UnitDetailState();
}

class _UnitDetailState extends State<UnitDetail> {
  @override
  void initState() { super.initState(); Store.I.addListener(_r); if (widget.old) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _oldSheet(); }); }
  void _r() { if (mounted) setState(() {}); }
  @override
  void dispose() { Store.I.removeListener(_r); super.dispose(); }

  Obj get u => Act.unit(str(widget.u['id'])) ?? widget.u;
  /* ───── 🗓 الشكل الجديد (أسامه اختاره 29 ديسمبر 2026): الحالة فوق ← الجاية بزرارها ← بعد كده بالترتيب ← رجوع الفرش ───── */
  static const _mAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'], _mEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _cG = Color(0xFF047857), _cO = Color(0xFFB45309), _cR = Color(0xFFC81E1E), _cB = Color(0xFF1D4ED8), _cV = Color(0xFF7C3AED);
  static String _mo(DateTime d) => (Tr.en ? _mEn : _mAr)[d.month - 1];
  static String _dt(DateTime d) => '${d.day} ${_mo(d)}${UList.days(d).abs() > 300 ? ' ${d.year}' : ''}';
  String get _co => Priv.on ? '••' : (str(u['company']).isEmpty ? Tr.t('الشركة') : str(u['company']));
  String _nm(Obj? L) { final s = str(L?['tenant']); return s.isEmpty ? Tr.t('المستأجر') : s; }
  String _fn(Obj? L) { final s = UList.first(L); return s.isEmpty ? Tr.t('المستأجر') : s; }
  static String _dys(int n) => Tr.en ? '$n day${n == 1 ? '' : 's'}' : n == 1 ? 'يوم' : n == 2 ? 'يومين' : n <= 10 ? '$n أيام' : '$n يوم';

  void _edit() async {
    final ds = [for (final i in objs(u['inst'])) if (truthy(i['p'])) str(i['d'])];
    if (!await lockOk(context, ds) || !mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => UnitEdit(str(u['id']))));
  }
  void _delete() async {
    if (!await confirmDlg(context, Tr.t('هل تريد حذف الاستديو بكل دفعاتها وعقودها ومصاريفها وتمويلها وتأميناته؟ الرصيد النقدي هيرجع زي ما كان قبل ما تضيفه.'), ok: Tr.t('🗑 احذف')) || !mounted) return;
    await Act.delUnit(u, Ws.I.resolve()); if (mounted) Navigator.pop(context);
  }
  void _newLease() { final b = Book.name(Store.I.S, u); Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaseEdit(u, null, pre: b.isEmpty ? null : {'tenant': b}))); }
  /// 🔖 حجز بعربون: بتسجله بإيدك
  Future<void> _book() async {
    final o = await formDlg(context, '🔖 حجز ${str(u['name'])}', [FieldSpec('a', 'العربون (درهم)', type: 'n'), FieldSpec('n', 'اسم اللي حجز (اختياري)'), FieldSpec('d', 'التاريخ', type: 'd', v: Act.td())]);
    if (o == null) return; final a = (double.tryParse(o['a'] ?? '') ?? 0).abs();
    if (a == 0) { if (mounted) toast(context, Tr.t('اكتب المبلغ')); return; }
    Book.add(Store.I.S, u, id: Act.uid(), who: (o['n'] ?? '').trim(), a: a, d: o['d'] ?? '', today: Act.td(), now: Act.now());
    await Store.I.save(log: '🔖 حجز ${str(u['name'])} — عربون ${money(a)}');
    if (mounted) { setState(() {}); toast(context, 'اتحجز، والعربون ${money(a)} دخل الرصيد'); }
  }
  Future<void> _unbook() async {
    final s = money(Book.sum(Store.I.S, u)); final v = await pickDlg(context, 'إلغاء الحجز — العربون $s', [['r', 'رجّعته للعميل (يتشال من الرصيد)'], ['k', 'فضل معايا']], 'r');
    if (v == null) return; Book.cancel(Store.I.S, u, refund: v == 'r'); await Store.I.save(log: '↩️ إلغاء حجز ${str(u['name'])}'); if (mounted) setState(() {});
  }
  Widget _bookBox() {
    final b = Book.of(Store.I.S, u); if (b.isEmpty) return kHakim ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(top: 10), child: _btn('🔖 سجّل حجز بعربون', const Color(0xFFC2410C), _book, solid: false));
    final n = Book.name(Store.I.S, u);
    return Padding(padding: const EdgeInsets.only(top: 12), child: Surf(child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n.isEmpty ? '🔖 محجوز' : '🔖 محجوز لـ $n', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)), Text('عربون ${money(Book.sum(Store.I.S, u))} — هيتخصم من أول إيجار لما تسجّل العقد', style: const TextStyle(color: kMuted, fontSize: 12.5))])),
      if (!kHakim) TextButton(onPressed: _unbook, child: const Text('إلغاء الحجز', style: TextStyle(color: kRed))),
    ])));
  }

  /// شاشة صغيرة من تحت بتتحدّث لوحدها مع أي تعديل
  Future<void> _sheet(String title, List<Widget> Function(BuildContext) kids) => showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: kBg, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(textDirection: Tr.dir, child: ListenableBuilder(listenable: Store.I, builder: (ctx, _) => ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .82), child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(14, 0, 14, 28), children: [
            Padding(padding: const EdgeInsets.only(bottom: 8, right: 4, left: 4), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))), ...kids(ctx),
          ])))));

  void _tenantSheet(String id) => _sheet(Tr.t('المستأجر والعقد'), (ctx) { final k = objs(u['leases']).indexWhere((L) => str(L['id']) == id); return [if (k >= 0) _lease(k, today()) else Text(Tr.t('العقد اتحذف'))]; });
  void _oldSheet() => _sheet(Tr.t('العقود اللي خلصت'), (ctx) { final ls = objs(u['leases']); return [for (var k = ls.length - 1; k >= 0; k--) if (UList.ended(ls[k])) _lease(k, today())]; });
  void _compSheet() => _sheet(Tr.t('عقد الشركة'), (ctx) {
        final o = Engine(Store.I.S, WS: 'all').occ(u); final ins = objs(u['inst']);
        return [
          Surf(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _kv(Tr.t('الشركة'), _co), _kv(Tr.t('من'), '${str(u['start'])} • ${str(u['cm'])} ${Tr.t('شهر')}'),
            _kv(Tr.t('إجمالي الإيجار'), money(truthy(u['total']) ? n(u['total']) : Engine.isumOf(u))), _kv(Tr.t('الأثاث'), money(n0(u['furn']))),
            if ((o['free'] as int) > 0) _kv(Tr.t('🎁 أيام إيجار قبل بداية الشركة'), '${o['free']} يوم = ${money(o['freeVal'] as double)}'),
          ])),
          const SizedBox(height: 10),
          _list([for (var i = 0; i < ins.length; i++) UEv('co', pd(ins[i]['d']), n0(ins[i]['a']), -1, i, null)]),
          GraceBox(u),
        ];
      });
  void _allSheet() => _sheet(Tr.t('كل المواعيد'), (ctx) => [_list(UList.events(u))]);
  void _doneSheet() => _sheet(Tr.t('اللي اتدفع'), (ctx) { final d = UList.done(u); return [Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text(Tr.t('دوس على الدفعة لو عايز تلغي تسجيلها'), style: const TextStyle(color: kMuted, fontSize: 12.5))), if (d.isNotEmpty) _list(d)]; });

  bool _isDone(UEv x) => x.k == 'co' ? truthy(objs(u['inst'])[x.i]['p']) : x.k == 'rent' && Engine.rcv(objs(u['leases'])[x.l]).contains(x.i);
  void _tap(UEv x) { if (x.k == 'end') { _tenantSheet(str(x.L!['id'])); } else if (x.k == 'co') { _inst(x.i); } else { _rent(x.l, x.i, _isDone(x)); } }
  String _evT(UEv x) => x.k == 'rent' ? '${Tr.t('إيجار')} ${_fn(x.L)}' : x.k == 'co' ? '${Tr.t('دفعة')} $_co' : Tr.en ? "${_fn(x.L)}'s contract ends" : 'عقد ${_fn(x.L)} بيخلص';
  (String, bool) _evS(UEv x) {
    if (x.k == 'end') { final d = _depOf(x.L!); final dp = d != null && !truthy(d['r']); return (Tr.t(dp ? (str(d['mode']) == 'chq' ? 'جدّد أو أجّر، ورجّع شيك التأمين' : 'جدّد أو أجّر، ورجّع التأمين الكاش') : 'جدّد أو أجّر'), false); }
    if (_isDone(x)) return (Tr.t('✅ اتدفعت'), true);
    if (x.k == 'co') {
      final nn = '${Tr.t('رقم')} ${x.i + 1} ${Tr.t('من')} ${objs(u['inst']).length}'; final c = UList.cover(u, x.i);
      if (c.ok) { final who = c.who.isEmpty ? Tr.t('الإيجارات') : '${Tr.t('إيجار')} ${c.who}'; return ('✓ $who ${Tr.t('يغطيها')}${c.over >= 1 ? ' ${Tr.t('ويفيض')} ${money(c.over)}' : ''}', true); }
      return (c.est ? '$nn • ${Tr.t('تتغطى لو اتأجر بنفس السعر')}' : nn, false);
    }
    final q = Chq.list(x.L!).where((c) => n0(c['a']) > 0 && (pd(c['d']).difference(x.d).inDays).abs() <= 12).firstOrNull;
    return (q == null ? '${Tr.t('دفعة')} ${x.i + 1} ${Tr.t('من')} ${Engine.months(x.L!)}' : '${Tr.t('شيك')} ${_dt(pd(q['d']))}', false);
  }
  Color _evC(UEv x) => x.k == 'end' ? _cV : !_isDone(x) && UList.days(x.d) < 0 ? _cR : x.k == 'rent' ? const Color(0xFF059669) : _cO;
  Widget _amt(UEv x, double fs, Color c) => Directionality(textDirection: TextDirection.ltr, child: ptxt('${x.k == 'rent' ? '+' : '−'}${moneyRaw(x.a)}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: fs, color: c)));

  Widget _list(List<UEv> l) => Surf(pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Column(children: [for (final (j, x) in l.indexed) _row(x, j == 0, j == l.length - 1)]));
  Widget _row(UEv x, bool top, bool last) {
    final c = _evC(x); final (s, ok) = _evS(x); const ln = Color(0xFFDFE5EC);
    return InkWell(onTap: () => _tap(x), child: IntrinsicHeight(child: Row(children: [
      SizedBox(width: 54, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${x.d.day}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.2)), Text(_mo(x.d), maxLines: 1, style: const TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.3)), if (UList.days(x.d).abs() > 300) Text('${x.d.year}', style: const TextStyle(fontSize: 10.5, color: kMuted, height: 1.2))])),
      SizedBox(width: 24, child: Column(children: [Expanded(child: Container(width: 2, color: top ? Colors.transparent : ln)), Container(width: 14, height: 14, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: c, width: 2)), alignment: Alignment.center, child: Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle))), Expanded(child: Container(width: 2, color: last ? Colors.transparent : ln))])),
      const SizedBox(width: 8),
      Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(_evT(x), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.35)), Text(s, style: TextStyle(fontSize: 12.5, height: 1.35, color: ok ? _cG : kMuted, fontWeight: ok ? FontWeight.w600 : FontWeight.w500))]))),
      if (x.k != 'end') Padding(padding: const EdgeInsetsDirectional.only(start: 6), child: _amt(x, 16.5, c)),
    ])));
  }

  Widget _tt(String t, [String? act, VoidCallback? on]) => Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 6), child: Row(children: [Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5))), if (act != null) InkWell(onTap: on, borderRadius: BorderRadius.circular(8), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), child: Text(act, style: const TextStyle(color: kAc, fontWeight: FontWeight.w700, fontSize: 13))))]));
  Widget _btn(String t, Color c, VoidCallback on, {bool solid = true}) => Material(color: solid ? c : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: c, width: 1.4)), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: on, child: Container(alignment: Alignment.center, padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8), child: Text(t, textAlign: TextAlign.center, style: TextStyle(color: solid ? Colors.white : c, fontWeight: FontWeight.w700, fontSize: 14.5)))));

  Widget _head(Obj? L, bool coming, int late, Map gi) {
    final empty = L == null; final bg = late > 0 ? const Color(0xFF7F1D1D) : empty || coming ? const Color(0xFF7C4A03) : kNavy;
    final pl = late > 0 ? '${Tr.t('متأخر')} ${_dys(late)}' : empty ? Tr.t('فاضي') : coming ? Tr.t('جاي') : Tr.t('مؤجّر'); final pc = late > 0 ? const Color(0xFFEF4444) : empty || coming ? const Color(0xFFD97706) : const Color(0xFF10B981);
    final lines = <String>[]; const sub = TextStyle(color: Color(0xFFD5DFE8), fontSize: 13, height: 1.5);
    if (empty) {
      final g = gi['g'] as int, b = gi['B'] as int, cs = pd(u['start']), ce = addM(cs, n0(u['cm']));
      if (g > 0) lines.add(b > 0 ? '${Tr.t('فاضلك')} ${_dys(b)} ${Tr.t('سماح')} ${Tr.t('من')} $g' : Tr.t('خلصت أيام السماح'));
      lines.add(cs.isAfter(today()) ? '${Tr.t('عقد الشركة بيبدأ')} ${_dt(cs)}' : '${Tr.t('عقد الشركة لحد')} ${_dt(ce)}');
    } else {
      final e = Engine.lend(L), d = _depOf(L), nd = UList.days(e);
      lines.add('${money(n0(L['rent']))} ${Tr.t('في الشهر')} • ${coming ? '${Tr.t('من')} ${_dt(pd(L['start']))}' : '${Tr.t('لحد')} ${_fd(e)}'}');
      lines.add(['${Tr.t('فاضل')} ${_dys(nd)}', if (d != null && !truthy(d['r'])) '${Tr.t('تأمين')} ${Tr.t(str(d['mode']) == 'chq' ? 'شيك' : 'كاش')} ${money(n0(d['a']))}'].join(' • '));
    }
    final ph = empty ? '' : waPhone(L['phone']);
    Widget ic(IconData i, String tip, VoidCallback on) => Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: Tooltip(message: tip, child: Material(color: Colors.white.withOpacity(.13), borderRadius: BorderRadius.circular(11), child: InkWell(borderRadius: BorderRadius.circular(11), onTap: on, child: SizedBox(width: 40, height: 40, child: Icon(i, color: Colors.white, size: 19))))));
    return Material(color: bg, borderRadius: BorderRadius.circular(18), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: empty ? null : () => _tenantSheet(str(L['id'])), child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(empty ? Tr.t('مفيش مستأجر') : _nm(L), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18))), const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2), decoration: BoxDecoration(color: pc, borderRadius: BorderRadius.circular(99)), child: Text(pl, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)))]),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final l in lines) Text(l, style: sub)])),
        if (ph.isNotEmpty) ...[ic(Icons.call_outlined, Tr.t('اتصال'), () async { if (!await Native.openUrl('tel:+$ph') && mounted) toast(context, '+$ph'); }), ic(Icons.chat_outlined, Tr.t('واتساب'), () async { if (!await Native.openUrl('https://wa.me/$ph') && mounted) toast(context, '+$ph'); })]]),
    ]))));
  }

  Widget _next(UEv x) {
    final nd = UList.days(x.d), late = nd < 0, rent = x.k == 'rent'; final c = late ? _cR : rent ? _cG : _cO; final (s, ok) = _evS(x);
    final when = late ? '${Tr.t('كان ميعاده')} ${_dt(x.d)} • ${Tr.t('متأخر')} ${_dys(-nd)}' : nd == 0 ? Tr.t('النهارده') : '${_dt(x.d)} • ${Tr.t('بعد')} ${_dys(nd)}';
    return Container(padding: const EdgeInsets.fromLTRB(14, 11, 14, 13), decoration: BoxDecoration(color: Color.lerp(Colors.white, c, .07), borderRadius: BorderRadius.circular(16), border: Border.all(color: c, width: 1.4)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(when, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12.5)), Text(_evT(x), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, height: 1.5)), Text(s, style: TextStyle(fontSize: 12.5, color: ok ? _cG : kMuted))])), const SizedBox(width: 8), _amt(x, 23, c)]),
      if (!kHakim) Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [
        Expanded(child: _btn(Tr.t(rent ? 'استلمت الإيجار' : 'دفعت للشركة'), rent ? _cG : _cO, () => _tap(x))),
        if (rent && late) ...[const SizedBox(width: 9), Expanded(child: _btn(Tr.t('تذكير واتساب'), _cR, () => sendWa(context, {'u': u['id'], 'k': x.l, 'i': x.i, 'n': nd, 'd': iso(x.d)}), solid: false))],
      ])),
    ]));
  }

  /* ───── 📄 عقد الشركة وعقد العميل، بالباقي من دفعاتهم وتواريخها (أسامه، 29 ديسمبر 2026) ───── */
  static String _fd(DateTime d) => '${d.day} ${_mo(d)} ${d.year}';
  static String _pn(int n) => Tr.en ? '$n payment${n == 1 ? '' : 's'}' : n == 1 ? 'دفعة واحدة' : n == 2 ? 'دفعتين' : n <= 10 ? '$n دفعات' : '$n دفعة';
  static String _mm(double m) { final r = m.round(); if ((m - r).abs() > .07) return '${m.toStringAsFixed(1)} ${Tr.t('شهر')}'; return Tr.en ? '$r month${r == 1 ? '' : 's'}' : r == 1 ? 'شهر' : r == 2 ? 'شهرين' : r <= 10 ? '$r شهور' : '$r شهر'; }
  Widget _ctCard({required IconData ic, required String title, required Color c, required List<(String, String, Color?)> rows, required String restT, required List<UEv> rest, required List<Obj> docs, VoidCallback? onTap}) {
    Widget r(String a, String b, Color? k) => Container(padding: const EdgeInsets.symmetric(vertical: 5), decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFEEF1F5)))), child: Row(children: [Text(a, style: const TextStyle(fontSize: 13, color: kMuted)), const SizedBox(width: 10), Expanded(child: Text(b, textAlign: TextAlign.end, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: k ?? kInk)))]));
    return Padding(padding: const EdgeInsets.only(top: 12), child: Surf(r: 16, pad: const EdgeInsets.fromLTRB(14, 11, 14, 11), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.only(bottom: 7), child: Row(children: [Icon(ic, color: c, size: 20), const SizedBox(width: 7), Expanded(child: Text(title, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 14.5)))]))),
      for (final (a, b, k) in rows) r(a, b, k),
      if (rest.isNotEmpty) Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.fromLTRB(11, 8, 11, 4), decoration: BoxDecoration(color: Color.lerp(Colors.white, c, .06), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(restT, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c)), const SizedBox(height: 3),
        for (final x in rest) InkWell(onTap: () => _tap(x), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text('${_fd(x.d)}${UList.days(x.d) < 0 ? ' • ${Tr.t('متأخر')}' : ''}', style: TextStyle(fontSize: 13.5, color: UList.days(x.d) < 0 ? _cR : kInk))), ptxt(money(x.a), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))]))),
      ])),
      if (docs.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 9), child: _btn(Tr.t('صورة العقد'), c, () => _photos(title, docs), solid: false)),
    ])));
  }

  Widget _coCard() {
    final x = UList.coCard(u); final o = truthy(u['onb']) && objs(u['renHist']).isEmpty; // شغال من قبل البرنامج: المتسجل مش أول العقد
    return _ctCard(ic: Icons.business_rounded, title: Tr.t('عقدك مع الشركة'), c: _cO, onTap: _compSheet, docs: objs(u['docs']), rest: x.rest, restT: '${Tr.t('باقي عليك')} ${_pn(x.rest.length)}: ${money(x.left)}', rows: [
      (Tr.t('الشركة'), _co, null), (Tr.t(o ? 'المدة المتسجلة' : 'المدة'), _mm(x.cm), null), (Tr.t(o ? 'متسجل من' : 'من'), _fd(x.from), null), (Tr.t('لحد'), _fd(x.to), null),
      (Tr.t(o ? 'إجمالي المدة المتسجلة' : 'إجمالي العقد'), money(x.total), null), (Tr.t('في الشهر'), money(x.month), null), (Tr.t('دفعت'), '${money(x.paid)} (${x.paidN} ${Tr.t('من')} ${x.all})', _cG),
    ]);
  }

  Widget _tnCard(int k) {
    final L = objs(u['leases'])[k], x = UList.tnCard(u, k), d = _depOf(L);
    return _ctCard(ic: Icons.person_outline_rounded, title: Tr.t('عقد العميل'), c: _cG, onTap: () => _tenantSheet(str(L['id'])), docs: [for (final q in objs(L['docs'])) if (str(q['k']) == 'ct') q], rest: x.rest, restT: '${Tr.t('باقي ليك')} ${_pn(x.rest.length)}: ${money(x.left)}', rows: [
      (Tr.t('العميل'), _nm(L), null), (Tr.t('المدة'), _mm(x.months), null), (Tr.t('من'), _fd(pd(L['start'])), null), (Tr.t('لحد'), _fd(Engine.lend(L)), null),
      (Tr.t('الإيجار في الشهر'), money(n0(L['rent'])), null), (Tr.t('إجمالي العقد'), money(x.total), null), (Tr.t('قبضت'), '${money(x.paid)} (${x.paidN} ${Tr.t('من')} ${x.all})', _cG),
      if (d != null && !truthy(d['r'])) (Tr.t('التأمين'), '${Tr.t(str(d['mode']) == 'chq' ? 'شيك' : 'كاش')} ${money(n0(d['a']))}', null),
    ]);
  }

  void _photos(String t, List<Obj> docs) => _sheet(t, (ctx) => [for (final q in docs) Padding(padding: const EdgeInsets.only(bottom: 10), child: _DocPic(q, key: ValueKey(str(q['id']) + str(q['t']))))]);

  /// كلمة «المكسب» مابتظهرش غير لما الفرش يرجع كله فعلاً من الإيجار اللي اتقبض (أسامه، 29 ديسمبر 2026)
  Widget _furn(Obj? L, Engine e) {
    final x = e.rcvPUnits().where((q) => (q['u'] as Map)['id'] == u['id']).firstOrNull; final p = e.projU(u); if (x == null) return const SizedBox.shrink();
    final fu = x['fu'] as double, left = x['left'] as double, now = x['p'] as double, back = fu - left; if (fu <= 0 && p == null) return const SizedBox.shrink();
    final loss = now < -.5, wait = !loss && left > .5; final c = loss ? _cR : wait ? _cO : _cG; final pr = p == null ? 0.0 : p['p'] as double;
    final m = L == null ? 0.0 : UList.monthly(Store.I.S, u, L); final k = UList.partners(Store.I.S, u); final each = k > 1 && m > 0 ? ' • ${money(m / k)} ${Tr.t('لكل واحد')}' : '';
    final done = wait ? UList.furnDone(e, u, left) : null;
    final notes = [
      if (L != null) m <= 0 ? '${Tr.t('ناقص')} ${money(-m)} ${Tr.t('كل شهر')}' : '${Tr.t(left > .5 ? 'كل شهر بيروح للفرش' : 'مكسب كل شهر')}: ${money(m)}$each',
      if (wait) done != null ? '${Tr.t('المكسب هيبدأ مع إيجار')} ${_dt(done)}' : p == null ? Tr.t('بيبدأ يرجع من أول إيجار') : '${Tr.t('بعد العقود المتسجلة هيفضل من الفرش')} ${money(p['left'] as double)}',
      if (p != null && pr > .5) '${Tr.t('المكسب المتوقع لآخر العقود المتسجلة')}: ${money(pr)}',
      if (pr < -.5) '${Tr.t('العقود المتسجلة ناقصة عن تكلفة الاستديو')} ${money(-pr)}',
    ];
    return Padding(padding: const EdgeInsets.only(top: 12), child: Surf(r: 16, color: Color.lerp(Colors.white, c, .06), border: c.withOpacity(.22), pad: const EdgeInsets.fromLTRB(14, 11, 14, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(wait ? Icons.chair_outlined : loss ? Icons.trending_down_rounded : Icons.trending_up_rounded, color: c, size: 20), const SizedBox(width: 7), Expanded(child: Text(Tr.t(loss ? 'خسارة لحد النهارده' : wait ? 'الفرش لسه بيرجع' : 'المكسب لحد النهارده'), style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 14))), if (!wait) Text(money(now), style: TextStyle(color: deep(c), fontWeight: FontWeight.w800, fontSize: 18))]),
      if (fu > 0) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(minHeight: 10, value: (back / fu).clamp(0, 1).toDouble(), color: c, backgroundColor: const Color(0xFFE2E8F0)))),
      if (fu > 0) Row(children: [Expanded(child: Text(left <= .5 ? '${Tr.t('الفرش رجع كله')} (${money(fu)})' : back > .5 ? '${Tr.t('رجع')} ${money(back)} ${Tr.t('من')} ${money(fu)}' : '${Tr.t('لسه ما رجعش حاجة')} ${Tr.t('من')} ${money(fu)}', style: const TextStyle(fontSize: 13))), if (left > .5) Text('${Tr.t('فاضل')} ${money(left)}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: deep(c)))]),
      if (notes.isNotEmpty) const SizedBox(height: 6),
      for (final t in notes) Text(t, style: const TextStyle(fontSize: 13, color: kMuted, height: 1.6)),
    ])));
  }

  Widget _minR() {
    final m = UList.minRent(Store.I.S, u); if (m == null) return const SizedBox.shrink();
    Widget r(String l, String v, Color c, bool ln) => Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(border: ln ? const Border(bottom: BorderSide(color: Color(0xFFEEF1F5))) : null), child: Row(children: [Expanded(child: Text(l, style: const TextStyle(color: Color(0xFF475569)))), Text(v, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: c))]));
    final f = m.$2 > m.$1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_tt(Tr.t('عشان تأجّره')), Surf(r: 16, pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 3), child: Column(children: [
      r(Tr.t('أقل إيجار يغطي الشركة'), money(m.$1), kInk, true), if (f) r(Tr.t('عشان الفرش يرجع خلال العقد'), money(m.$2), _cG, true), r(Tr.t('أي زيادة فوق كده'), Tr.t('مكسب'), kInk, false),
    ]))]);
  }

  @override
  Widget build(BuildContext context) {
    final e = Engine(Store.I.S, WS: 'all'); final ls = objs(u['leases']), ac = UList.active(u), t = today();
    final cur = ac.where((k) => !pd(ls[k]['start']).isAfter(t)).firstOrNull ?? ac.firstOrNull; final L = cur == null ? null : ls[cur]; final coming = L != null && pd(L['start']).isAfter(t);
    final ev = UList.events(u), money_ = ev.where((x) => x.k != 'end').toList();
    final lr = money_.where((x) => x.k == 'rent' && UList.days(x.d) < 0).firstOrNull; final nx = L == null ? null : lr ?? money_.firstOrNull;
    final rest = ev.where((x) => !identical(x, nx)).toList(); final dn = UList.done(u).length, old = ls.where(UList.ended).length;
    final full = Priv.un(u['name']); final m = RegExp(r'^(.*?)\s*\((.+)\)\s*$').firstMatch(full); final g = objs(Store.I.S['groups']).where((x) => x['id'] == u['g']).firstOrNull; final sub = [if (m != null) m[2]!, if (g != null && !Priv.on) str(g['name'])].join(' • ');
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(m == null ? full : m[1]!, maxLines: 1, overflow: TextOverflow.ellipsis), if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: kMuted, fontWeight: FontWeight.w500))]), actions: [
        PopupMenuButton<String>(onSelected: (v) { switch (v) { case 'edit': _edit(); case 'comp': _compSheet(); case 'old': _oldSheet(); case 'new': _newLease(); case 'del': _delete(); } }, itemBuilder: (_) => [
          PopupMenuItem(value: 'edit', child: Text(Tr.t('تعديل الاستديو'))), PopupMenuItem(value: 'comp', child: Text(Tr.t('عقد الشركة وأيام السماح'))),
          if (old > 0) PopupMenuItem(value: 'old', child: Text('${Tr.t('العقود اللي خلصت')} ($old)')), PopupMenuItem(value: 'new', child: Text(Tr.t('عقد مستأجر جديد'))),
          PopupMenuItem(value: 'del', child: Text(Tr.t('حذف الاستديو'), style: const TextStyle(color: kRed))),
        ])]),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 28), children: [
        RenBox(u, () { if (mounted) setState(() {}); }),
        _head(L, coming, lr == null ? 0 : -UList.days(lr.d), e.gi(u)),
        if (L == null) ...[_minR(), if (!kHakim) Padding(padding: const EdgeInsets.only(top: 12), child: _btn('+ ${Tr.t('عقد مستأجر جديد')}', kAc, _newLease)), _bookBox()],
        if (nx != null) ...[_tt(Tr.t(lr != null ? 'لازم يتحصّل' : 'الجاية'), dn > 0 ? '${Tr.t('اللي اتدفع')} ($dn)' : null, _doneSheet), _next(nx)],
        if (rest.isNotEmpty) ...[_tt(Tr.t(L == null ? 'عليك' : 'بعد كده'), rest.length > 3 || nx == null ? Tr.t('كل المواعيد') : null, _allSheet), _list(rest.take(3).toList())],
        if (nx == null && dn > 0) Align(alignment: AlignmentDirectional.centerStart, child: TextButton(onPressed: _doneSheet, child: Text('${Tr.t('اللي اتدفع')} ($dn)'))),
        _coCard(), for (final k in ac) _tnCard(k),
        _furn(L, e),
        if (L != null && !kHakim) Padding(padding: const EdgeInsets.only(top: 12), child: _btn('+ ${Tr.t('عقد مستأجر جديد')}', kAc, _newLease, solid: false)),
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

  Widget _kv(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Flexible(child: Text('$k: ', style: const TextStyle(color: kMuted))), Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.bold)))]));
}

/// صورة عقد محفوظة: جوه البيانات (data:) أو ملف في files/ بيتجاب من النت
class _DocPic extends StatefulWidget {
  final Obj q; const _DocPic(this.q, {super.key});
  @override
  State<_DocPic> createState() => _DocPicState();
}

class _DocPicState extends State<_DocPic> {
  late final Future<Uint8List?> f = _get();
  Future<Uint8List?> _get() async { final d = str(widget.q['d']); if (d.startsWith('data:')) { try { return base64Decode(d.substring(d.indexOf(',') + 1)); } catch (_) { return null; } } return CtArc.img('${str(widget.q['id'])}.jpg'); }
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(future: f, builder: (_, s) => s.connectionState != ConnectionState.done ? const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
      : s.data == null ? Padding(padding: const EdgeInsets.all(24), child: Text(Tr.t('الصورة ما اتفتحتش. اتأكد من النت وجرب تاني.'), textAlign: TextAlign.center))
      : ClipRRect(borderRadius: BorderRadius.circular(12), child: InteractiveViewer(maxScale: 5, child: Image.memory(s.data!, fit: BoxFit.fitWidth))));
}
