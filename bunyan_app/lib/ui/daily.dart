import 'package:flutter/material.dart';
import '../core/daily.dart';
import '../core/engine.dart';
import 'i18n.dart';
import 'theme.dart';

/// 📋 تقرير آخر اليوم — مختصر: اللي اتعمل النهارده • المستحق النهارده • الأسبوع الجاي • المتأخر
class DailyPage extends StatefulWidget {
  const DailyPage({super.key});
  @override
  State<DailyPage> createState() => _DailyState();
}

class _DailyState extends State<DailyPage> {
  int back = 0; // 0 = النهارده، 1 = امبارح…
  @override
  void initState() { super.initState(); Daily.markSeen(); }

  static const _ar = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  static const _wd = ['الاتنين', 'التلات', 'الأربع', 'الخميس', 'الجمعة', 'السبت', 'الحد'];
  String _day(DateTime d) => '${_wd[d.weekday - 1]} ${d.day} ${_ar[d.month - 1]}';
  String _dm(String d) { final x = DateTime.tryParse(d); if (x == null) return d; final n = Engine.dd(d); return n == 1 ? 'بكرة' : n == 2 ? 'بعد بكرة' : _day(x); }

  Widget _sec(String t, Color c, String? badge, List<Widget> kids, {String? empty}) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE6EAF0)), boxShadow: [BoxShadow(color: kNavy.withOpacity(.05), blurRadius: 10, offset: const Offset(0, 4), spreadRadius: -4)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            decoration: BoxDecoration(color: c.withOpacity(.08), borderRadius: const BorderRadius.vertical(top: Radius.circular(18))),
            child: Row(children: [
              Expanded(child: Text(t, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color.lerp(c, kNavy, .35)))),
              if (badge != null) Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(99)), child: Text(badge, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12))),
            ]),
          ),
          if (kids.isEmpty) Padding(padding: const EdgeInsets.all(14), child: Text(empty ?? 'مفيش', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600)))
          else Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids)),
        ]),
      );

  Widget _row(String lead, String t, {String? amt, Color? ac, String? sub}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 62, child: Text(lead, style: const TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700))),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.4, color: kInk)),
            if (sub != null) Text(sub, style: const TextStyle(color: kMuted, fontSize: 11.5)),
          ])),
          if (amt != null) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: Text(amt, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: ac ?? kInk))),
        ]),
      );

  String _amt(DailyItem x) => x.amt == 0 ? '' : '${x.dir > 0 ? '+' : x.dir < 0 ? '−' : ''}${Daily.f(x.amt)}';
  Color _col(DailyItem x) => x.dir > 0 ? const Color(0xFF16A34A) : x.dir < 0 ? const Color(0xFFDC2626) : kMuted;
  String _ico(DailyItem x) => const {'rent': '💰', 'recv': '💵', 'inst': '🏢', 'debt': '💳', 'exp': '🧾', 'end': '📄', 'cend': '🏢', 'grace': '⏳'}[x.ty] ?? '•';

  @override
  Widget build(BuildContext context) {
    final day = DateTime.now().subtract(Duration(days: back));
    final dn = Daily.done(day);
    final isToday = back == 0;
    final tdy = isToday ? Daily.today0() : <DailyItem>[], sn = isToday ? Daily.soon() : <DailyItem>[], lt = isToday ? Daily.overdue() : <DailyItem>[];
    final inn = sn.where((x) => x.dir > 0).fold<num>(0, (s, x) => s + x.amt), out = sn.where((x) => x.dir < 0).fold<num>(0, (s, x) => s + x.amt);
    String who(String b) => b == 'hakim' ? ' • حكيم' : '';
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      backgroundColor: const Color(0xFFF1F4F9),
      appBar: AppBar(title: const Text('📋 تقرير اليوم')),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 30), children: [
        Container(
          padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF14213D), Color(0xFF1E3A5F), Color(0xFF0F766E)]), borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(onPressed: back >= 30 ? null : () => setState(() => back++), icon: const Icon(Icons.chevron_right, color: Colors.white), tooltip: 'اليوم اللي قبله'),
              Expanded(child: Column(children: [
                Text(isToday ? 'النهارده' : back == 1 ? 'امبارح' : 'من $back أيام', style: const TextStyle(color: Color(0xFF99F6E4), fontWeight: FontWeight.w800, fontSize: 12.5)),
                Text(_day(day), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19)),
              ])),
              IconButton(onPressed: back == 0 ? null : () => setState(() => back--), icon: Icon(Icons.chevron_left, color: back == 0 ? Colors.white24 : Colors.white), tooltip: 'اليوم اللي بعده'),
            ]),
            if (isToday) ...[
              const SizedBox(height: 10),
              Row(children: [
                for (final k in [['✅', '${dn.length}', 'اتعمل'], ['📅', '${sn.length}', 'الأسبوع الجاي'], ['🔴', '${lt.length}', 'متأخر']]) Expanded(child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3), padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(.15))),
                  child: Column(children: [Text('${k[0]} ${k[1]}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)), Text(k[2], style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5, fontWeight: FontWeight.w700))]),
                )),
              ]),
            ],
          ]),
        ),
        _sec('✅ اللي اتعمل ${isToday ? 'النهارده' : 'في اليوم ده'}', const Color(0xFF16A34A), dn.isEmpty ? null : '${dn.length}', [
          for (final x in dn) _row(x[0], x[1] + (x[2] != '1' ? ' (×${x[2]})' : ''), sub: who(x[3]).isEmpty ? null : 'حكيم'),
        ], empty: 'مفيش تعديلات اتسجلت'),
        if (isToday) ...[
          if (lt.isNotEmpty) _sec('🔴 متأخر', const Color(0xFFDC2626), Daily.f(lt.fold<num>(0, (s, x) => s + x.amt)), [
            for (final x in lt) _row('${-Engine.dd(x.d)} يوم', '${_ico(x)} ${x.label}', amt: _amt(x), ac: _col(x)),
          ]),
          _sec('📌 مستحق النهارده', const Color(0xFFD97706), tdy.isEmpty ? null : '${tdy.length}', [
            for (final x in tdy) _row('النهارده', '${_ico(x)} ${x.label}', amt: _amt(x).isEmpty ? null : _amt(x), ac: _col(x)),
          ], empty: 'مفيش حاجة مستحقة النهارده'),
          _sec('📅 الأسبوع الجاي', const Color(0xFF2563EB), sn.isEmpty ? null : '${sn.length}', [
            if (inn > 0 || out > 0) Padding(padding: const EdgeInsets.only(bottom: 4, top: 2), child: Row(children: [
              if (inn > 0) Expanded(child: Text('⬇️ داخل: ${Daily.f(inn)}', style: const TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w900))),
              if (out > 0) Expanded(child: Text('⬆️ خارج: ${Daily.f(out)}', style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w900))),
            ])),
            for (final x in sn) _row(_dm(x.d), '${_ico(x)} ${x.label}', amt: _amt(x).isEmpty ? null : _amt(x), ac: _col(x)),
          ], empty: 'مفيش حاجة خلال الأسبوع الجاي'),
          Text('التقرير بيجهز لوحده كل يوم الساعة ${Daily.hour > 12 ? Daily.hour - 12 : Daily.hour} بالليل ويجيلك إشعار.', textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 12)),
        ],
      ]),
    ));
  }
}
