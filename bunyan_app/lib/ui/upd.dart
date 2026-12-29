import 'dart:ui' as ui;
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'i18n.dart';
import 'package:flutter/foundation.dart' show compute;
import '../core/solid.dart';
import '../core/upd.dart';
import '../core/js.dart';
import '../core/native.dart';
import 'theme.dart';
import 'dialogs.dart';
import 'aiimg.dart';

/// 📢 الأبديت — نفس تبويب بنيان القديم: ملخص + ابعت الصورة + 4 أزرار + معاينة + 6 كروت (الفلل، الأعمدة، الأرقام، الكلام، الأسعار، تعديل حر)
class UpdPage extends StatefulWidget {
  final bool inTab;
  const UpdPage({super.key, this.inTab = false});
  @override
  State<UpdPage> createState() => _UpdState();
}

const _G = Color(0xFF0B3B2C), _G2 = Color(0xFF1E8A57), _RD = Color(0xFFC81E1E);
const _cols = [['fl', 'الدور FLOOR'], ['fn', 'رقم الشقة FLAT'], ['ty', 'النوع TYPE'], ['pay', 'الدفعات / السعر'], ['mo', 'الشهري MONTHLY'], ['nt', 'الملاحظات NOTES']];

List<List<String>> _allCols(Map d) => [..._cols, for (final c in objs(d['cc'])) ['c_${c['id']}', str(c['h']).isEmpty ? 'عمود جديد' : str(c['h'])]];
List<String> _colOrder(Map d) {
  final ac = _allCols(d).map((c) => c[0]).toList();
  final o = [for (final k in lst(d['order'])) if (ac.contains('$k')) '$k'];
  for (final k in ac) { if (!o.contains(k)) o.add(k); }
  return o;
}
Map<String, dynamic> _m(Map d, String k) => (d[k] is Map<String, dynamic>) ? d[k] as Map<String, dynamic> : (d[k] = <String, dynamic>{});
String _lb(Map d, String k, String def) { final v = str(obj(d['lab'])?[k]).trim(); return v.isEmpty ? def : v; }
const _tbDef = {'tbT': 'Furnished Units', 'tbTa': 'وحدات مفروشة', 'tbHead': 'New Riyadh', 'tbAr': '', 'tbEn': 'The contract includes water, electricity & maintenance', 'tbName': 'Mr. Abd Elhakeem', 'tbPh': '0528091984'};
/// الشقق الفاضية (الغير مفروشة) ليها كلامها: العنوان «الوحدات المتاحة» ومفيش سطر عقد إلا لو اتكتب
final _tbDefU = {..._tbDef, 'tbT': 'Available Units', 'tbTa': 'الوحدات المتاحة', 'tbHead': 'New Riyadh City', 'tbEn': ''};
String _tbS(Map d, String k, [String mode = 'f']) { final v = str(d[k]).trim(); return v.isEmpty ? (mode == 'u' ? _tbDefU : _tbDef)[k]! : v; }
String _tbHead(Map d, [String mode = 'f']) => _tbS(d, 'tbHead', mode);
List<String> _phs(Map d) => [d['phone'], ...lst(d['phones'])].map((x) => str(x).replaceAll('​', '').trim()).where((x) => x.isNotEmpty).toList();

