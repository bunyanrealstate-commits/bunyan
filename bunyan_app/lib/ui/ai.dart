import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'i18n.dart';
import '../core/ai.dart';
import '../core/agent.dart';
import '../core/js.dart';
import '../core/native.dart';
import '../core/store.dart';
import '../core/reminders.dart';
import 'theme.dart';
import 'dialogs.dart';
import 'shell.dart';
import 'ai_bot.dart';

/// 🤖 المساعد الشخصي — بيجاوب من أرقامك، يكتب واتساب، ينصح، وينفّذ بعد موافقتك، ويتعلم من تصحيحاتك
class AiPage extends StatefulWidget {
  const AiPage({super.key});
  @override
  State<AiPage> createState() => _AiState();
}

class _Msg { final String r; final String t; final List<AgentAct> acts; final List<Map<String, String>> wa; _Msg(this.r, this.t, [this.acts = const [], this.wa = const []]); }

/// 🤖 المحادثة نفسها عايشة برّه الصفحة: تسأل وتخرج تشوف حاجة تانية، ولما الرد يجهز يجيلك تنبيه
class AiChat extends ChangeNotifier {
  static final I = AiChat();
  final h = <_Msg>[];
  bool busy = false, unread = false, open = false;
  /// الصفحة الرئيسية بتسجّل هنا علشان تطلع «الرد جاهز — افتح»
  static void Function(String preview)? onReady;

  Future<void> send(String q) async {
    q = q.trim(); if (q.isEmpty || busy) return;
    final hist = [for (final m in h) {'r': m.r, 't': [if (m.t.isNotEmpty) m.t, for (final a in m.acts) '[تعديل: ${a.err ?? a.desc} — ${a.err != null ? 'مرفوض من البرنامج' : a.state == 'done' ? 'أسامه وافق واتنفذ' : a.state == 'no' ? 'أسامه رفضه' : a.state == 'err' ? 'فشل: ${a.result}' : 'لسه مستني موافقة، ما اتنفذش'}]'].join('\n')}];
    h.add(_Msg('u', q)); busy = true; notifyListeners();
    AgentOut o;
    try { o = await Agent.run(q, hist, Ws.I.resolve()); } catch (e) { o = AgentOut('⚠️ $e', [], []); }
    h.add(_Msg('a', o.text, o.acts, o.wa)); busy = false;
    if (!open) {
      unread = true;
      final pv = o.text.isNotEmpty ? o.text.replaceAll('**', '') : (o.acts.isNotEmpty ? o.acts.first.desc : (o.wa.isNotEmpty ? '💬 رسالة واتساب جاهزة' : ''));
      Rem.now('🤖 المساعد الشخصي رد عليك', pv.length > 160 ? '${pv.substring(0, 160)}…' : pv);
      onReady?.call(pv);
    }
    notifyListeners();
  }
  void clear() { h.clear(); unread = false; notifyListeners(); }
  void changed() => notifyListeners();
}

class _AiState extends State<AiPage> {
  final c = TextEditingController(); final sc = ScrollController();
  AiChat get A => AiChat.I;
  List<_Msg> get h => A.h;
  bool get busy => A.busy;
  void _ch() { if (mounted) { setState(() {}); _down(); } }
  @override
  void initState() { super.initState(); A.open = true; A.unread = false; A.addListener(_ch); Ai.models(); WidgetsBinding.instance.addPostFrameCallback((_) { A.changed(); _down(); }); }
  @override
  void dispose() { A.removeListener(_ch); A.open = false; c.dispose(); sc.dispose(); super.dispose(); }
  static const sug = ['لخّصلي وضعي المالي', 'مين متأخر في الإيجار؟', 'إيه الدفعات اللي عليا الشهر ده؟', 'رصيدي هيكفي دفعات الشهرين الجايين؟', 'عقود بتخلص قريب؟', 'صرفت كام على البنزين الشهر ده؟', 'أفتح استديو جديد ولا أستنى؟', 'اكتب رسالة لعميل عايز استديو مفروش 3500', 'فكّرني بكرة الساعة 10 أكلم الشركة'];

  Future<void> _send([String? q0]) async {
    final q = (q0 ?? c.text).trim(); if (q.isEmpty || busy) return;
    c.clear();
    await A.send(q);
  }
  void _down() async { await Future.delayed(const Duration(milliseconds: 60)); if (sc.hasClients) sc.animateTo(sc.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut); }

