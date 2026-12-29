import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/js.dart';
import '../core/actions.dart';
import '../core/ctpick.dart';
import 'theme.dart';
import 'dialogs.dart';

Future<T?> _sheet<T>(BuildContext context, Widget Function(BuildContext, StateSetter) b) => showModalBottomSheet<T>(context: context, isScrollControlled: true, backgroundColor: kBg, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
  builder: (ctx) => Directionality(textDirection: Tr.dir, child: Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom), child: SafeArea(child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .82), child: StatefulBuilder(builder: b))))));
Widget _title(BuildContext ctx, String t) => Row(children: [Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18))), IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close))]);

/// 👤 مين المؤجر؟ دوسة واحدة تحط الاسم ورقم الهوية
Future<Map<String, dynamic>?> pickLandlord(BuildContext context) => _sheet(context, (ctx, ss) {
      final S = Store.I.S; final l = CtPick.landlords(S);
      Future<void> edit([Map<String, dynamic>? p]) async {
        final o = await formDlg(ctx, p == null ? 'مؤجر جديد' : 'تعديل المؤجر', [FieldSpec('ar', 'الاسم بالعربي', v: p?['ar']), FieldSpec('en', 'الاسم بالإنجليزي', v: p?['en']), FieldSpec('lid', 'رقم الهوية', v: p?['lid'])]);
        if (o == null) return; final ar = (o['ar'] ?? '').trim(), en = (o['en'] ?? '').trim(), lid = (o['lid'] ?? '').trim();
        if (ar.isEmpty && en.isEmpty || lid.isEmpty) { if (ctx.mounted) toast(ctx, 'اكتب الاسم ورقم الهوية'); return; }
        if (!CtPick.luhn(lid) && ctx.mounted && !await confirmDlg(ctx, 'رقم الهوية ده شكله ناقص أو فيه رقم غلط. تحفظه برضه؟', ok: 'احفظ برضه')) return;
        if (p != null) CtPick.saveLL(S, {...p, 'x': true}, Act.uid); // لو رقم الهوية نفسه اتغير، القديم يختفي
        CtPick.saveLL(S, {'id': '', 'ar': ar, 'en': en, 'lid': lid}, Act.uid); await Store.I.save(log: '👤 مؤجر محفوظ: ${ar.isEmpty ? en : ar}'); if (ctx.mounted) ss(() {});
      }
      return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(14, 12, 14, 18), children: [
        _title(ctx, 'مين المؤجر؟'),
        for (final p in l) Padding(padding: const EdgeInsets.only(top: 8), child: Surf(r: 16, onTap: () => Navigator.pop(ctx, p), pad: const EdgeInsets.fromLTRB(14, 12, 4, 12), child: Row(children: [
          Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: kAc.withOpacity(.12), shape: BoxShape.circle), child: const Icon(Icons.person_rounded, color: kAc)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(str(p['ar']).isNotEmpty ? str(p['ar']) : str(p['en']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            if (str(p['ar']).isNotEmpty && str(p['en']).isNotEmpty) Text(str(p['en']), style: const TextStyle(fontSize: 12.5, color: kMuted)),
            Text(str(p['lid']), textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13, color: kMuted)),
          ])),
          PopupMenuButton<String>(onSelected: (v) async { if (v == 'e') { await edit(p); } else if (await confirmDlg(ctx, 'تشيل ${str(p['ar']).isNotEmpty ? p['ar'] : p['en']} من المؤجرين المحفوظين؟ العقود القديمة مش هتتغير.', ok: 'شيله')) { CtPick.saveLL(S, {...p, 'x': true}, Act.uid); await Store.I.save(log: '👤 شيل مؤجر محفوظ'); if (ctx.mounted) ss(() {}); } },
            itemBuilder: (_) => const [PopupMenuItem(value: 'e', child: Text('تعديل')), PopupMenuItem(value: 'x', child: Text('شيله من القايمة', style: TextStyle(color: kRed)))]),
        ]))),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('مؤجر جديد')),
      ]);
    });