class _UpdState extends State<UpdPage> {
  String mode = 'u'; Map<String, dynamic>? d; bool busy = true, prev = false; String msg = '';
  final key = GlobalKey();
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() => busy = true); final x = await Upd.pull(mode); if (!mounted) return; setState(() { d = x; busy = false; }); }
  Future<void> _save([String? m]) async {
    setState(() {});
    final ok = await Upd.save(mode, d!);
    if (mounted) setState(() => msg = ok ? '☁️ اتحفظ واتزامن' : '💾 اتحفظ على الموبايل');
    if (m != null && mounted) toast(context, m);
  }

  int get _tot => objs(d!['villas']).fold(0, (s, v) => s + objs(v['units']).length);
  int get _bk => objs(d!['villas']).fold(0, (s, v) => s + objs(v['units']).where((a) => truthy(a['booked'])).length);

  @override
  Widget build(BuildContext context) {
    final D = d;
    final body = busy || D == null ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(10, 10, 10, 90), children: [
          _head(D),
          _villasSec(D),
          const SizedBox(height: 14),
          const Padding(padding: EdgeInsets.fromLTRB(6, 0, 6, 8), child: Text('⚙️ إعدادات الصورة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: kInk))),
          _tiles(D),
        ]));
    if (widget.inTab) return Directionality(textDirection: Tr.dir, child: body);
    return Directionality(textDirection: Tr.dir, child: Scaffold(appBar: AppBar(title: const Text('📢 الأبديت')), body: body));
  }

  /* ───── الكارت اللي فوق ───── */
  Widget _head(Map<String, dynamic> D) {
    final tot = _tot, bk = _bk;
    Widget pill(String t, Color bg, Color fg) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: fg.withOpacity(.25))), child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg)));
    Widget ic(String e, String t, VoidCallback on, {bool sel = false}) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: InkWell(borderRadius: BorderRadius.circular(14), onTap: on, child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7), decoration: BoxDecoration(color: sel ? const Color(0xFFE8F5EE) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: sel ? _G2 : kBd)),
          child: Column(children: [Text(e, style: const TextStyle(fontSize: 16)), const SizedBox(height: 1), Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))])))));
    return BCard(c: const Color(0xFF2563EB), title: '📢 الأبديت', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (final o in const [['u', '🏢 غير مفروش'], ['f', '🛋 مفروش']]) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () { if (mode != o[0]) { mode = o[0]; prev = false; _load(); } },
          child: Container(padding: const EdgeInsets.symmetric(vertical: 7), alignment: Alignment.center, decoration: BoxDecoration(color: mode == o[0] ? _G : Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: mode == o[0] ? _G : kBd)),
            child: Text(o[1], style: TextStyle(fontWeight: FontWeight.w900, color: mode == o[0] ? Colors.white : kInk)))))),
      ]),
      const SizedBox(height: 10),
      Text('صورة الجدول — ${_tbHead(D, mode)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: kNavy)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6, children: [
        pill('🏡 ${objs(D['villas']).length} فيلا', const Color(0xFFFFFBEB), const Color(0xFF92400E)),
        pill('🚪 $tot شقة', const Color(0xFFF8FAFC), const Color(0xFF334155)),
        pill('✅ ${tot - bk} متاحة', const Color(0xFFF0FDF4), const Color(0xFF15803D)),
        if (bk > 0) pill('🔒 $bk محجوزة', const Color(0xFFFFF7ED), const Color(0xFFC2410C)),
      ]),
      const SizedBox(height: 10),
      FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1D5FD1), minimumSize: const Size.fromHeight(42), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: _shareImg, icon: const Icon(Icons.send_rounded, size: 18), label: const Text('ابعت الصورة على الواتساب', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
      const SizedBox(height: 8),
      Row(children: [
        ic('👀', prev ? 'اخفي الصورة' : 'شوف الصورة', () => setState(() => prev = !prev), sel: prev),
        ic('💾', 'احفظ', _saveImg),
        ic('💬', 'ابعت نص', () => Share.share(Upd.txt(D))),
        ic('👥', truthy(D['gname']) ? '✓ ${D['gname']}' : 'الجروب', _group, sel: truthy(D['gname'])),
      ]),
      if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(msg, style: const TextStyle(color: kMuted, fontSize: 11.5))),
      // المعاينة: الصورة نفسها (بتتعمل منها الصورة اللي بتتبعت)
      Offstage(offstage: !prev, child: Padding(padding: const EdgeInsets.only(top: 10), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: FittedBox(child: RepaintBoundary(key: key, child: Upd.tpl(D) == 'tb' ? UpdTable(D, empty: mode == 'u', onText: _quick, onZone: _quickZone, onPhoto: _photo, onVilla: (v) async { await _editVilla(v); await _save(); }, onUnit: (v, a) async { await _editUnit(v, a); await _save(); }) : UpdPoster(D, mode)))))),
      if (prev) const Padding(padding: EdgeInsets.only(top: 6), child: Text('👆 دوس على أي كلمة في الصورة تغيّرها', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 12))),
    ]));
  }

  /// 👆 تعديل من الصورة نفسها: دوسة على الكلمة تفتح خانتها بس
  Future<void> _quick(List<String> ks) async {
    const nm = {'tbT': 'العنوان (إنجليزي)', 'tbTa': 'العنوان (عربي)', 'tbHead': 'اسم المنطقة', 'tbAr': 'سطر العقد بالعربي (فاضي = مش هيظهر)', 'tbEn': 'سطر العقد بالإنجليزي', 'tbName': 'الاسم', 'tbPh': 'الرقم'};
    final o = await formDlg(context, ks.length == 1 ? 'غيّر ${nm[ks.first]}' : 'غيّر الكلام', [for (final k in ks) FieldSpec(k, nm[k]!, v: _tbS(d!, k, mode))]);
    if (o == null) return;
    for (final k in ks) { d![k] = (o[k] ?? '').trim(); }
    await _save('✅ اتغيّر');
  }
  Future<void> _quickZone(String zone, List<Map> vs) async {
    final o = await formDlg(context, 'غيّر رقم الحوض', [FieldSpec('z', 'رقم الحوض (مثال: Zone 16)', v: zone)]);
    if (o == null) return;
    for (final v in vs) { v['zone'] = (o['z'] ?? '').trim(); }
    await _save('✅ اتغيّر');
  }

  /// 🖼 صورة الفيلا: من الموبايل أو الكاميرا، أو شيلها
  Future<void> _photo(Map<String, dynamic> v) async {
    final has = Upd.photo(v) != null;
    final how = await showModalBottomSheet<String>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: SafeArea(child: Wrap(children: [
      ListTile(leading: const Icon(Icons.photo_library), title: const Text('اختار من صور الموبايل'), onTap: () => Navigator.pop(ctx, 'gal')),
      ListTile(leading: const Icon(Icons.photo_camera), title: const Text('صوّر دلوقتي'), onTap: () => Navigator.pop(ctx, 'cam')),
      if (has) ListTile(leading: const Icon(Icons.delete_outline, color: kRed), title: const Text('شيل الصورة', style: TextStyle(color: kRed)), onTap: () => Navigator.pop(ctx, 'del')),
    ]))));
    if (how == null) return;
    if (how == 'del') { v['img'] = ''; await _save('اتشالت الصورة'); return; }
    try {
      final x = await ImagePicker().pickImage(source: how == 'cam' ? ImageSource.camera : ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 88);
      if (x == null) return;
      final b = Upd.shrink(await x.readAsBytes());
      if (b == null) { if (mounted) toast(context, '⚠️ الصورة دي مش مدعومة — جرّب صورة تانية'); return; }
      v['img'] = b; prev = true;
      await _save('✅ الصورة اتحطت في الأبديت');
    } catch (e) { if (mounted) toast(context, '⚠️ مقدرتش أفتح الصور/الكاميرا: $e'); }
  }

  /* ───── الكروت الستة ───── */
  Widget _tiles(Map<String, dynamic> D) {
    final P = Upd.PM(D);
    Widget t(String ic, String title, String big, String sub, Color c, VoidCallback on, {bool sm = false}) => InkWell(onTap: on, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Container(width: 34, height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: c.withOpacity(.11), borderRadius: BorderRadius.circular(10)), child: Text(ic, style: const TextStyle(fontSize: 16))),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: kMuted)),
            ])),
            const SizedBox(width: 8),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 120), child: Text(big, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: c))),
            const Icon(Icons.chevron_left_rounded, color: kMuted, size: 20),
          ]),
        ));
    final L = [
      t('🖼', 'صورة بالذكاء الاصطناعي', 'ولّد', 'صورة واقعية لبوست أو إعلان', const Color(0xFFDB2777), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiImgPage()))),
      t('📞', 'أرقام التواصل', _phs(D).isEmpty ? 'ضيف رقم' : _phs(D).first, '${_phs(D).length} رقم', const Color(0xFF0284C7), _phones),
      t('🔤', 'كلام الصورة', Upd.tpl(D) == 'tb' ? _tbHead(D, mode) : str(D['title']), 'العنوان • التاريخ • التأمين', const Color(0xFFD97706), _texts, sm: true),
      t('⚙️', 'الأسعار والدفعات', P['m'] == 'sep' ? 'دفعات منفصلة' : P['m'] == 'range' ? 'من دفعة لكذا' : 'سعر ثابت', 'نظام الدفعات والإيجار', const Color(0xFF475569), _prices, sm: true),
      t('📊', 'تعديل حر', 'زي الإكسيل', 'كل الشقق في جدول واحد', const Color(0xFF2563EB), _grid, sm: true),
      t('🗄', 'الأرشيف', objs(D['arc']).isEmpty ? 'فاضي' : '${objs(D['arc']).length}', 'الفلل والشقق اللي شيلتها — ترجّعها منه', const Color(0xFF7C3AED), _archive),
    ];
    return Surf(pad: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [for (var i = 0; i < L.length; i++) ...[if (i > 0) const Divider(height: 1, indent: 56, endIndent: 12), L[i]]]));
  }

  /* ───── 🏡 الفلل — كل فيلا في كارت لوحدها ───── */
  Widget _villasSec(Map<String, dynamic> D) {
    final V = objs(D['villas']);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.fromLTRB(6, 0, 2, 6), child: Row(children: [
        const Text('🏡 الفلل', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: kInk)),
        const SizedBox(width: 6),
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFE8F5EE), borderRadius: BorderRadius.circular(99)), child: Text('${V.length}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: _G2))),
        const Spacer(),
        TextButton.icon(onPressed: () async { await _editVilla(null); if (mounted) setState(() {}); await _save(); }, icon: const Icon(Icons.add_rounded, size: 18), label: const Text('فيلا', style: TextStyle(fontWeight: FontWeight.w800))),
      ])),
      if (V.isEmpty) Surf(onTap: () async { await _editVilla(null); if (mounted) setState(() {}); await _save(); }, child: const Text('مفيش فلل لسه — دوس هنا وضيف أول فيلا', textAlign: TextAlign.center, style: TextStyle(color: kMuted))),
      for (final v in V) Padding(padding: const EdgeInsets.only(bottom: 10), child: _villaCard(v)),
    ]);
  }

  Widget _villaCard(Map<String, dynamic> v) {
    final U = objs(v['units']); final nb = U.where((a) => truthy(a['booked'])).length; final av = U.length - nb;
    Widget chip(String t, Color bg, Color fg) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)), child: Text(t, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: fg)));
    return Surf(pad: EdgeInsets.zero, onTap: () { _openV = str(v['id']); _villas(); }, child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(width: 5, decoration: const BoxDecoration(color: _G2, borderRadius: BorderRadiusDirectional.horizontal(start: Radius.circular(18)))),
      Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_vt(v), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: _G)),
            if (truthy(v['area'])) Text('📍 ${v['area']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: kMuted)),
          ])),
          InkWell(borderRadius: BorderRadius.circular(10), onTap: () => _photo(v), child: Upd.photo(v) != null
              ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(Upd.photo(v)!, width: 58, height: 38, fit: BoxFit.cover))
              : Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7), decoration: BoxDecoration(color: const Color(0xFFE8F5EE), borderRadius: BorderRadius.circular(10)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_a_photo_outlined, size: 15, color: _G2), SizedBox(width: 5), Text('صورة الفيلا', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _G2))]))),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_left_rounded, color: kMuted, size: 20),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          chip('🚪 ${U.length} شقة', const Color(0xFFF1F5F9), const Color(0xFF334155)),
          if (av > 0) chip('✅ $av متاحة', const Color(0xFFDCFCE7), const Color(0xFF15803D)),
          if (nb > 0) chip('🔒 $nb محجوزة', const Color(0xFFFFEDD5), const Color(0xFFC2410C)),
        ]),
        if (U.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Divider(height: 1)),
        for (final a in U) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [
          CircleAvatar(radius: 12, backgroundColor: truthy(a['booked']) ? const Color(0xFF9AA5A0) : _G, child: Text(str(a['no']).isEmpty ? '—' : str(a['no']), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900))),
          const SizedBox(width: 8),
          Expanded(child: Text('${Upd.typeAr(a)} • ${Upd.lab(Upd.FL, a['floor'], 1)}${truthy(a['hide']) ? ' (مخفية)' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: truthy(a['booked']) || truthy(a['hide']) ? kMuted : kInk))),
          if (truthy(a['booked'])) const Text('محجوزة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFC2410C)))
          else if (n0(a['mo']) > 0) Text('${Upd.nf(a['mo'])} شهري', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: _RD)),
        ])),
      ]))),
    ])));
  }

  /// صفحة كاملة للتعديل (بتتحدّث مع كل تغيير)
  Future<void> _page(String title, Widget Function(StateSetter ss) build, {Widget? fab}) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, ss) => Scaffold(
        appBar: AppBar(title: Text(title)), floatingActionButton: fab, body: build(ss))))))
      .then((_) { if (mounted) setState(() {}); });

  /* ───── 🏡 الفلل والشقق ───── */
  String? _openV;
  Future<void> _villas() => _page('🏡 الفلل والشقق', (ss) {
        final D = d!; final V = objs(D['villas']);
        Future<void> up() async { ss(() {}); await _save(); }
        return ListView(padding: const EdgeInsets.fromLTRB(10, 10, 10, 90), children: [
          for (var vi = 0; vi < V.length; vi++) Builder(builder: (_) {
            final v = V[vi]; final U = objs(v['units']); final nb = U.where((a) => truthy(a['booked'])).length; final open = _openV == v['id'];
            return Card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ListTile(onTap: () => ss(() => _openV = open ? null : str(v['id'])), title: Text('🏡 ${_vt(v)}', style: const TextStyle(fontWeight: FontWeight.w900)), subtitle: Text('${U.length} شقة${nb > 0 ? ' • $nb محجوزة' : ''}${truthy(v['area']) ? ' • ${v['area']}' : ''}'), trailing: Icon(open ? Icons.expand_less : Icons.expand_more)),
              if (open) ...[
                Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Wrap(spacing: 6, runSpacing: 6, children: [
                  FilledButton.tonal(onPressed: () async { await _editUnit(v, null); up(); }, child: const Text('➕ شقة')),
                  OutlinedButton(onPressed: () async { await _editVilla(v); up(); }, child: const Text('✎ الفيلا')),
                  OutlinedButton(onPressed: () async { await _photo(v); ss(() {}); }, child: const Text('🖼 الصورة')),
                  if (truthy(v['loc'])) OutlinedButton(onPressed: () => Native.openUrl(str(v['loc'])), child: const Text('📍 اللوكيشن')),
                  if (vi > 0) OutlinedButton(onPressed: () { final L = D['villas'] as List; final x = L.removeAt(vi); L.insert(vi - 1, x); up(); }, child: const Text('⬆ فوق')),
                  OutlinedButton(onPressed: () { Upd.arcVilla(D, v); up(); toast(context, '🗄 «${_vt(v)}» راحت الأرشيف — ترجّعها منه في أي وقت'); }, child: const Text('🗄 للأرشيف')),
                ])),
                if (truthy(v['note'])) Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 0), child: Text('📝 ${v['note']}', style: const TextStyle(color: kMuted, fontSize: 12))),
                for (var ui = 0; ui < U.length; ui++) Builder(builder: (_) {
                  final a = U[ui]; final pr = Upd.cols(D).where((x) => x['mo'] != 1 && truthy((x['v'] as Function)(a))).map((x) => Upd.nf((x['v'] as Function)(a))).firstOrNull;
                  final sub = [if (truthy(a['mo'])) '${Upd.nf(a['mo'])} شهري', if (pr != null) '$pr سنوي', if (truthy(a['note'])) '📝 ${a['note']}'];
                  return Container(
                    margin: const EdgeInsets.fromLTRB(8, 6, 8, 0), padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: truthy(a['booked']) ? const Color(0xFFFFF7ED) : const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: kBd)),
                    child: Row(children: [
                      CircleAvatar(radius: 15, backgroundColor: _G, child: Text(str(a['no']).isEmpty ? '—' : str(a['no']), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900))),
                      const SizedBox(width: 8),
                      Expanded(child: InkWell(onTap: () async { await _editUnit(v, a); up(); }, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${Upd.typeAr(a)} • ${Upd.lab(Upd.FL, a['floor'], 1)}${truthy(a['hide']) ? ' (مخفية)' : ''}', style: TextStyle(fontWeight: FontWeight.w800, color: truthy(a['hide']) ? kMuted : kInk)),
                        if (sub.isNotEmpty) Text(sub.join(' • '), style: const TextStyle(fontSize: 11.5, color: kMuted)),
                      ]))),
                      InkWell(borderRadius: BorderRadius.circular(99), onTap: () { a['booked'] = !truthy(a['booked']); up(); toast(context, truthy(a['booked']) ? 'اتعلّمت BOOKED' : 'رجعت متاحة'); },
                        child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: truthy(a['booked']) ? const Color(0xFFFFEDD5) : const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(99)),
                          child: Text(truthy(a['booked']) ? '🔒 محجوزة' : '✅ متاحة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: truthy(a['booked']) ? const Color(0xFFC2410C) : const Color(0xFF15803D))))),
                      PopupMenuButton<String>(icon: const Icon(Icons.more_horiz), onSelected: (x) async {
                        if (x == 'ed') { await _editUnit(v, a); }
                        if (x == 'hd') { a['hide'] = !truthy(a['hide']); }
                        if (x == 'del') { Upd.arcUnit(D, v, a); toast(context, '🗄 الشقة ${str(a['no'])} راحت الأرشيف'); }
                        up();
                      }, itemBuilder: (_) => [
                        const PopupMenuItem(value: 'ed', child: Text('✎ عدّل الشقة')),
                        PopupMenuItem(value: 'hd', child: Text(truthy(a['hide']) ? '👁 اظهرها في الصورة' : '🙈 اخفيها من الصورة مؤقتاً')),
                        const PopupMenuItem(value: 'del', child: Text('🗄 شيلها للأرشيف')),
                      ]),
                    ]),
                  );
                }),
                const SizedBox(height: 10),
              ],
            ]));
          }),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: FilledButton(onPressed: () async { await _editVilla(null); up(); }, child: const Text('➕ فيلا'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: () { D['hideBooked'] = !truthy(D['hideBooked']); up(); }, child: Text(truthy(D['hideBooked']) ? '👁 أظهر المحجوز' : '🙈 اخفي المحجوز'))),
          ]),
        ]);
      });

  Future<void> _editVilla(Map<String, dynamic>? v) async {
    final x = v ?? {};
    final o = await formDlg(context, v == null ? 'فيلا جديدة' : 'الفيلا', [
      FieldSpec('name', 'اسم الفيلا ورقمها (مثال: VILLA AL RASHED 44)', v: str(x['name'])), FieldSpec('zone', 'رقم الحوض (مثال: Zone 16) — الفلل اللي في نفس الحوض بتتجمع في كارت واحد', v: str(x['zone'])), FieldSpec('vno', 'رقم الفيلا (Villa No) — بيظهر على الشمال — فاضي = آخر رقم في الاسم', v: str(x['vno'])), FieldSpec('area', 'المنطقة (مثال: Al Shamkha South)', v: str(x['area'])),
      FieldSpec('loc', 'لينك اللوكيشن (جوجل ماب ← مشاركة ← نسخ الرابط)', v: str(x['loc'])), FieldSpec('note', 'ملاحظة على الفيلا (تظهر في الصورة)', v: str(x['note'])),
    ]);
    if (o == null) return;
    if ((o['name'] ?? '').trim().isEmpty && v == null) { if (mounted) toast(context, 'اكتب اسم الفيلا'); return; }
    final t = v ?? <String, dynamic>{'id': Upd.uid(), 'units': <dynamic>[]};
    for (final k in ['name', 'zone', 'vno', 'area', 'loc', 'note']) { t[k] = (o[k] ?? '').trim(); }
    if (v == null) { (d!['villas'] as List).add(t); _openV = str(t['id']); }
  }

  /// شقة: كل الخانات في شاشة واحدة
  Future<void> _editUnit(Map<String, dynamic> v, Map<String, dynamic>? a0) async {
    final D = d!; final P = Upd.PM(D); final a = a0 ?? <String, dynamic>{'floor': 'G', 'type': 'st', 'furn': mode == 'f'};
    var fl = str(a['floor']).isEmpty ? 'G' : str(a['floor']), ty = str(a['type']).isEmpty ? 'st' : str(a['type']);
    var furn = truthy(a['furn']), bk = truthy(a['booked']), hd = truthy(a['hide']), nw = truthy(a['nw']);
    final c = {for (final k in ['no', 'tx', 'price', 'mo', 'note', 'desc', 'p1', 'p2', 'p3', 'p4']) k: TextEditingController(text: str(a[k]) == '0' ? '' : str(a[k]))};
    InputDecoration dec(String l) => InputDecoration(labelText: l, border: const OutlineInputBorder(), isDense: true);
    final n = P['n'] as int;
    final ok = await showDialog<bool>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, ss) => AlertDialog(
      title: Text(a0 == null ? 'شقة في ${_vt(v)}' : 'الشقة ${str(a['no'])}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(value: fl, decoration: dec('الدور'), items: [for (final f in Upd.FL) DropdownMenuItem(value: f[0], child: Text(f[1]))], onChanged: (x) => ss(() => fl = x!))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: c['no'], decoration: dec('رقم الشقة'))),
        ]),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: Upd.TY.any((t) => t[0] == ty) ? ty : 'st', decoration: dec('النوع'), items: [for (final t in Upd.TY) DropdownMenuItem(value: t[0], child: Text(t[1]))], onChanged: (x) => ss(() => ty = x!)),
        if (ty == 'x') Padding(padding: const EdgeInsets.only(top: 8), child: TextField(controller: c['tx'], decoration: dec('اكتب النوع (بالإنجليزي)'))),
        const SizedBox(height: 8),
        if (P['m'] == 'sep') for (var i = 1; i <= n; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: TextField(controller: c['p$i'], keyboardType: TextInputType.number, decoration: dec('السعر السنوي على ${i == 1 ? 'دفعة واحدة' : i == 2 ? 'دفعتين' : '$i دفعات'}')))
        else Padding(padding: const EdgeInsets.only(bottom: 8), child: TextField(controller: c['price'], keyboardType: TextInputType.number, decoration: dec(P['m'] == 'range' ? 'السعر السنوي (من دفعة لـ $n — مبلغ ثابت)' : 'السعر السنوي ($n ${n == 1 ? 'دفعة' : 'دفعات'})'))),
        TextField(controller: c['mo'], keyboardType: TextInputType.number, decoration: dec('الإيجار الشهري')),
        const SizedBox(height: 8),
        TextField(controller: c['note'], decoration: dec('ملاحظة على الشقة (تظهر في عمود الملاحظات)')),
        const SizedBox(height: 8),
        TextField(controller: c['desc'], decoration: dec('الوصف في الجدول البسيط (Description) — فاضي = ${Upd.tbDesc(a)}')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, dense: true, value: furn, onChanged: (x) => ss(() => furn = x!), title: const Text('مفروشة')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, dense: true, value: bk, onChanged: (x) => ss(() => bk = x!), title: const Text('محجوزة (BOOKED)')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, dense: true, value: nw, onChanged: (x) => ss(() => nw = x!), title: const Text('جديد (NEW)')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, dense: true, value: hd, onChanged: (x) => ss(() => hd = x!), title: const Text('اخفيها من الصورة مؤقتاً')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
    ))));
    if (ok != true) return;
    num nn(String k) { final x = double.tryParse(c[k]!.text.replaceAll(',', '').trim()) ?? 0; return x == x.roundToDouble() ? x.toInt() : x; }
    a['floor'] = fl; a['type'] = ty; a['no'] = c['no']!.text.trim(); a['tx'] = ty == 'x' ? c['tx']!.text.trim() : ''; a['furn'] = furn; a['booked'] = bk; a['hide'] = hd; a['nw'] = nw;
    a['price'] = P['m'] == 'sep' ? nn('p1') : nn('price'); for (var i = 1; i <= 4; i++) { if (P['m'] == 'sep') a['p$i'] = nn('p$i'); }
    a['mo'] = nn('mo'); a['note'] = c['note']!.text.trim(); a['desc'] = c['desc']!.text.trim();
    if (a0 == null) { a['id'] = Upd.uid(); a['at'] = DateTime.now().millisecondsSinceEpoch; ((v['units'] as List?) ?? (v['units'] = <dynamic>[])).add(a); }
  }

  /* ───── 🧱 الأعمدة ───── */
  Future<void> _colsEd() => _page('🧱 الأعمدة', (ss) {
        final D = d!; final o = _colOrder(D); final hc = _m(D, 'hc'); final names = {for (final c in _allCols(D)) c[0]: c[1]};
        Future<void> up() async { ss(() {}); await _save(); }
        return ListView(padding: const EdgeInsets.all(12), children: [
          const Text('اسحب من ⠿ لفوق أو لتحت — اللي فوق = أول عمود من الشمال في الصورة', style: TextStyle(color: kMuted, fontSize: 12)),
          const SizedBox(height: 8),
          ReorderableListView(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), buildDefaultDragHandles: false, onReorder: (a, b) { if (b > a) b--; final x = o.removeAt(a); o.insert(b, x); D['order'] = o; up(); }, children: [
            for (var i = 0; i < o.length; i++) Card(key: ValueKey(o[i]), child: ListTile(
              leading: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_indicator)),
              title: Text('${names[o[i]]}${hc[o[i]] == true ? ' (مخفي)' : ''}', style: TextStyle(color: hc[o[i]] == true ? kMuted : kInk, fontWeight: FontWeight.w700)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (o[i].startsWith('c_')) IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () async {
                  final cc = objs(D['cc']).firstWhere((c) => 'c_${c['id']}' == o[i]);
                  final r = await formDlg(context, 'اسم العمود', [FieldSpec('h', 'العنوان (بالإنجليزي)', v: str(cc['h']))]); if (r == null) return; cc['h'] = (r['h'] ?? '').trim(); up();
                }),
                TextButton(onPressed: () { if (hc[o[i]] == true) { hc.remove(o[i]); } else { hc[o[i]] = true; } up(); }, child: Text(hc[o[i]] == true ? 'أظهر' : 'اخفي')),
              ]),
            )),
          ]),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () async {
            final r = await formDlg(context, '➕ عمود جديد', [FieldSpec('h', 'عنوان العمود (بالإنجليزي) — مثال: VIEW')]);
            if (r == null || (r['h'] ?? '').trim().isEmpty) return;
            final L = (D['cc'] is List) ? D['cc'] as List : (D['cc'] = <dynamic>[]); L.add({'id': Upd.uid(), 'h': r['h']!.trim()}); up();
          }, child: const Text('➕ عمود جديد')),
          TextButton(onPressed: () { D.remove('order'); up(); }, child: const Text('↺ الترتيب الأصلي')),
        ]);
      });

  /* ───── 📞 أرقام التواصل ───── */
  Future<void> _phones() => _page('📞 أرقام التواصل', (ss) {
        final D = d!; final ph = <String>[str(D['phone']), ...lst(D['phones']).map((e) => str(e))]; final nm = lst(D['phnm']).map((e) => str(e)).toList();
        while (nm.length < ph.length) { nm.add(''); }
        Future<void> put() async { D['phone'] = ph.isEmpty ? '' : ph.first; D['phones'] = ph.skip(1).toList(); D['phnm'] = nm.take(ph.length).toList(); ss(() {}); await _save(); }
        return ListView(padding: const EdgeInsets.all(12), children: [
          const Text('الاسم اختياري (مثال: OSAMA) — كل رقم بيظهر تحت في الصورة', style: TextStyle(color: kMuted, fontSize: 12)),
          const SizedBox(height: 8),
          for (var i = 0; i < ph.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
            Expanded(flex: 2, child: TextFormField(initialValue: nm[i], decoration: const InputDecoration(labelText: 'الاسم', border: OutlineInputBorder(), isDense: true), onChanged: (x) => nm[i] = x, onTapOutside: (_) => put())),
            const SizedBox(width: 6),
            Expanded(flex: 3, child: TextFormField(initialValue: ph[i], keyboardType: TextInputType.phone, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'الرقم', border: OutlineInputBorder(), isDense: true), onChanged: (x) => ph[i] = x, onTapOutside: (_) => put())),
            IconButton(icon: const Icon(Icons.close, color: kRed), onPressed: () { ph.removeAt(i); nm.removeAt(i); put(); }),
          ])),
          OutlinedButton(onPressed: () { ph.add(''); nm.add(''); ss(() {}); }, child: const Text('➕ رقم تاني')),
          const SizedBox(height: 8),
          FilledButton(onPressed: () async { FocusManager.instance.primaryFocus?.unfocus(); await put(); if (mounted) toast(context, '✅ اتحفظ'); }, child: const Text('✅ حفظ')),
        ]);
      });

  /* ───── 🔤 كلام الصورة ───── */
  Future<void> _texts() => _page('🔤 كلام الصورة', (ss) {
        final D = d!; final lab = _m(D, 'lab'); final hf = _m(D, 'hf');
        Future<void> up() async { ss(() {}); await _save(); }
        Widget f(String l, String v, ValueChanged<String> on, {bool num = false, int lines = 1}) => Padding(padding: const EdgeInsets.only(bottom: 8), child: TextFormField(initialValue: v, maxLines: lines, keyboardType: num ? TextInputType.number : null, decoration: InputDecoration(labelText: l, border: const OutlineInputBorder(), isDense: true), onChanged: on, onTapOutside: (_) => up()));
        final fx = (D['fx'] is List) ? D['fx'] as List : (D['fx'] = <dynamic>[]);
        return ListView(padding: const EdgeInsets.all(12), children: [
          const Text('🧾 الجدول البسيط', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          f('العنوان فوق (إنجليزي)', _tbS(D, 'tbT', mode), (x) => D['tbT'] = x),
          f('العنوان فوق (عربي)', _tbS(D, 'tbTa', mode), (x) => D['tbTa'] = x),
          f('اسم المنطقة (بيظهر في عنوان كل حوض)', _tbHead(D, mode), (x) => D['tbHead'] = x),
          f('سطر العقد بالعربي (فاضي = مش هيظهر)', _tbS(D, 'tbAr', mode), (x) => D['tbAr'] = x),
          f('سطر العقد بالإنجليزي', _tbS(D, 'tbEn', mode), (x) => D['tbEn'] = x),
          f('الاسم تحت', _tbS(D, 'tbName', mode), (x) => D['tbName'] = x),
          f('الرقم تحت', _tbS(D, 'tbPh', mode), (x) => D['tbPh'] = x),
        ]);
      });

  /* ───── ⚙️ الأسعار والدفعات ───── */
  Future<void> _prices() => _page('⚙️ الأسعار والدفعات', (ss) {
        final D = d!; final P = Upd.PM(D);
        Future<void> up() async { ss(() {}); await _save(); }
        return ListView(padding: const EdgeInsets.all(12), children: [
          const Text('💳 نظام الدفعات في الصورة', style: TextStyle(fontWeight: FontWeight.w900)),
          for (final o in const [['sep', 'عمود لكل عدد دفعات (دفعة / دفعتين / 3 دفعات… كل واحد بسعره)'], ['range', 'عمود واحد: من دفعة لحد كذا دفعة بسعر ثابت'], ['single', 'عمود واحد: عدد دفعات محدد بسعر ثابت']])
            RadioListTile<String>(contentPadding: EdgeInsets.zero, value: o[0], groupValue: P['m'] as String, onChanged: (x) { D['pm'] = x; up(); }, title: Text(o[1], style: const TextStyle(fontSize: 13.5))),
          const SizedBox(height: 6),
          const Text('عدد الدفعات', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          SegmentedButton<int>(segments: [for (var i = 1; i <= 4; i++) ButtonSegment(value: i, label: Text('$i'))], selected: {P['n'] as int}, onSelectionChanged: (s) { D['pn'] = s.first; up(); }),
          const SizedBox(height: 8),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: D['showMo'] != false, onChanged: (x) { D['showMo'] = x; up(); }, title: const Text('عمود الإيجار الشهري')),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: D['showNote'] != false, onChanged: (x) { D['showNote'] = x; up(); }, title: const Text('عمود الملاحظات')),
        ]);
      });

  /// اسم الفيلا، ولو من غير اسم: رقم الحوض
  static String _vt(Map v) => str(v['name']).trim().isNotEmpty ? str(v['name']).trim() : str(v['zone']).trim().isNotEmpty ? 'فيلا ${str(v['zone']).trim()}' : 'فيلا';

  /* ───── 🗄 الأرشيف: كل اللي اتشال من الأبديت، يرجع بدوسة ───── */
  Future<void> _archive() => _page('🗄 أرشيف الأبديت', (ss) {
        final D = d!; final A = objs(D['arc']);
        Future<void> up() async { ss(() {}); await _save(); }
        String dt(dynamic ms) { final x = DateTime.fromMillisecondsSinceEpoch(n0(ms).toInt()); return '${x.day}/${x.month}/${x.year}'; }
        return ListView(padding: const EdgeInsets.fromLTRB(10, 10, 10, 40), children: [
          if (A.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Text('الأرشيف فاضي\nأي فيلا أو شقة تشيلها من الأبديت هتلاقيها هنا', textAlign: TextAlign.center, style: TextStyle(color: kMuted, height: 1.7))),
          for (final e in A) Builder(builder: (_) {
            final v = obj(e['v']) ?? {}; final a = obj(e['a']); final img = Upd.photo(v); final n = objs(v['units']).length;
            return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                if (img != null) Padding(padding: const EdgeInsetsDirectional.only(end: 10), child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(img, width: 64, height: 42, fit: BoxFit.cover))),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a == null ? '🏡 ${_vt(v)}' : '🚪 الشقة ${str(a['no'])} — ${_vt(v)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                  Text([a == null ? '$n شقة' : Upd.typeAr(a), if (a == null && truthy(v['zone']) && truthy(v['name'])) str(v['zone']), 'اتشالت ${dt(e['at'])}'].join(' • '), style: const TextStyle(fontSize: 12, color: kMuted)),
                ])),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: FilledButton.icon(onPressed: () { Upd.arcBack(D, e); up(); toast(context, '✅ رجعت الأبديت زي ما كانت'); }, icon: const Icon(Icons.undo_rounded, size: 18), label: const Text('رجّعها الأبديت'))),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: () async { if (!await confirmDlg(context, 'تمسحها نهائي من الأرشيف؟ مش هترجع تاني', ok: '🗑 امسح نهائي')) return; rmRow(D['arc'], e); up(); }, child: const Text('🗑', style: TextStyle(color: kRed))),
              ]),
            ])));
          }),
        ]);
      });

  /* ───── 📊 تعديل حر (زي الإكسيل) ───── */
  Future<void> _grid() => _page('📊 تعديل حر', (ss) {
        final D = d!; final P = Upd.PM(D);
        Future<void> up() async { await _save(); }
        Widget cell(Map a, String k, {double w = 90, bool num = false}) => SizedBox(width: w, child: TextFormField(
              initialValue: str(a[k]) == '0' ? '' : str(a[k]), keyboardType: num ? TextInputType.number : null, style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
              onChanged: (x) { if (num) { final v = double.tryParse(x.replaceAll(',', '')) ?? 0; a[k] = v == v.roundToDouble() ? v.toInt() : v; } else { a[k] = x; } }, onTapOutside: (_) => up()));
        Widget hd(String t, double w) => SizedBox(width: w, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)));
        return ListView(padding: const EdgeInsets.all(10), children: [
          if (objs(D['villas']).isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('ضيف فيلا الأول')),
          for (final v in objs(D['villas'])) Card(child: Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🏡 ${_vt(v)}', style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            SingleChildScrollView(scrollDirection: Axis.horizontal, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [hd('شقة', 60), hd('الدور', 80), hd('النوع', 110), if (P['m'] == 'sep') for (var i = 1; i <= (P['n'] as int); i++) hd('$i دفعة', 90) else hd('السنوي', 90), hd('الشهري', 80), hd('ملاحظة', 120), hd('الحالة', 90)].expand((w) => [w, const SizedBox(width: 4)]).toList()),
              const SizedBox(height: 4),
              for (final a in objs(v['units'])) Padding(padding: const EdgeInsets.only(bottom: 4), child: StatefulBuilder(builder: (_, rs) => Row(children: [
                cell(a, 'no', w: 60),
                SizedBox(width: 80, child: DropdownButton<String>(isExpanded: true, value: Upd.FL.any((f) => f[0] == a['floor']) ? str(a['floor']) : 'G', items: [for (final f in Upd.FL) DropdownMenuItem(value: f[0], child: Text(f[1], style: const TextStyle(fontSize: 13)))], onChanged: (x) { a['floor'] = x; rs(() {}); up(); })),
                SizedBox(width: 110, child: DropdownButton<String>(isExpanded: true, value: Upd.TY.any((t) => t[0] == a['type']) ? str(a['type']) : 'st', items: [for (final t in Upd.TY) DropdownMenuItem(value: t[0], child: Text(t[1], style: const TextStyle(fontSize: 13)))], onChanged: (x) { a['type'] = x; rs(() {}); up(); })),
                if (P['m'] == 'sep') for (var i = 1; i <= (P['n'] as int); i++) cell(a, i == 1 && !truthy(a['p1']) ? 'price' : 'p$i', num: true) else cell(a, 'price', num: true),
                cell(a, 'mo', w: 80, num: true),
                cell(a, 'note', w: 120),
                SizedBox(width: 90, child: TextButton(onPressed: () { a['booked'] = !truthy(a['booked']); rs(() {}); up(); }, child: Text(truthy(a['booked']) ? '🔒 محجوزة' : '✅ متاحة', style: const TextStyle(fontSize: 12)))),
              ].expand((w) => [w, const SizedBox(width: 4)]).toList()))),
            ])),
            TextButton(onPressed: () { ((v['units'] as List?) ?? (v['units'] = <dynamic>[])).add({'id': Upd.uid(), 'at': DateTime.now().millisecondsSinceEpoch, 'floor': 'G', 'type': 'st', 'no': '', 'furn': mode == 'f', 'price': 0, 'mo': 0, 'note': '', 'booked': false}); ss(() {}); up(); }, child: Text('➕ شقة جديدة في ${_vt(v)}')),
          ]))),
        ]);
      });

  /* ───── 👥 الجروب ───── */
  Future<void> _group() async {
    final D = d!;
    final o = await formDlg(context, '👥 جروب الواتساب', [
      FieldSpec('gname', 'اسم الجروب بالظبط زي ما هو مكتوب في واتساب', v: str(D['gname'])),
      FieldSpec('group', 'لينك دعوة الجروب (اختياري) — من معلومات الجروب ← الدعوة عبر رابط', v: str(D['group'])),
    ]);
    if (o == null) return;
    D['gname'] = (o['gname'] ?? '').trim(); D['group'] = (o['group'] ?? '').trim(); await _save('✅ اتحفظ الجروب');
  }

  /* ───── الصورة ───── */
  Future<Uint8List?> _png() async {
    if (!prev) { setState(() => prev = true); await Future.delayed(const Duration(milliseconds: 350)); }
    final b = key.currentContext?.findRenderObject() as RenderRepaintBoundary?; if (b == null) return null;
    final img = await b.toImage(pixelRatio: 3840 / b.size.width); // 4K: عرض الصورة 3840 بكسل
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    return bd?.buffer.asUint8List();
  }
  /// 📲 صورة الواتساب: 1600 بكسل JPG زي أي صورة عادية. الـ4K كانت بتفتح في واتساب مكبّرة ومقصوصة وبعدين تصغر (فيديو أسامه 29 ديسمبر 2026)
  Future<Uint8List?> _waJpg() async {
    if (!prev) { setState(() => prev = true); await Future.delayed(const Duration(milliseconds: 350)); }
    final b = key.currentContext?.findRenderObject() as RenderRepaintBoundary?; if (b == null) return null;
    final long = math.max(b.size.width, b.size.height); // الضلع الطويل 1600: واتساب مايصغّرهاش تاني
    final img = await b.toImage(pixelRatio: 1600 / long);
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba); if (bd == null) return null;
    return compute(rawToJpg, (bd.buffer.asUint8List(), img.width, img.height));
  }
  Future<void> _shareImg() async {
    try {
      final p = await _waJpg(); if (p == null) return;
      final D = d!; final name = 'update_${DateTime.now().millisecondsSinceEpoch}.jpg';
      if (truthy(D['gname'])) { await Clipboard.setData(ClipboardData(text: str(D['gname']))); if (mounted) toast(context, 'اختار الجروب «${D['gname']}» من قايمة المشاركة'); }
      await Share.shareXFiles([XFile.fromData(p, mimeType: 'image/jpeg', name: name)]); // الصورة لوحدها من غير كلام معاها
    } catch (e) { if (mounted) toast(context, '⚠️ $e'); }
  }
  Future<void> _saveImg() async {
    try { final p = await _png(); if (p == null) return; await Share.shareXFiles([XFile.fromData(p, mimeType: 'image/png', name: 'update.png')]); } catch (e) { if (mounted) toast(context, '⚠️ $e'); }
  }
}

