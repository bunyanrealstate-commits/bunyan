import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/build.dart';
import '../core/store.dart';
import '../core/dups.dart';
import '../core/actions.dart';
import '../core/js.dart';
import 'theme.dart';
import 'units.dart';

const _c = Color(0xFFB45309);

/// 🔁 «لقيت حاجة متكررة»: كل تكرار بأصحابه، وزرار يفتح الاستديو تصلّحه، وزرار «عادي»
Future<void> openDups(BuildContext context) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: kBg, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
  builder: (ctx) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, ss) {
    final l = Dup.find(Store.I.S);
    return SafeArea(child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .85), child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(14, 14, 14, 18), children: [
      Row(children: [const Icon(Icons.copy_all_rounded, color: _c, size: 24), const SizedBox(width: 9), Expanded(child: Text(l.isEmpty ? Tr.t('مفيش حاجة متكررة') : l.length == 1 ? Tr.t('لقيت حاجة متكررة') : '${Tr.t('حاجات متكررة')} (${l.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18))), IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close))]),
      if (l.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(Tr.t('راجعها، ممكن تكون اتكتبت غلط. أنا ما غيّرتش حاجة.'), style: const TextStyle(color: kMuted, fontSize: 13))),
      for (final d in l) Padding(padding: const EdgeInsets.only(bottom: 10), child: Surf(r: 16, pad: const EdgeInsets.fromLTRB(14, 12, 14, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(d.t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: _c)), const SizedBox(height: 5),
        for (final x in d.l) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Container(width: 7, height: 7, decoration: const BoxDecoration(color: _c, shape: BoxShape.circle)), const SizedBox(width: 8), Expanded(child: Text(x, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)))])),
        const SizedBox(height: 9),
        Row(children: [
          if (d.uid.isNotEmpty && Act.unit(d.uid) != null) ...[Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: _c), onPressed: () async { await Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => UnitDetail(Act.unit(d.uid)!))); if (ctx.mounted) ss(() {}); }, child: Text(Tr.t('افتح الاستديو')))), const SizedBox(width: 9)],
          Expanded(child: OutlinedButton(onPressed: () async { Dup.accept(Store.I.S, d, Act.now()); await Store.I.save(log: '👌 متكرر وعادي: ${d.t}'); if (ctx.mounted) ss(() {}); }, child: Text(Tr.t('عادي، مش غلط')))),
        ]),
      ]))),
    ])));
  })));

/// ✍️ سطر تحت الخانة وانت بتكتب: بيظهر لوحده لو الرقم متسجل عند حد تاني
class DupHint extends StatelessWidget {
  final Listenable on; final String? Function() msg;
  const DupHint(this.on, this.msg, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: on, builder: (_, __) { String? m; try { m = msg(); } catch (_) {} return m == null ? const SizedBox.shrink() : DupLine(m); });
}

class DupLine extends StatelessWidget {
  final String m;
  const DupLine(this.m, {super.key});
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.fromLTRB(11, 8, 11, 9), decoration: BoxDecoration(color: const Color(0xFFFFF4DF), borderRadius: BorderRadius.circular(11), border: Border.all(color: _c.withOpacity(.5))), child: Row(children: [const Icon(Icons.warning_amber_rounded, color: _c, size: 21), const SizedBox(width: 8), Expanded(child: Text(m, textDirection: TextDirection.rtl, style: const TextStyle(color: _c, fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.45)))]));
}

/// شريط في أول الرئيسية: بيظهر بس لو فيه متكرر
class DupBar extends StatelessWidget {
  const DupBar({super.key});
  @override
  Widget build(BuildContext context) {
    if (kHakim) return const SizedBox.shrink();
    final l = Dup.find(Store.I.S); if (l.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: Material(color: const Color(0xFFFFF4DF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: _c.withOpacity(.45), width: 1.2)), child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () => openDups(context), child: Padding(padding: const EdgeInsets.fromLTRB(13, 10, 10, 11), child: Row(children: [
      const Icon(Icons.copy_all_rounded, color: _c, size: 24), const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l.length == 1 ? l.first.t : '${l.length} ${Tr.t('حاجات متكررة محتاجة مراجعة')}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: _c)), Text(l.length == 1 ? l.first.l.join('  +  ') : l.first.t, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B4A1B)))])),
      const Icon(Icons.chevron_right, color: _c),
    ])))));
  }
}

/// أول ما تكرار جديد يظهر (بعد أي حفظ من أي مكان) الشاشة تفتح لوحدها مرة واحدة
class DupWatch {
  static bool _open = false; static int _r = 0;
  static Future<void> check(BuildContext Function() ctx, bool Function() alive) async {
    if (kHakim || _open) return; final my = ++_r;
    await Future.delayed(const Duration(milliseconds: 1200)); if (my != _r || !alive() || _open) return;
    final l = Dup.find(Store.I.S); final seen = lst(Store.I.cfg['dupseen']).map(str).toSet(); final nw = l.where((d) => !seen.contains(d.key)).toList(); if (nw.isEmpty) return;
    _open = true; Store.I.cfg['dupseen'] = [for (final d in l) d.key]; await Store.I.saveCfg();
    if (alive()) await openDups(ctx());
    _open = false;
  }
}