/// 🏠 موضوع الإيجار: اختار الاستديو، عدّل في الكلام لو حبيت، وحطه في العقد. بيرجع (النص، الاختيار)
Future<(String, Map<String, dynamic>?)?> pickSubject(BuildContext context, String cur) {
  final t = TextEditingController(text: cur); Map<String, dynamic>? sel; var arab = CtPick.arabic(Store.I.S); var l = CtPick.subjects(Store.I.S, arab: arab);
  return _sheet(context, (ctx, ss) {
    // 🌐 عربي / English: بيبدأ بلغة باقي العقد
    Widget lg(String n, bool v) => Expanded(child: InkWell(borderRadius: BorderRadius.circular(10), onTap: () => ss(() {
      if (arab == v) return; arab = v; final u = str(sel?['u']); final same = sel != null && t.text.trim() == str(sel!['t']); l = CtPick.subjects(Store.I.S, arab: v); sel = u.isEmpty ? null : l.where((x) => x['u'] == u).firstOrNull; if (same && sel != null) t.text = str(sel!['t']);
    }), child: Container(padding: const EdgeInsets.symmetric(vertical: 8), alignment: Alignment.center, decoration: BoxDecoration(color: arab == v ? kAc : Colors.transparent, borderRadius: BorderRadius.circular(10)), child: Text(n, style: TextStyle(fontWeight: FontWeight.w700, color: arab == v ? Colors.white : kMuted)))));
    Widget row(Map<String, dynamic> x) { final on = identical(sel, x); final u = str(x['u']).replaceAll(RegExp(r'\s*\([^)]*\)'), ''); return Padding(padding: const EdgeInsets.only(top: 7), child: Material(color: on ? const Color(0xFFE3F4F1) : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: on ? kAc : const Color(0xFFE3E8EE), width: on ? 1.6 : 1)), child: InkWell(borderRadius: BorderRadius.circular(14),
      onTap: () => ss(() { sel = x; t.value = TextEditingValue(text: str(x['t']), selection: TextSelection.collapsed(offset: str(x['t']).length)); }),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10), child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (u.isNotEmpty) Text(u, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)), Text(str(x['t']), style: TextStyle(fontSize: u.isEmpty ? 14 : 12.5, color: u.isEmpty ? kInk : kMuted))])),
        if (x['free'] == true) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFFEF0D9), borderRadius: BorderRadius.circular(99)), child: const Text('فاضي', style: TextStyle(color: Color(0xFFB45309), fontWeight: FontWeight.w700, fontSize: 12.5))),
        if (on) const Padding(padding: EdgeInsetsDirectional.only(start: 8), child: Icon(Icons.check_circle, color: kAc, size: 21)),
      ]))))); }
    final a = l.where((x) => str(x['u']).isNotEmpty).toList(), b = l.where((x) => str(x['u']).isEmpty).toList();
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 4), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _title(ctx, 'موضوع الإيجار'),
        Container(margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: const Color(0xFFE6EBF0), borderRadius: BorderRadius.circular(13)), child: Row(children: [lg('عربي', true), lg('English', false)])),
        TextField(controller: t, minLines: 1, maxLines: 3, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600), decoration: InputDecoration(hintText: 'اختار من تحت، أو اكتب هنا', border: const OutlineInputBorder(), filled: true, fillColor: Colors.white, suffixIcon: IconButton(tooltip: 'امسح', icon: const Icon(Icons.close, size: 18), onPressed: () => ss(() { t.clear(); sel = null; })))),
        const SizedBox(height: 9),
        FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: () => Navigator.pop(ctx, (t.text.trim(), sel)), child: const Text('حطه في العقد', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5))),
      ])),
      Flexible(child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(14, 2, 14, 18), children: [
        for (final x in a) row(x),
        if (b.isNotEmpty) const Padding(padding: EdgeInsets.fromLTRB(4, 16, 4, 0), child: Text('كتبتها في عقود قبل كده', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
        for (final x in b) row(x),
      ])),
    ]);
  });
}