/* ═══════════ صورة الأبديت — نفس شكل القديم ═══════════ */
class UpdPoster extends StatelessWidget {
  final Map d; final String mode;
  const UpdPoster(this.d, this.mode, {super.key});
  static const _mn = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  static const _flS = {'G': 'G', '1': '1ST', '2': '2ND', '3': '3RD', 'R': 'ROOF'};

  @override
  Widget build(BuildContext context) {
    final P = Upd.PM(d); final hc = obj(d['hc']) ?? {}; final hf = obj(d['hf']) ?? {};
    final L = objs(d['villas']).where((v) => objs(v['units']).any((a) => Upd.shown(d, a))).toList();
    final all = [for (final v in L) ...objs(v['units']).where((a) => Upd.shown(d, a))];
    final C = Upd.cols(d).where((x) => x['mo'] != 1 || all.any((a) => n0(a['mo']) > 0)).toList();
    final CP = C.where((x) => x['mo'] != 1).toList(), CM = C.where((x) => x['mo'] == 1).toList();
    final flt = all.any((a) => str(a['no']).trim().isNotEmpty), nt = d['showNote'] != false && all.any((a) => str(a['note']).trim().isNotEmpty);
    final K = _colOrder(d).where((k) => hc[k] != true && (k.startsWith('c_') || (k == 'fn' ? flt : k == 'nt' ? nt : k == 'pay' ? CP.isNotEmpty : k == 'mo' ? CM.isNotEmpty : true))).toList();
    final now = DateTime.now(); final dt = '${now.day.toString().padLeft(2, '0')} ${_mn[now.month - 1]} ${now.year}';
    final dp = ['u', 'r', 'l', 'b', 'n'].contains(d['dtpos']) ? str(d['dtpos']) : 'r';
    final dth = Text('${_lb(d, 'upd', 'UPDATED')} · $dt', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF6B7F75), letterSpacing: 1.5));
    final ph = Upd.phl(d);
    bool isNew(Map a) => !truthy(a['booked']) && n0(a['at']) > 0 && now.millisecondsSinceEpoch - n0(a['at']) < 3 * 864e5;
    final allNew = all.where((a) => !truthy(a['booked'])).length > 1 && all.where((a) => !truthy(a['booked'])).every(isNew);

    // عرض الأعمدة (نسب)
    double wOf(String k) => const {'fl': 15.0, 'fn': 9.0, 'nt': 17.0}[k] ?? (k == 'ty' ? (flt ? 23.0 : 28.0) : k.startsWith('c_') ? 14.0 : 0);
    final fix = K.fold<double>(0, (s, k) => s + wOf(k)); final each = (100 - fix) / math.max(1, C.length);
    final widths = <double>[for (final k in K) ...(k == 'pay' ? CP.map((_) => each) : k == 'mo' ? CM.map((_) => each) : [wOf(k)])];
    const hs = TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _G, letterSpacing: 1.6);

    Widget hdCell(String k, [Map? x]) {
      if (k.startsWith('c_')) { final cc = objs(d['cc']).where((c) => 'c_${c['id']}' == k).firstOrNull; return Text(str(cc?['h']).toUpperCase(), textAlign: TextAlign.center, style: hs); }
      if (k == 'fl') return Text(_lb(d, 'fl', 'FLOOR'), textAlign: TextAlign.center, style: hs);
      if (k == 'fn') return Text(_lb(d, 'fn', 'FLAT'), textAlign: TextAlign.center, style: hs);
      if (k == 'ty') return Text(_lb(d, 'ty', 'TYPE'), textAlign: TextAlign.center, style: hs);
      if (k == 'nt') return Text(_lb(d, 'nt', 'NOTES'), textAlign: TextAlign.center, style: hs);
      if (x!['mo'] == 1) return Column(children: [Text(_lb(d, 'mo', 'MONTHLY'), textAlign: TextAlign.center, style: hs), if (str(obj(d['lab'])?['mo']).isEmpty) const Text('AED / MONTH', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _G2))]);
      if (P['m'] == 'sep') return Text(str(x['h']), textAlign: TextAlign.center, style: hs);
      return Column(children: [Text(_lb(d, 'pay', 'RENT / YEAR'), textAlign: TextAlign.center, style: hs), if (str(obj(d['lab'])?['pay']).isEmpty) Text(str(x['h']), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _G2))]);
    }

    Widget money(num v, bool bk) => v == 0 ? const Text('—', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, color: Color(0xFFB0B8B4)))
        : Column(mainAxisSize: MainAxisSize.min, children: [Text(Upd.nf(v), style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900, color: bk ? const Color(0xFF9AA5A0) : _RD)), Text('AED', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 2, color: bk ? const Color(0xFF9AA5A0) : _RD.withOpacity(.85)))]);

    List<Widget> rowCells(Map a) {
      final bk = truthy(a['booked']); final out = <Widget>[]; var skip = 0;
      for (var ki = 0; ki < K.length; ki++) {
        final k = K[ki];
        if (k.startsWith('c_')) { out.add(Text(str(a[k]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _G))); continue; }
        if (k == 'fl') { out.add(Column(mainAxisSize: MainAxisSize.min, children: [Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFEEF2EF), borderRadius: BorderRadius.circular(8)), child: Text(_flS[a['floor']] ?? Upd.lab(Upd.FL, a['floor'], 2), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _G))), if (a['floor'] != 'R') const Padding(padding: EdgeInsets.only(top: 4), child: Text('FLOOR', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 2, color: _G)))])); continue; }
        if (k == 'fn') { out.add(Center(child: Container(width: 50, height: 50, alignment: Alignment.center, decoration: const BoxDecoration(color: _G, shape: BoxShape.circle), child: Text(str(a['no']).isEmpty ? '—' : str(a['no']), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900))))); continue; }
        if (k == 'ty') { out.add(Column(mainAxisSize: MainAxisSize.min, children: [Text(Upd.typeEn(a), textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: .8, color: bk ? const Color(0xFF8A938F) : _RD)), if (!allNew && isNew(a)) Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(6)), child: const Text('NEW', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)))])); continue; }
        if (k == 'nt') { out.add(Text(str(a['note']), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1F2D27)))); continue; }
        final L2 = k == 'pay' ? CP : CM;
        if (bk) {
          if (skip > 0) { skip--; for (var i = 0; i < L2.length; i++) { out.add(const SizedBox()); } continue; }
          out.add(Center(child: Transform.rotate(angle: -.05, child: Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6), decoration: BoxDecoration(border: Border.all(color: _RD, width: 2.5), borderRadius: BorderRadius.circular(8)), child: const Text('BOOKED', style: TextStyle(color: _RD, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 5))))));
          for (var i = 1; i < L2.length; i++) { out.add(const SizedBox()); }
          final nx = ki + 1 < K.length ? K[ki + 1] : ''; if (nx == 'pay' || nx == 'mo') skip = 1;
          continue;
        }
        for (final x in L2) { out.add(money(n0((x['v'] as Function)(a)), bk)); }
      }
      return out;
    }

    final cw = {for (var i = 0; i < widths.length; i++) i: FlexColumnWidth(widths[i])};
    return Container(
      width: 900, color: Colors.white, padding: const EdgeInsets.fromLTRB(26, 22, 26, 26),
      child: Directionality(textDirection: TextDirection.ltr, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (dp == 'r') Align(alignment: Alignment.centerRight, child: dth),
        if (dp == 'l') Align(alignment: Alignment.centerLeft, child: dth),
        Text(str(d['title']).isEmpty ? 'AVAILABLE UNITS' : str(d['title']).toUpperCase(), style: const TextStyle(fontSize: 58, fontWeight: FontWeight.w900, color: _G, letterSpacing: 2, height: 1.1)),
        const SizedBox(height: 10),
        Row(children: [Container(width: 60, height: 2, color: _G2), const SizedBox(width: 10), if (dp == 'u') dth else Transform.rotate(angle: .785, child: Container(width: 10, height: 10, color: _G2)), const SizedBox(width: 10), Container(width: 60, height: 2, color: _G2)]),
        const SizedBox(height: 22),
        for (final v in L) Container(
          margin: const EdgeInsets.only(bottom: 18), clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFDCE3DF), width: 1.5)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.fromLTRB(26, 22, 26, 18), child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(width: 5, color: _G2), const SizedBox(width: 20),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(str(v['name']).toUpperCase(), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: _G, letterSpacing: 1)),
                if (truthy(v['area'])) Text('📍 ${v['area']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF1F2D27))),
                if (truthy(v['note'])) Text(str(v['note']), style: const TextStyle(fontSize: 19, color: Color(0xFF52615A))),
              ])),
            ]))),
            Table(columnWidths: cw, defaultVerticalAlignment: TableCellVerticalAlignment.middle, children: [
              TableRow(decoration: const BoxDecoration(color: Color(0xFFEEF3F0)), children: [for (final k in K) ...(k == 'pay' ? CP.map((x) => Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: hdCell(k, x))) : k == 'mo' ? CM.map((x) => Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: hdCell(k, x))) : [Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: hdCell(k))])]),
              for (final a in objs(v['units']).where((a) => Upd.shown(d, a)))
                TableRow(decoration: BoxDecoration(color: truthy(a['booked']) ? const Color(0xFFF5F6F5) : Colors.white, border: const Border(top: BorderSide(color: Color(0xFFE6ECE8), width: 1.2))), children: [for (final w in rowCells(a)) Padding(padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 6), child: w)]),
            ]),
          ]),
        ),
        if (L.isEmpty) const Padding(padding: EdgeInsets.all(40), child: Text('Add villas and flats to show them here', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, color: kMuted))),
        Row(children: [
          for (final f in [if (hf['fee'] != true) [_lb(d, 'fee', 'CONTRACT FEE'), '${Upd.nf(d['fee']).isEmpty ? '0' : Upd.nf(d['fee'])} AED'], if (hf['dep'] != true) [_lb(d, 'dep', 'SECURITY DEPOSIT'), str(d['dep'])], if (truthy(d['comm'])) [_lb(d, 'comm', 'COMMISSION'), str(d['comm'])], for (final x in objs(d['fx'])) if (truthy(x['h']) || truthy(x['v'])) [str(x['h']), str(x['v'])]])
            Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 6), padding: const EdgeInsets.symmetric(vertical: 18), decoration: BoxDecoration(color: const Color(0xFFF3F6F4), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDCE3DF))),
              child: Column(children: [Text(f[0].toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 2, color: Color(0xFF2F3E37))), const SizedBox(height: 4), Text(f[1], textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: _G))]))),
        ]),
        if (truthy(d['notes'])) Padding(padding: const EdgeInsets.only(top: 14), child: Text(str(d['notes']), textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Color(0xFF2F3E37)))),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20), decoration: BoxDecoration(color: _G, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Container(width: 76, height: 76, decoration: BoxDecoration(color: const Color(0xFF25D366), shape: BoxShape.circle, border: Border.all(color: const Color(0xFF1B5E3F), width: 5)), child: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 36)),
            const SizedBox(width: 20),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_lb(d, 'ct', 'BOOK YOUR VIEWING · CALL OR WHATSAPP'), style: const TextStyle(color: Color(0xFFD7EBE0), fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 2)),
              const SizedBox(height: 4),
              if (ph.length <= 1) Text(ph.isEmpty ? '' : ph.first['p']!, style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w900, letterSpacing: 2))
              else Wrap(spacing: 26, runSpacing: 6, children: [for (final x in ph) Text('${x['n']!.isEmpty ? '' : '${x['n']}  '}${x['p']}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 1.5))]),
            ])),
          ]),
        ),
        if (dp == 'b') Padding(padding: const EdgeInsets.only(top: 12), child: Center(child: dth)),
      ])),
    );
  }
}

