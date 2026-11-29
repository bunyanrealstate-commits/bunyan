import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/js.dart';
import 'theme.dart';
import 'dialogs.dart';
import 'dash.dart';
import '../core/build.dart';

/// 🚗 مصاريف السيارة — حاجة خاصة بأسامه، منفصلة تماماً عن حسابات البرنامج:
/// مخزنة في S['car'] بس — المحرك (الكاش/الربح/الدفتر) مابيقراهاش.
/// العربية شراكة مع حكيم: بتتبعتله في hakim-n.json وبتظهر في نسخته للعرض بس.
class CarPage extends StatefulWidget {
  const CarPage({super.key});
  @override
  State<CarPage> createState() => _CarState();
}

const carKinds = [
  ['fuel', '⛽', 'بنزين'],
  ['srv', '🔧', 'صيانة'],
  ['wash', '🧽', 'غسيل'],
  ['salik', '🛣', 'سالك'],
  ['park', '🅿️', 'باركنج'],
  ['fine', '🚨', 'مخالفات'],
  ['ins', '📄', 'تأمين وتسجيل'],
  ['oth', '🧾', 'تانية'],
];
List<String> carKind(String k) => carKinds.firstWhere((x) => x[0] == k, orElse: () => carKinds.last);

String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
const _mo = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
String _ymName(String ym) { final p = ym.split('-'); final m = int.tryParse(p.length > 1 ? p[1] : '') ?? 1; return '${_mo[(m - 1).clamp(0, 11)]} ${p[0]}'; }

class _CarState extends State<CarPage> {
  String kf = '';
  final open = <String>{};

  List<Map<String, dynamic>> get all {
    final l = objs(Store.I.S['car']).toList();
    l.sort((a, b) { final c = str(b['d']).compareTo(str(a['d'])); return c != 0 ? c : n0(b['t']).compareTo(n0(a['t'])); });
    return l;
  }

  double _sum(Iterable<Map<String, dynamic>> l) => l.fold<double>(0, (s, x) => s + n0(x['a']));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Store.I, builder: (context, _) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final from30 = _ymd(today.subtract(const Duration(days: 29)));
      final ymNow = _ymd(today).substring(0, 7);
      final L = all;
      final last30 = L.where((x) => str(x['d']).compareTo(from30) >= 0 && str(x['d']).compareTo(_ymd(today)) <= 0);
      final thisMo = L.where((x) => str(x['d']).startsWith(ymNow));
      final tot = _sum(L);
      // شهر بشهر
      final months = <String, List<Map<String, dynamic>>>{};
      for (final x in L) { if (kf.isNotEmpty && str(x['k']) != kf) continue; final ym = str(x['d']).length >= 7 ? str(x['d']).substring(0, 7) : '؟'; (months[ym] ??= []).add(x); }
      // حسب النوع
      final byK = <String, double>{};
      for (final x in L) { byK[str(x['k'])] = (byK[str(x['k'])] ?? 0) + n0(x['a']); }
      final kK = byK.keys.toList()..sort((a, b) => byK[b]!.compareTo(byK[a]!));
      final first = L.isEmpty ? null : DateTime.tryParse(str(L.last['d']));
      final days = first == null ? 0 : today.difference(first).inDays + 1;
      final avgMo = days < 1 ? 0.0 : tot / days * 30;

