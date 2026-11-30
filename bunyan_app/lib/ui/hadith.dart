/// 📖 كارت الحديث الأخضر اللي بيطلع تحت (زي #hdth في القديم) + صفحة «📜 طبقات الصوفية»
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/hq.dart';
import 'theme.dart';
import 'i18n.dart';
import 'dialogs.dart';

class HadithOverlay extends StatefulWidget {
  const HadithOverlay({super.key});
  @override
  State<HadithOverlay> createState() => _HOState();
}

class _HOState extends State<HadithOverlay> {
  DateTime _lt = DateTime(2000);
  String? _id, _sh; bool _ld = false, _open = false;
  /// 💡 الشرح بيتجهز في الخلفية أول ما الكارت يظهر (ومش بيبان غير لما تدوس) — ولو القول طلع مقصوص ومش مفهوم بيتشال ويطلع غيره
  Future<void> _load(HQItem o) async {
    if (_id == o.id) return; _id = o.id; _sh = null; _ld = true; _open = false;
    final r = await HQ.sharh(o);
    if (!mounted || _id != o.id) return;
    if (r != null && r['ok'] == false && HQ.isQuote(o)) { await HQ.markBad(o.id); if (HQ.cur.value?.id == o.id) await HQ.skip(); return; }
    setState(() { _sh = r == null ? null : '${r['sharh']}'; _ld = false; });
  }

  /// لون حسب النوع: أقوال السلف بني/عنبري • القرآن أزرق نيلي • الأحاديث أخضر زمردي
  static ({Color a, Color bg, Color chip, String ic}) _pal(HQItem o) {
    if (HQ.isQuote(o)) return (a: const Color(0xFF8A4B12), bg: const Color(0xFFF3D9A8), chip: const Color(0xD9FFFFFF), ic: '📜');
    if (o.k.contains('القرآن') || o.id.startsWith('qur')) return (a: const Color(0xFF3730A3), bg: const Color(0xFFCDD3FA), chip: const Color(0xD9FFFFFF), ic: '📖');
    return (a: const Color(0xFF0B6B4F), bg: const Color(0xFFBEE5CF), chip: const Color(0xD9FFFFFF), ic: 'ﷺ');
  }

  Widget _btn({required IconData i, required Color c, required Color bg, required String tip, required VoidCallback on}) =>
      Tooltip(message: tip, child: InkWell(borderRadius: BorderRadius.circular(20), onTap: on, child: Container(width: 34, height: 34, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(i, color: c, size: 17))));

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<HQItem?>(valueListenable: HQ.cur, builder: (ctx, o, __) {
        final on = o != null;
        if (o != null && _id != o.id) WidgetsBinding.instance.addPostFrameCallback((_) => _load(o));
        final sh = o != null && _id == o.id ? _sh : null, ld = o != null && (_id != o.id || _ld), op = o != null && _id == o.id && _open;
        final bottom = MediaQuery.of(ctx).padding.bottom + 22;
        final w = MediaQuery.of(ctx).size.width * .9 > 420 ? 420.0 : MediaQuery.of(ctx).size.width * .9;
        return Positioned(
          left: 0, right: 0, bottom: bottom,
          child: IgnorePointer(ignoring: !on, child: AnimatedSlide(
            offset: on ? Offset.zero : const Offset(0, .25), duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic,
            child: AnimatedOpacity(opacity: on ? 1 : 0, duration: const Duration(milliseconds: 450), child: Center(child: o == null ? const SizedBox.shrink() : Builder(builder: (_) {
              final P = _pal(o);
              final copyTxt = '${o.t}${o.s.isEmpty ? '' : '\n— ${o.s}'}${sh == null || sh.isEmpty ? '' : '\n\n💡 الشرح: $sh'}';
              return GestureDetector(
              // المس مرتين ورا بعض للإخفاء (زي القديم)
              onTap: () { final n = DateTime.now(); if (n.difference(_lt).inMilliseconds < 450) { HQ.hide(); } else { _lt = n; } },
              child: Container(
                width: w,
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [P.bg, Color.lerp(P.bg, Colors.white, .35)!]), borderRadius: BorderRadius.circular(20), border: Border.all(color: P.a.withOpacity(.55), width: 2),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 28, offset: Offset(0, 10))]),
                clipBehavior: Clip.antiAlias,
                child: Directionality(textDirection: TextDirection.rtl, child: Material(color: Colors.transparent, child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(height: 7, color: P.a), // شريط اللون فوق
                  Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 0), child: Row(children: [
                    _btn(i: Icons.copy_rounded, c: Colors.white, bg: P.a, tip: 'نسخ', on: () { Clipboard.setData(ClipboardData(text: copyTxt)); toast(ctx, '📋 اتنسخ'); }),
                    const SizedBox(width: 8),
                    Expanded(child: Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: P.chip, borderRadius: BorderRadius.circular(30)),
                        child: Text(o.k, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: P.a, fontSize: 11.5, fontWeight: FontWeight.w800))))),
                    const SizedBox(width: 8),
                    _btn(i: Icons.close_rounded, c: const Color(0xFF6B7280), bg: const Color(0x14000000), tip: 'إخفاء', on: HQ.hide),
                  ])),
                  ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .5), child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 4), child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(o.t, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF1F2430), fontSize: 16, fontWeight: FontWeight.w800, height: 1.75)),
                    if (o.s.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(width: 18, height: 1.5, color: P.a.withOpacity(.4)), const SizedBox(width: 6),
                      Flexible(child: Text(o.s, textAlign: TextAlign.center, style: TextStyle(color: P.a.withOpacity(.85), fontSize: 11.5, fontWeight: FontWeight.w600))),
                      const SizedBox(width: 6), Container(width: 18, height: 1.5, color: P.a.withOpacity(.4)),
                    ])),
                    AnimatedSize(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: op && sh != null && sh.isNotEmpty
                        ? Container(width: double.infinity, margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            decoration: BoxDecoration(color: const Color(0xFFFFF4D1), borderRadius: BorderRadius.circular(14), border: const Border(right: BorderSide(color: Color(0xFFE0A100), width: 4))),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('💡 الشرح', style: TextStyle(color: Color(0xFF9A6700), fontSize: 12.5, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 4),
                              Text(sh, style: const TextStyle(color: Color(0xFF3B2F13), fontSize: 13.5, height: 1.75)),
                            ]))
                        : const SizedBox(width: double.infinity)),
                  ]))),
                  // زرار الشرح — بيفتح ويقفل
                  if (ld || (sh != null && sh.isNotEmpty)) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: SizedBox(width: double.infinity, child: TextButton(
                    style: TextButton.styleFrom(backgroundColor: op ? const Color(0x14000000) : const Color(0xFFFFE08A), foregroundColor: op ? const Color(0xFF4B5563) : const Color(0xFF6B4500),
                        padding: const EdgeInsets.symmetric(vertical: 9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    onPressed: ld ? null : () => setState(() => _open = !_open),
                    child: ld
                        ? const Row(mainAxisSize: MainAxisSize.min, children: [SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF9A6700))), SizedBox(width: 8), Text('بيجهّز الشرح…', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF9A6700)))])
                        : Text(op ? 'إخفاء الشرح ▲' : '💡 اضغط لعرض الشرح', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  ))),
                  const Padding(padding: EdgeInsets.fromLTRB(0, 6, 0, 8), child: Text('المس مرتين ورا بعض للإخفاء', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 9.5))),
                ]))),
              ));
            }))),
          )),
        );
      });
}