/* ═══════════ الجدول البسيط: كل حوض في كارت لوحده • Villa No • Unit • Description • Price ═══════════ */
/// حرف مقوّس لصورة الفيلا (بيضاوي مركزه على اليمين)
class _Arc extends CustomClipper<Path> {
  final double rx, ry;
  const _Arc(this.rx, this.ry);
  @override
  Path getClip(Size s) => Path()..addOval(Rect.fromCenter(center: Offset(s.width, s.height / 2), width: rx * 2, height: ry * 2));
  @override
  bool shouldReclip(_Arc o) => o.rx != rx || o.ry != ry;
}

class UpdTable extends StatelessWidget {
  final Map d;
  /// 🏢 الشقق الفاضية (الغير مفروشة) = شكل لوحدها: دهبي فاتح + أخضر غامق. المفروش زي ما هو أخضر
  final bool empty;
  /// 👆 لما تدوس على كلمة في المعاينة (null = صورة بس)
  final void Function(List<String> keys)? onText;
  final void Function(String zone, List<Map> villas)? onZone;
  final void Function(Map<String, dynamic> v)? onVilla;
  final void Function(Map<String, dynamic> v)? onPhoto;
  final void Function(Map<String, dynamic> v, Map<String, dynamic> a)? onUnit;
  const UpdTable(this.d, {super.key, this.empty = false, this.onText, this.onZone, this.onVilla, this.onPhoto, this.onUnit});
  static Widget _tap(VoidCallback? on, Widget w) => on == null ? w : GestureDetector(behavior: HitTestBehavior.opaque, onTap: on, child: w);
  Widget _txt(List<String> ks, Widget w) => _tap(onText == null ? null : () => onText!(ks), w);
  static const _gold = Color(0xFFDDBB64), _ink = Color(0xFF0F2E2B), _mid = Color(0xFF2B6E62), _rd = Color(0xFFB91C1C);
  static const _band = LinearGradient(colors: [Color(0xFF2F7466), Color(0xFF3E9277), Color(0xFF6DBE7E)], stops: [0, .55, 1], begin: Alignment(-1, -.2), end: Alignment(1, .2));
  // أسامة: حدود واضحة — برواز أخضر ودهبي + خطوط الجدول
  static const _frame = Color(0xFF2F7466);
  static const _ln = BorderSide(color: Color(0xFF5F9C80), width: 1.5);
  static const _card = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(16)), boxShadow: [BoxShadow(color: _frame, spreadRadius: 2), BoxShadow(color: Color(0x141E4B48), blurRadius: 16, offset: Offset(0, 6))]);
  @override
  Widget build(BuildContext context) => empty ? _empty() : _furn();

  /* ───── 🏢 شكل الشقق الفاضية (أسامة اختاره 29 ديسمبر 2026) ───── */
  static const _eF = Color(0xFF0F4A38), _eT = Color(0xFF0C3B2D), _eGr = Color(0xFF14694C), _eL = Color(0xFFB5C9BE);
  static const _eBand = LinearGradient(colors: [Color(0xFFE3D2A8), Color(0xFFEDE0BF), Color(0xFFF8F1DD)], stops: [0, .55, 1], begin: Alignment(-1, -.2), end: Alignment(1, .2));
  static const _ePill = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF2DA92), _gold]);
  static TextStyle _p(double s, {Color c = _eT, FontWeight w = FontWeight.w600, double ls = 0}) => TextStyle(fontFamily: 'Poppins', fontFamilyFallback: const ['Tajawal', 'Plex'], fontSize: s, fontWeight: w, color: c, letterSpacing: ls);
  /// 0528091984 ← 052 809 1984 (كود الشركة لوحده)
  static String phoneFmt(String p) => RegExp(r'^05\d{8}$').hasMatch(p) ? '${p.substring(0, 3)} ${p.substring(3, 6)} ${p.substring(6)}' : p;

  Widget _empty() {
    final groups = <String, List<List>>{};
    for (final v in objs(d['villas'])) {
      final U = objs(v['units']).where((a) => Upd.shown(d, a)).toList(); if (U.isEmpty) continue;
      (groups['${str(v['zone']).trim()}\n${Upd.vName(v)}'] ??= []).addAll([for (final a in U) [v, a]]);
    }
    final tv = groups.values.expand((r) => r).map((r) => r[0] as Map).where((v) => Upd.photo(v) != null).firstOrNull;
    final top = tv == null ? null : Upd.photo(tv);
    final P = Upd.PM(d); final C = Upd.cols(d); final pay = C.where((c) => c['mo'] != 1).toList(); final hasMo = C.any((c) => c['mo'] == 1);
    Widget fit(Widget w, [Alignment a = Alignment.center]) => FittedBox(fit: BoxFit.scaleDown, alignment: a, child: w);
    Widget cell(Widget w, {double v = 9, bool left = false}) => Padding(padding: left ? EdgeInsets.fromLTRB(18, v, 6, v) : EdgeInsets.symmetric(vertical: v, horizontal: 6), child: Align(alignment: left ? Alignment.centerLeft : Alignment.center, child: fit(w, left ? Alignment.centerLeft : Alignment.center)));
    Widget pill(String t, double s, {double h = 9, double v = 2}) => Container(padding: EdgeInsets.symmetric(horizontal: h, vertical: v), decoration: BoxDecoration(gradient: _ePill, borderRadius: BorderRadius.circular(99)), child: Text(t, style: _p(s, w: FontWeight.w700)));
    Widget hd(String t, [String sub = '']) => cell(Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t, style: _p(17.5, c: const Color(0xFF0A2F24), w: FontWeight.w700, ls: .8)),
          if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: pill(sub, 13.5)),
        ]), v: 8);
    final sep = P['m'] == 'sep'; final n = P['n'];
    Widget row1(String v, Color c, double s) => Text(v, textAlign: TextAlign.center, style: _p(s, c: c));
    TableRow row(Map v, Map a, bool vn) {
      final bk = truthy(a['booked']); final ink = bk ? const Color(0xFF9AA5A0) : const Color(0xFF2E2614);
      final onU = onUnit == null ? null : () => onUnit!(v as Map<String, dynamic>, a as Map<String, dynamic>);
      final onV = onVilla == null ? null : () => onVilla!(v as Map<String, dynamic>);
      final ds = Upd.tbType(a).split(RegExp(r'\s+[–·+-]\s+'));
      final cs = _p(18, c: ink);
      // اللون الأحمر للمحجوز بس — الأسعار أخضر
      final pr = [for (final c in pay) n0((c['v'] as Function)(a))];
      return TableRow(children: [
        if (vn) _tap(onV, cell(Text(Upd.vNo(v).isEmpty ? '—' : Upd.vNo(v), style: cs))),
        _tap(onU, cell(Container(width: 32, height: 32, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFFBF5E6), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFD8C391), width: 1.5)),
            child: fit(Text(str(a['no']).isEmpty ? '—' : str(a['no']), style: _p(17, c: bk ? ink : _eT)))))),
        _tap(onU, cell(Text.rich(TextSpan(children: [
          TextSpan(text: ds.first, style: cs),
          if (ds.length > 1) TextSpan(text: ' · ${ds.skip(1).join(' · ')}', style: cs.copyWith(color: bk ? ink : _eT)),
          if (truthy(a['nw']) && !bk) WidgetSpan(alignment: PlaceholderAlignment.middle, child: Padding(padding: const EdgeInsets.only(left: 10), child: pill('NEW', 12.5, h: 8, v: 1))),
        ])), left: true)),
        _tap(onU, cell(Text(Upd.floorEn(a['floor']), style: cs))),
        for (final (i, x) in pr.indexed) _tap(onU, cell(bk ? (i == 0 ? row1('BOOKED', _rd, 18) : row1('—', ink, 20)) : row1(x == 0 ? '—' : Upd.nf(x), _eGr, 20))),
        if (hasMo) _tap(onU, cell(bk || n0(a['mo']) == 0 ? row1('—', bk ? ink : _eGr, 20) : row1(Upd.nf(a['mo']), _eGr, 20))),
      ]);
    }
    Widget card(String zone, List<List> rows) {
      final vn = rows.any((r) => Upd.vNo(r[0] as Map).isNotEmpty); final name = Upd.vName(rows.first[0] as Map); final one = rows.first[0] as Map;
      final w = <double>[if (vn) 80, 80, vn || pay.length > 1 ? 190 : 252, 100, for (final _ in pay) pay.length > 2 ? 95 : 130, if (hasMo) 130];
      return Container(
        margin: const EdgeInsets.only(bottom: 14), clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(16)), boxShadow: [BoxShadow(color: _eF, spreadRadius: 2)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(height: 46, padding: const EdgeInsets.symmetric(horizontal: 16), decoration: const BoxDecoration(gradient: _band, border: Border(bottom: BorderSide(color: _gold, width: 2))),
            child: Row(children: [
              Expanded(flex: 4, child: _txt(const ['tbHead'], fit(Text(_tbHead(d, 'u'), style: _p(21, c: const Color(0xFFFFF6DA), ls: 1)), Alignment.centerLeft))),
              const SizedBox(width: 8),
              Expanded(flex: 4, child: name.isEmpty ? const SizedBox() : _tap(onVilla == null ? null : () => onVilla!(one as Map<String, dynamic>), fit(Text(name, style: _p(19, c: const Color(0xFFFFF6DA), ls: .5))))),
              const SizedBox(width: 8),
              Expanded(flex: 3, child: zone.isEmpty ? const SizedBox() : _tap(onZone == null ? null : () => onZone!(zone, [for (final r in rows) r[0] as Map]), fit(pill(zone, 16.5, h: 16, v: 3), Alignment.centerRight))),
            ])),
          Table(columnWidths: {for (final (i, x) in w.indexed) i: FlexColumnWidth(x)}, defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            border: const TableBorder(horizontalInside: BorderSide(color: _eL, width: 1.5), verticalInside: BorderSide(color: _eL, width: 1.5)), children: [
              TableRow(decoration: const BoxDecoration(color: Color(0xFFF1E2BC)), children: [
                if (vn) hd('VILLA'), hd('UNIT'), hd('TYPE'), hd('FLOOR'),
                for (final (i, _) in pay.indexed) hd('PRICE', sep ? (i == 0 ? '1 PAYMENT' : '${i + 1} PAYMENTS') : (n == 1 ? '1 PAYMENT' : '$n PAYMENTS')),
                if (hasMo) hd('MONTHLY'),
              ]),
              for (final r in rows) row(r[0] as Map, r[1] as Map, vn),
            ]),
        ]));
    }
    final ar = _tbS(d, 'tbAr', 'u'), en = _tbS(d, 'tbEn', 'u');
    return Container(
      width: 740, constraints: const BoxConstraints(minHeight: 740 / 1.6), padding: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: const Color(0xFFFDFAF2), border: Border.all(color: _eF, width: 6)),
      foregroundDecoration: BoxDecoration(border: Border.all(color: _gold, width: 2)),
      child: Directionality(textDirection: TextDirection.ltr, child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(height: 118, decoration: const BoxDecoration(gradient: _eBand, border: Border(bottom: BorderSide(color: _eF, width: 4))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _txt(const ['tbT', 'tbTa'], Padding(padding: const EdgeInsets.symmetric(horizontal: 22), child: fit(Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_tbS(d, 'tbT', 'u').toUpperCase(), style: _p(28, ls: 3)),
              Text(_tbS(d, 'tbTa', 'u'), textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'Tajawal', fontFamilyFallback: ['Plex'], fontWeight: FontWeight.w700, fontSize: 24, height: 1.4, color: _eT)),
            ]))))),
            if (top != null) _tap(onPhoto == null ? null : () => onPhoto!(tv as Map<String, dynamic>), SizedBox(width: 290, child: Stack(fit: StackFit.expand, children: [
              const ClipPath(clipper: _Arc(290, 190), child: ColoredBox(color: _gold)),
              ClipPath(clipper: const _Arc(285, 188), child: Image.memory(top, fit: BoxFit.cover, gaplessPlayback: true)),
            ]))),
          ])),
        Padding(padding: const EdgeInsets.fromLTRB(18, 16, 18, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final e in groups.entries) card(e.key.split('\n').first, e.value),
          if (groups.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Add villas and units', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, color: kMuted))),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (ar.isNotEmpty || en.isNotEmpty) _txt(const ['tbEn', 'tbAr'], Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(children: [
            if (ar.isNotEmpty) Text(ar, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'Tajawal', fontFamilyFallback: ['Plex'], fontSize: 17, fontWeight: FontWeight.w700, color: _eT)),
            if (en.isNotEmpty) Text(en, textAlign: TextAlign.center, style: _p(16)),
          ]))),
          _txt(const ['tbName', 'tbPh'], Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            decoration: BoxDecoration(gradient: _eBand, borderRadius: BorderRadius.circular(14), border: Border.all(color: _eF, width: 2)),
            child: fit(Row(mainAxisSize: MainAxisSize.min, children: [
              Text(_tbS(d, 'tbName', 'u').toUpperCase(), style: _p(18, ls: 1.5)),
              Container(width: 1.5, height: 26, margin: const EdgeInsets.symmetric(horizontal: 14), color: const Color(0x660C3B2D)),
              Text(phoneFmt(_tbS(d, 'tbPh', 'u')), textDirection: TextDirection.ltr, style: _p(26, ls: 2)),
            ])),
          )),
        ])),
      ])),
    );
  }

  Widget _furn() {
    final groups = <String, List<List>>{};
    for (final v in objs(d['villas'])) {
      final U = objs(v['units']).where((a) => Upd.shown(d, a)).toList(); if (U.isEmpty) continue;
      // كل فيلا في كارت لوحدها (اسمها في الشريط الأخضر) — نفس الاسم بأرقام مختلفة في نفس الحوض بيتجمعوا
      (groups['${str(v['zone']).trim()}\n${Upd.vName(v)}'] ??= []).addAll([for (final a in U) [v, a]]);
    }
    // 🖼 صورة الفيلا: دايماً صورة واحدة فوق على اليمين في الشريط الكبير (أول فيلا ليها صورة)
    final tv = groups.values.expand((r) => r).map((r) => r[0] as Map).where((v) => Upd.photo(v) != null).firstOrNull;
    final top = tv == null ? null : Upd.photo(tv);
    Widget pic(Uint8List b, double w, VoidCallback? on) => _tap(on, Container(width: w, decoration: const BoxDecoration(border: Border(left: BorderSide(color: _gold, width: 3))), child: Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true)));
    VoidCallback? edV(List<List> rows) => onVilla == null ? null : () => onVilla!(rows.first[0] as Map<String, dynamic>);
    Widget fit(Widget w, Alignment a) => FittedBox(fit: BoxFit.scaleDown, alignment: a, child: w);
    const hs = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _mid, letterSpacing: 2);
    const cw = {0: FlexColumnWidth(17), 1: FlexColumnWidth(14), 2: FlexColumnWidth(45), 3: FlexColumnWidth(24)};
    // ملحوظة: لازم الخانات تبقى middle — لو كلها fill الصف بيبقى ارتفاعه صفر ومش بيظهر
    Widget cell(Widget w, {double v = 9, bool head = false, bool first = false, bool left = false}) => Padding(
          padding: left ? EdgeInsets.fromLTRB(40, v, 6, v) : EdgeInsets.symmetric(vertical: v, horizontal: 6),
          child: Align(alignment: left ? Alignment.centerLeft : Alignment.center, child: w));
    Widget card(String zone, List<List> rows) => Container(
      margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias, decoration: _card,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: 46,
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF3A8A76), Color(0xFF4FA07F)]), border: Border(bottom: BorderSide(color: _gold, width: 2))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(width: 16),
            Expanded(flex: 3, child: _txt(const ['tbHead'], fit(Text(_tbHead(d), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 1)), Alignment.centerLeft))),
            const SizedBox(width: 8),
            Expanded(flex: 4, child: Upd.vName(rows.first[0] as Map).isEmpty ? const SizedBox() : _tap(edV(rows), fit(Text(Upd.vName(rows.first[0] as Map), style: const TextStyle(color: Color(0xFFFFF1C4), fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: 1)), Alignment.center))),
            const SizedBox(width: 8),
            Expanded(flex: 3, child: zone.isEmpty ? const SizedBox() : _tap(onZone == null ? null : () => onZone!(zone, [for (final r in rows) r[0] as Map]), fit(Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3), decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF2DA92), _gold]), borderRadius: BorderRadius.circular(99)),
              child: Text(zone, style: const TextStyle(color: Color(0xFF2B5A50), fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 1))), Alignment.centerRight))),
            const SizedBox(width: 16),
          ]),
        ),
        Table(columnWidths: cw, defaultVerticalAlignment: TableCellVerticalAlignment.middle, border: const TableBorder(horizontalInside: _ln, verticalInside: _ln), children: [
          TableRow(decoration: const BoxDecoration(color: Color(0xFFF0F8F3)), children: [for (final (i, h) in const ['VILLA NO', 'UNIT', 'TYPE', 'PRICE'].indexed) cell(Text(h, textAlign: TextAlign.center, style: hs), v: 7, head: true, first: i == 0)]),
          for (final r in rows) _row(r[0] as Map, r[1] as Map, cell),
        ]),
      ]),
    );
    final ar = _tbS(d, 'tbAr');
    return Container(
      // أسامة: الصورة لازم تبقى بنسبة 1.6 زي صور المكاتب التانية علشان واتساب يفتحها ويكبّرها صح (مش عريضة ومقطوعة)
      width: 740, constraints: const BoxConstraints(minHeight: 740 / 1.6), padding: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: const Color(0xFFF8FBF9), border: Border.all(color: _frame, width: 6)),
      foregroundDecoration: BoxDecoration(border: Border.all(color: _gold, width: 2)),
      child: Directionality(textDirection: TextDirection.ltr, child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: top == null ? null : 118,
          decoration: const BoxDecoration(gradient: _band, border: Border(bottom: BorderSide(color: _gold, width: 4))),
          child: Row(crossAxisAlignment: top == null ? CrossAxisAlignment.center : CrossAxisAlignment.stretch, children: [
            Expanded(child: _txt(const ['tbT', 'tbTa'], Padding(padding: const EdgeInsets.fromLTRB(22, 10, 22, 10), child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [ // عنوان طويل = يصغر، مايتقصّش
              Text(_tbS(d, 'tbT').toUpperCase(), textAlign: TextAlign.center, style: TextStyle(fontFamily: 'MessiriEn', fontFamilyFallback: const ['MessiriAr', 'Plex'], color: Colors.white, fontSize: top == null ? 29 : 34, height: 1.25, letterSpacing: 3)),
              Text(_tbS(d, 'tbTa'), textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: TextStyle(fontFamily: 'MessiriAr', fontFamilyFallback: const ['MessiriEn', 'Plex'], color: const Color(0xFFFFF1C4), fontSize: top == null ? 23 : 28, height: 1.45)),
            ]))))),
            if (top != null) pic(top, 188, onPhoto == null ? null : () => onPhoto!(tv as Map<String, dynamic>)),
          ]),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final e in groups.entries) card(e.key.split('\n').first, e.value),
          if (groups.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Add villas and units', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, color: kMuted))),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _txt(const ['tbEn', 'tbAr'], Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: _card.copyWith(borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: _frame, spreadRadius: 2)]),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 30, height: 30, decoration: const BoxDecoration(color: _gold, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: Colors.white, size: 20)),
              const SizedBox(width: 12),
              Flexible(child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (ar.isNotEmpty) Text(ar, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink)),
                Text(_tbS(d, 'tbEn'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink)),
              ])),
            ]),
          )),
          _txt(const ['tbName', 'tbPh'], Container(
            margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            decoration: BoxDecoration(gradient: _band, borderRadius: BorderRadius.circular(14), border: Border.all(color: _gold, width: 2)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(_tbS(d, 'tbName').toUpperCase(), style: const TextStyle(fontFamily: 'MessiriEn', fontFamilyFallback: ['MessiriAr', 'Plex'], color: Colors.white, fontSize: 20, letterSpacing: 1.5)),
              Container(width: 1.5, height: 20, margin: const EdgeInsets.symmetric(horizontal: 14), color: const Color(0x73FFFFFF)),
              Text(_tbS(d, 'tbPh'), style: const TextStyle(fontFamily: 'MessiriEn', fontFamilyFallback: ['MessiriAr', 'Plex'], color: Colors.white, fontSize: 28, letterSpacing: 2)),
            ]),
          )),
        ])),
      ])),
    );
  }

  TableRow _row(Map v, Map a, Widget Function(Widget, {double v, bool head, bool first, bool left}) cell) {
    final bk = truthy(a['booked']); final vn = Upd.vNo(v).isEmpty ? '—' : Upd.vNo(v);
    final pr = n0(a['mo']) > 0 ? n0(a['mo']) : n0(a['price']);
    final ink = bk ? const Color(0xFF9AA5A0) : _ink;
    final cs = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ink);
    // الوصف: أول جزء تقيل والباقي أهدى (Studio · Ground Floor)
    final ds = Upd.tbDesc(a).split(RegExp(r'\s+[–·-]\s+'));
    final onU = onUnit == null ? null : () => onUnit!(v as Map<String, dynamic>, a as Map<String, dynamic>);
    return TableRow(children: [
      _tap(onVilla == null ? null : () => onVilla!(v as Map<String, dynamic>), cell(Text(vn, textAlign: TextAlign.center, style: cs), first: true)),
      _tap(onU, cell(Container(width: 30, height: 30, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFEAF4EE), shape: BoxShape.circle, border: Border.all(color: const Color(0xFF9FCBAE), width: 1.5)),
          child: Text(str(a['no']).isEmpty ? '—' : str(a['no']), style: TextStyle(color: bk ? ink : const Color(0xFF1E4B48), fontSize: 16, fontWeight: FontWeight.w700))))),
      _tap(onU, cell(Text.rich(TextSpan(children: [
        TextSpan(text: ds.first, style: cs),
        if (ds.length > 1) TextSpan(text: ' · ${ds.skip(1).join(' · ')}', style: cs.copyWith(fontWeight: FontWeight.w600, color: bk ? ink : const Color(0xFF3E5B56))),
        // 🆕 علامة NEW — أسامة بيحطها ويشيلها بإيده من خانة الشقة، وبتختفي لو محجوزة
        if (truthy(a['nw']) && !bk) WidgetSpan(alignment: PlaceholderAlignment.middle, child: Container(margin: const EdgeInsets.only(left: 12), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(99)),
            child: const Text('NEW', style: TextStyle(color: Color(0xFF1E4B48), fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: .5)))),
      ]), textAlign: TextAlign.left), left: true)),
      _tap(onU, cell(bk ? const Text('BOOKED', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _rd, letterSpacing: 2))
          : Text(pr == 0 ? '—' : Upd.nf(pr), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _rd)))),
    ]);
  }
}