  Future<void> _do(AgentAct a) async {
    if (a.run == null) return;
    setState(() => a.state = '…');
    try {
      final r = await a.run!();
      if (r == 'open_contract') { if (mounted) { Navigator.of(context).popUntil((x) => x.isFirst); Shell.go(6); } a.state = 'done'; a.result = 'العقد جاهز'; }
      else { a.state = 'done'; a.result = r; }
    } catch (e) { a.state = 'err'; a.result = '$e'; }
    if (mounted) setState(() {});
  }

  Widget _act(AgentAct a) {
    final done = a.state == 'done', no = a.state == 'no', bad = a.err != null || a.state == 'err';
    final col = bad ? kRed : done ? kOk : no ? kMuted : const Color(0xFF2563EB);
    return Container(
      margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Color.lerp(Colors.white, col, .07), borderRadius: BorderRadius.circular(12), border: Border.all(color: Color.lerp(Colors.white, col, .4)!)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(a.err != null ? '⚠️ ${a.err}' : a.desc, style: TextStyle(fontWeight: FontWeight.w800, height: 1.45, decoration: no ? TextDecoration.lineThrough : null, color: no ? kMuted : kInk)),
        const SizedBox(height: 6),
        if (a.err == null && a.state == 'wait') Row(children: [
          FilledButton.icon(onPressed: () => _do(a), icon: const Icon(Icons.check, size: 18), label: const Text('نفّذ')),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => setState(() => a.state = 'no'), child: const Text('لأ')),
        ])
        else if (a.state == '…') const LinearProgressIndicator()
        else if (done) Text('✅ ${a.result ?? 'اتعمل'}', style: const TextStyle(color: kOk, fontWeight: FontWeight.w800))
        else if (no) const Text('اتلغى', style: TextStyle(color: kMuted))
        else if (a.state == 'err') Text('⚠️ ${a.result}', style: const TextStyle(color: kRed)),
      ]),
    );
  }

  Widget _wa(Map<String, String> w) {
    final ph = (w['phone'] ?? '').replaceAll(RegExp(r'[^\d]'), '');
    return Container(
      margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFFEFFAF2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF9AD8AE))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('💬 رسالة واتساب${(w['to'] ?? '').isEmpty ? '' : ' لـ ${w['to']}'}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1E7A43))),
        const SizedBox(height: 6),
        SelectableText(w['text'] ?? '', style: const TextStyle(height: 1.55)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366)), onPressed: () async {
            final u = 'https://wa.me/${ph.isEmpty ? '' : ph}?text=${Uri.encodeComponent(w['text'] ?? '')}';
            if (!await Native.openUrl(u)) await Share.share(w['text'] ?? '');
          }, icon: const Icon(Icons.send, size: 18), label: Text(ph.isEmpty ? 'افتح واتساب' : 'ابعت على واتساب')),
          OutlinedButton(onPressed: () { Clipboard.setData(ClipboardData(text: w['text'] ?? '')); toast(context, '✅ اتنسخت'); }, child: const Text('انسخ')),
        ]),
      ]),
    );
  }

  Future<void> _memPage() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, ss) {
      final M = objs(Agent.mem);
      return Scaffold(
        appBar: AppBar(title: const Text('🧠 اللي المساعد الشخصي اتعلمه')),
        floatingActionButton: FloatingActionButton.extended(onPressed: () async {
          final o = await formDlg(ctx, 'علّمه حاجة جديدة', [FieldSpec('t', 'القاعدة أو المعلومة')]);
          if (o == null || (o['t'] ?? '').trim().isEmpty) return; await Agent.learn(o['t']!); ss(() {});
        }, icon: const Icon(Icons.add), label: const Text('علّمه')),
        body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
          const Text('كل اللي بتصحّحه أو تقوله «افتكر» بيتحفظ هنا، والمساعد بيمشي عليه في كل رد.', style: TextStyle(color: kMuted)),
          const SizedBox(height: 10),
          // 📥 يتعلم من Gemini
          Card(color: const Color(0xFFEEF2FF), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('📥 علّمه من Gemini', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: Color(0xFF3730A3))),
            const SizedBox(height: 4),
            const Text('اسأل Gemini زي ما انت متعود، ولما رده يعجبك: انسخ الرد (زرار النسخ تحت رد Gemini) وتعالى هنا. المساعد بيحفظ سؤالك والرد، ويفهم Gemini فهمك إزاي وجاب الإجابة منين ورتّبها إزاي — ويرد عليك بعد كده بنفس الطريقة.', style: TextStyle(height: 1.5, fontSize: 13)),
            const SizedBox(height: 8),
            FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF4F46E5)), onPressed: () => _gemAdd(ctx, ss), icon: const Icon(Icons.download), label: Text('ضيف سؤال ورد من Gemini${Agent.gex.isEmpty ? '' : ' (اتعلم من ${Agent.gex.length})'}')),
          ]))),
          for (final x in objs(Agent.gex).reversed) Card(child: ExpansionTile(
            leading: Text(str(x['l']).isEmpty ? '⏳' : '✨', style: const TextStyle(fontSize: 20)),
            title: Text(str(x['q']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            subtitle: Text('رد Gemini • ${str(x['at'])}', style: const TextStyle(fontSize: 11.5, color: kMuted)),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10), expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (str(x['l']).isNotEmpty) ...[const Text('🧠 اللي اتعلمه:', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF3730A3))), SelectableText(str(x['l']), style: const TextStyle(height: 1.55)), const Divider()],
              if (str(x['l']).isEmpty) TextButton.icon(onPressed: () async { toast(ctx, '⏳ بيحلّل الرد…'); final q = str(x['q']), a = str(x['a']); Agent.gex.removeWhere((y) => y is Map && y['id'] == x['id']); final l = await Agent.learnGemini(q, a); ss(() {}); if (ctx.mounted) toast(ctx, l.isEmpty ? '⚠️ محصلش تحليل دلوقتي (النت أو حد جوجل) — بس السؤال والرد محفوظين وبيتعلم منهم' : '✅ اتعلم'); }, icon: const Icon(Icons.refresh), label: const Text('حلّل الرد تاني')),
              const Text('رد Gemini:', style: TextStyle(fontWeight: FontWeight.w800, color: kMuted)),
              SelectableText(str(x['a']).length > 2500 ? '${str(x['a']).substring(0, 2500)}…' : str(x['a']), style: const TextStyle(height: 1.5, fontSize: 13)),
              Align(alignment: AlignmentDirectional.centerEnd, child: TextButton.icon(onPressed: () async { Agent.gex.removeWhere((y) => y is Map && y['id'] == x['id']); await Store.I.save(log: '🗑 مسحت مثال Gemini من المساعد الشخصي'); ss(() {}); }, icon: const Icon(Icons.delete_outline, color: kRed), label: const Text('امسح', style: TextStyle(color: kRed)))),
            ],
          )),
          const SizedBox(height: 6),
          const Text('🧠 القواعد والتصحيحات', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 10),
          if (M.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Text('لسه ماتعلمش حاجة — صحّحه أو قوله «افتكر إن…»', textAlign: TextAlign.center)),
          for (final x in M) Card(child: ListTile(title: Text(str(x['t'])), subtitle: Text(str(x['at'])), trailing: IconButton(icon: const Icon(Icons.delete_outline, color: kRed), onPressed: () async {
            Agent.mem.removeWhere((y) => y is Map && y['id'] == x['id']); await Store.I.save(log: '🧠 مسحت قاعدة من المساعد الشخصي'); ss(() {});
          }))),
        ]),
      );
    }))));
    if (mounted) setState(() {});
  }

  /// 📥 سؤالك لـ Gemini + رده (الرد بيتلزق لوحده من الحافظة لو انت ناسخه)
  Future<void> _gemAdd(BuildContext ctx, StateSetter ss) async {
    var clip = '';
    try { clip = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? ''; } catch (_) {}
    if (!ctx.mounted) return;
    final o = await formDlg(ctx, '📥 علّمه من Gemini', [
      FieldSpec('q', 'سؤالك اللي سألته لـ Gemini (زي ما كتبته)', type: 'm'),
      FieldSpec('a', 'رد Gemini (الصقه هنا)', type: 'm', v: clip.length > 40 ? clip : ''),
    ]);
    if (o == null || !ctx.mounted) return;
    final q = (o['q'] ?? '').trim(), a = (o['a'] ?? '').trim();
    if (q.isEmpty || a.isEmpty) { toast(ctx, 'محتاج السؤال والرد الاتنين'); return; }
    toast(ctx, '⏳ بيحفظ ويفهم Gemini جاوب إزاي…');
    final l = await Agent.learnGemini(q, a);
    ss(() {});
    if (ctx.mounted) toast(ctx, l.isEmpty ? '✅ اتحفظ — التحليل هيتعمل لما النت/جوجل يبقوا تمام (دوس «حلّل الرد تاني»)' : '✅ اتعلم من رد Gemini');
  }

  /// 🔑 تغيير مفتاح المساعد من غير حد يساعدك
  Future<void> _keyDlg() async {
    final t = TextEditingController(); String? er; var wait = false;
    await showDialog<void>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, ss) => AlertDialog(
      title: const Text('🔑 مفتاح المساعد (مجاني)'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(Ai.on ? 'فيه مفتاح محفوظ. غيّره بس لو المساعد قالك إن المفتاح فيه مشكلة.' : 'مرة واحدة بس.', style: const TextStyle(height: 1.6)),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () => Native.openUrl('https://aistudio.google.com/apikey'), icon: const Icon(Icons.open_in_new), label: const Text('1. افتح صفحة جوجل واعمل مفتاح')),
        const SizedBox(height: 10),
        TextField(controller: t, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: '2. الصق المفتاح هنا', errorText: er, errorMaxLines: 3, border: const OutlineInputBorder())),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: wait ? null : () async {
        ss(() { wait = true; er = null; }); final e = await Ai.setKey(t.text); if (!ctx.mounted) return;
        if (e != null) { ss(() { wait = false; er = e; }); return; }
        Navigator.pop(ctx); if (mounted) { setState(() {}); toast(context, '✅ المفتاح شغال واتحفظ'); }
      }, child: Text(wait ? 'بجرّبه…' : '3. احفظ'))],
    ))));
  }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: Tr.dir, child: Scaffold(
        appBar: AppBar(title: const Row(mainAxisSize: MainAxisSize.min, children: [AiBot(size: 34), SizedBox(width: 8), Text('المساعد الشخصي')]), actions: [
          IconButton(tooltip: 'مفتاح المساعد', onPressed: _keyDlg, icon: const Icon(Icons.key_outlined)),
          IconButton(tooltip: 'اللي اتعلمه', onPressed: _memPage, icon: Badge(isLabelVisible: Agent.mem.isNotEmpty || Agent.gex.isNotEmpty, label: Text('${Agent.mem.length + Agent.gex.length}'), child: const Icon(Icons.psychology_outlined))),
          if (h.isNotEmpty) IconButton(tooltip: 'محادثة جديدة', onPressed: busy ? null : A.clear, icon: const Icon(Icons.refresh)),
        ]),
        body: Column(children: [
          if (!Ai.on) Card(color: const Color(0xFFFFF7E6), child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [const Expanded(child: Text('مفتاح Gemini المجاني مش موجود على الجهاز ده.')), FilledButton(onPressed: _keyDlg, child: const Text('حط المفتاح'))]))),
          Expanded(child: ListView(controller: sc, padding: const EdgeInsets.all(12), children: [
            if (h.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14), margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF)]), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFD6D3F5))),
                child: const Text('أهلاً يا أسامه 👋\nأنا عارف أرقامك وشغلك. اسألني، أو قولي أعمل حاجة: «فلان دفع الإيجار»، «سجّل مصروف 200 تنضيف»، «فكّرني بكرة»، «اكتب رسالة لعميل»… وأنا أجهّزها وانت توافق.\nولو غلطت صحّحني وأنا هتعلم.', style: TextStyle(height: 1.6)),
              ),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final s in sug) ActionChip(label: Text(s, style: const TextStyle(fontSize: 12.5)), onPressed: () => _send(s))]),
            ],
            for (final m in h) Align(
              alignment: m.r == 'u' ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(11), constraints: const BoxConstraints(maxWidth: 560),
                decoration: BoxDecoration(color: m.r == 'u' ? const Color(0xFF2563EB) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: m.r == 'u' ? const Color(0xFF2563EB) : kBd)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                  if (m.t.isNotEmpty) SelectableText(m.t.replaceAll('**', ''), style: TextStyle(color: m.r == 'u' ? Colors.white : kInk, height: 1.55)),
                  for (final a in m.acts) _act(a),
                  for (final w in m.wa) _wa(w),
                ]),
              ),
            ),
            if (busy) const Padding(padding: EdgeInsets.all(12), child: Text('🧠 بيفكر… تقدر تخرج تشوف حاجة تانية، وهنبهك أول ما الرد يجهز', style: TextStyle(color: kMuted, height: 1.5))),
          ])),
          SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
            Expanded(child: TextField(controller: c, minLines: 1, maxLines: 4, textInputAction: TextInputAction.send, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'اسأل أو قولي أعمل إيه…', border: OutlineInputBorder()))),
            const SizedBox(width: 6),
            IconButton.filled(onPressed: busy ? null : _send, icon: const Icon(Icons.send)),
          ]))),
        ]),
      ));
}