      return Directionality(textDirection: Tr.dir, child: Scaffold(
        appBar: AppBar(title: const Text('🚗 مصاريف السيارة')),
        floatingActionButton: kHakim ? null : FloatingActionButton.extended(onPressed: () => _edit(context, null), icon: const Icon(Icons.add), label: const Text('مصروف جديد')),
        body: ListView(padding: const EdgeInsets.fromLTRB(12, 10, 12, 100), children: [
          Container(
            padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(color: const Color(0xFFFFF7E6), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF4D9A6))),
            child: Text(kHakim ? '👁 مصاريف العربية اللي أسامه بيسجّلها — للعرض بس، ومنفصلة عن حسابات البرنامج.' : '🔒 منفصلة عن حسابات البرنامج: مابتأثرش على الكاش ولا الربح ولا الدفتر. حكيم بيشوفها في نسخته للعرض بس (شريكك في العربية).', style: TextStyle(fontSize: 12.5, height: 1.5)),
          ),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: BStat('آخر 30 يوم', _sum(last30), c: const Color(0xFFE11D48), sub: '${last30.length} مصروف • من ${from30.substring(5).split('-').reversed.join('/')}')),
            const SizedBox(width: 10),
            Expanded(child: BStat('الشهر ده (${_mo[now.month - 1]})', _sum(thisMo), c: const Color(0xFFD97706), sub: '${thisMo.length} مصروف')),
          ]),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: BStat('إجمالي المصاريف كلها', tot, c: const Color(0xFF4F46E5), sub: first == null ? 'لسه مفيش' : 'من ${str(L.last['d']).split('-').reversed.join('/')}')),
            const SizedBox(width: 10),
            Expanded(child: BStat('متوسط الشهر', avgMo, c: const Color(0xFF0F766E), sub: days < 30 ? 'تقريبي (أقل من شهر داتا)' : 'على ${(days / 30).toStringAsFixed(1)} شهر')),
          ]),
          if (L.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: BCard(c: const Color(0xFF0284C7), title: '🤝 القسمة بالنص (أسامه وحكيم)', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [const Expanded(child: Text('نصيب كل واحد — آخر 30 يوم')), ptxt(money(_sum(last30) / 2), style: const TextStyle(fontWeight: FontWeight.w800))]),
            const SizedBox(height: 4),
            Row(children: [const Expanded(child: Text('نصيب كل واحد — الشهر ده')), ptxt(money(_sum(thisMo) / 2), style: const TextStyle(fontWeight: FontWeight.w800))]),
            const SizedBox(height: 4),
            Row(children: [const Expanded(child: Text('نصيب كل واحد — الإجمالي')), ptxt(money(tot / 2), style: const TextStyle(fontWeight: FontWeight.w800))]),
          ]))),
          if (kK.isNotEmpty) ...[
            const SecHead('📊 حسب النوع'),
            BCard(c: const Color(0xFF4F46E5), child: Column(children: [
              for (final k in kK) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
                SizedBox(width: 120, child: Text('${carKind(k)[1]} ${carKind(k)[2]}', style: const TextStyle(fontWeight: FontWeight.w700))),
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: tot <= 0 ? 0 : byK[k]! / tot, minHeight: 9, backgroundColor: kBd, color: const Color(0xFF4F46E5)))),
                const SizedBox(width: 8),
                SizedBox(width: 80, child: ptxt(money(byK[k]!), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800))),
              ])),
            ])),
          ],
          SecHead('🗓 شهر بشهر', sub: kf.isEmpty ? null : '${carKind(kf)[1]} ${carKind(kf)[2]} بس'),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ChoiceChip(label: const Text('الكل'), selected: kf.isEmpty, labelStyle: TextStyle(color: kf.isEmpty ? Colors.white : kInk, fontWeight: FontWeight.w700), onSelected: (_) => setState(() => kf = ''))),
            for (final k in carKinds) Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ChoiceChip(label: Text('${k[1]} ${k[2]}'), selected: kf == k[0], labelStyle: TextStyle(color: kf == k[0] ? Colors.white : kInk, fontWeight: FontWeight.w700), onSelected: (_) => setState(() => kf = kf == k[0] ? '' : k[0]))),
          ])),
          const SizedBox(height: 8),
          if (months.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Text('لسه مفيش مصاريف — دوس «مصروف جديد» تحت', textAlign: TextAlign.center, style: TextStyle(color: kMuted))),
          for (final ym in months.keys) BCard(
            c: ym == ymNow ? const Color(0xFFD97706) : const Color(0xFF475569),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              InkWell(onTap: () => setState(() => open.contains(ym) ? open.remove(ym) : open.add(ym)), child: Row(children: [
                Expanded(child: Text('${_ymName(ym)}  •  ${months[ym]!.length} مصروف', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                ptxt(money(_sum(months[ym]!)), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFFE11D48))),
                Icon(open.contains(ym) != (ym == ymNow) ? Icons.expand_less : Icons.expand_more, color: kMuted),
              ])),
              if (open.contains(ym) != (ym == ymNow)) ...[
                const Divider(height: 14),
                for (final x in months[ym]!) ListTile(
                  dense: true, contentPadding: EdgeInsets.zero,
                  leading: Text(carKind(str(x['k']))[1], style: const TextStyle(fontSize: 22)),
                  title: Text(str(x['n']).isEmpty ? carKind(str(x['k']))[2] : '${carKind(str(x['k']))[2]} — ${str(x['n'])}', maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(str(x['d']).split('-').reversed.join('/')),
                  trailing: ptxt(money(n0(x['a'])), style: const TextStyle(fontWeight: FontWeight.w800)),
                  onTap: kHakim ? null : () => _edit(context, x),
                ),
              ],
            ]),
          ),
        ]),
      ));
    });
  }

  Future<void> _edit(BuildContext context, Map<String, dynamic>? x) async {
    final a = TextEditingController(text: x == null ? '' : moneyRaw(n0(x['a'])).replaceAll(',', ''));
    final n = TextEditingController(text: x == null ? '' : str(x['n']));
    var k = x == null ? 'fuel' : str(x['k']);
    var d = x == null ? _ymd(DateTime.now()) : str(x['d']);
    final r = await showModalBottomSheet<String>(context: context, isScrollControlled: true, builder: (ctx) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, set) => Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(x == null ? '🚗 مصروف سيارة جديد' : '✏️ تعديل المصروف', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final c in carKinds) ChoiceChip(label: Text('${c[1]} ${c[2]}'), selected: k == c[0], labelStyle: TextStyle(color: k == c[0] ? Colors.white : kInk, fontWeight: FontWeight.w700), onSelected: (_) => set(() => k = c[0])),
        ]),
        const SizedBox(height: 12),
        TextField(controller: a, autofocus: x == null, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800), decoration: const InputDecoration(labelText: 'المبلغ (درهم)', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async { final p = await showDatePicker(context: ctx, initialDate: DateTime.tryParse(d) ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2035)); if (p != null) set(() => d = _ymd(p)); },
          child: InputDecorator(decoration: const InputDecoration(labelText: 'التاريخ', border: OutlineInputBorder(), suffixIcon: Icon(Icons.calendar_month)), child: Text(d.split('-').reversed.join('/'))),
        ),
        const SizedBox(height: 10),
        TextField(controller: n, decoration: const InputDecoration(labelText: 'ملاحظة (اختياري) — مثلاً: تغيير زيت، محطة…', border: OutlineInputBorder())),
        const SizedBox(height: 14),
        Row(children: [
          if (x != null) TextButton.icon(onPressed: () => Navigator.pop(ctx, 'del'), icon: const Icon(Icons.delete_outline, color: kRed), label: const Text('امسح', style: TextStyle(color: kRed))),
          const Spacer(),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(Tr.t('إلغاء'))),
          const SizedBox(width: 6),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'ok'), child: Text(Tr.t('حفظ'))),
        ]),
      ])),
    ))));
    if (r == null || !context.mounted) return;
    final st = Store.I;
    final l = objs(st.S['car']).toList();
    if (r == 'del' && x != null) {
      if (!await confirmDlg(context, 'تمسح المصروف ده؟ (${money(n0(x['a']))})', ok: 'امسح')) return;
      final xid = str(x['id']);
      l.removeWhere((e) => str(e['id']) == xid);
      st.S['car'] = l;
      await st.save(log: '🚗 مسح مصروف سيارة');
      if (context.mounted) toast(context, '🗑 اتمسح');
      return;
    }
    final v = double.tryParse(a.text.replaceAll(',', '').replaceAll('٫', '.').trim().replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}'));
    if (v == null || v <= 0) { toast(context, '⚠️ اكتب المبلغ'); return; }
    final o = <String, dynamic>{'id': x == null ? Store.uid() : str(x['id']), 'd': d, 'a': v, 'k': k, 'n': n.text.trim(), 't': x == null ? DateTime.now().millisecondsSinceEpoch : n0(x['t']).toInt()};
    if (x == null) { l.add(o); } else { final xid = str(x['id']); final i = l.indexWhere((e) => str(e['id']) == xid); if (i >= 0) { l[i] = o; } else { l.add(o); } }
    st.S['car'] = l;
    await st.save(log: x == null ? '🚗 مصروف سيارة: ${carKind(k)[2]} ${moneyRaw(v)}' : '🚗 تعديل مصروف سيارة');
    if (context.mounted) toast(context, '✅ اتسجّل');
  }
}