/* ───────── 📜 طبقات الصوفية (salafjs) ───────── */
class SalafPage extends StatefulWidget {
  const SalafPage({super.key});
  @override
  State<SalafPage> createState() => _SalafState();
}

class _SalafState extends State<SalafPage> {
  String q = '';
  @override
  void initState() { super.initState(); HQ.start(); _wait(); }
  Future<void> _wait() async { for (var i = 0; i < 60 && HQ.salaf == null; i++) { await Future.delayed(const Duration(seconds: 1)); } if (mounted) setState(() {}); }
  @override
  Widget build(BuildContext context) {
    final D = HQ.salaf;
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: AppBar(title: Text('📜 ${D == null ? 'طبقات الصوفية' : D['t']}')),
      body: D == null ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('⏳ بيحمّل الكتاب… (محتاج نت أول مرة بس)', textAlign: TextAlign.center))) : Builder(builder: (_) {
        final P = (D['p'] as List).cast<Map>(); final F = P.where((p) => p['f'] == 1 || p['f'] == true).toList();
        final byN = q.isEmpty ? P : P.where((p) => '${p['n']} ${p['a'] ?? ''}'.contains(q)).toList();
        final hits = <List>[]; if (q.isNotEmpty) { for (final p in P) { for (final x in p['q'] as List) { if (hits.length < 60 && (x[0] as String).contains(q)) hits.add([p, x]); } } }
        return ListView(padding: const EdgeInsets.all(14), children: [
          Text('${D['by']}', style: const TextStyle(color: kMuted)),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFF2F8F5), borderRadius: BorderRadius.circular(14)), child: Text('«${D['h'][0]}»\n— ${D['h'][1]}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.7))),
          const SizedBox(height: 12),
          if (F.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: [for (final p in F) ActionChip(label: Text('${p['n']}'), onPressed: () => _open(p))]),
          const SizedBox(height: 12),
          TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'دوّر على اسم أو كلمة…', isDense: true), onChanged: (v) => setState(() => q = v.trim())),
          const SizedBox(height: 8),
          Text('كل رجال الكتاب (${P.length})', style: const TextStyle(fontWeight: FontWeight.w900)),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final p in byN) OutlinedButton(onPressed: () => _open(p), child: Text('${p['n']}'))]),
          for (final h in hits) Card(child: Padding(padding: const EdgeInsets.all(12), child: Text('${h[1][0]}\n— ${h[0]['n']} • ${D['s'][h[1][2]]}', style: const TextStyle(height: 1.7)))),
        ]);
      }),
    ));
  }

  void _open(Map p) {
    final D = HQ.salaf!; final G = <int, List>{}; for (final x in p['q'] as List) { (G[x[2] as int] ??= []).add(x); }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: AppBar(title: Text('${p['n']} رحمه الله')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        if (p['a'] != null && '${p['a']}'.isNotEmpty) Text('ويُذكر: ${p['a']}', style: const TextStyle(color: kMuted)),
        for (final b in (p['b'] as List? ?? [])) Card(color: const Color(0xFFF2F8F5), child: Padding(padding: const EdgeInsets.all(12), child: Text('${b[0]}\n— ${D['s'][b[1]]}', style: const TextStyle(height: 1.7)))),
        if (p['x'] != null) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('ℹ️ ${p['x']}', style: const TextStyle(color: kMuted))),
        for (final e in G.entries) ...[
          Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text('📖 من «${D['s'][e.key]}» (${e.value.length})', style: const TextStyle(fontWeight: FontWeight.w900, color: kNavy))),
          for (final x in e.value) Card(child: InkWell(onLongPress: () { Clipboard.setData(ClipboardData(text: '${x[0]}\n— ${p['n']}')); toast(context, '📋 اتنسخ'); }, child: Padding(padding: const EdgeInsets.all(12), child: Text(x[1] == 1 ? '${x[0]}' : '«${x[0]}»', style: const TextStyle(height: 1.8, fontSize: 15))))),
        ],
      ]),
    ))));
  }
}
