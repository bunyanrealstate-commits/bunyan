import 'package:flutter/material.dart';
import '../core/build.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/js.dart';
import 'theme.dart';
import 'dups.dart';
import 'skins.dart';
import 'shell.dart';
import 'units.dart';
import 'dialogs.dart';
import '../core/actions.dart';
import 'lease_edit.dart';
import 'monitor.dart';
import 'dash.dart';
import 'explain.dart';
import 'notif.dart';
import 'forecast.dart';

/// 🔄 عقود قربت تخلص — هتجدد؟ (renewCard)
class _Renew extends StatelessWidget {
  final Engine e;
  const _Renew(this.e);
  @override
  Widget build(BuildContext context) {
    final R = e.renewList(Store.I.snz);
    if (R.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 14), child: BCard(c: const Color(0xFF0891B2), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(Tr.t('🔄 عقود قربت تخلص — هتجدد؟'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
      for (final x in R) Padding(padding: const EdgeInsets.only(top: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${str((x['L'] as Obj)['tenant']).isEmpty ? 'مستأجر' : str((x['L'] as Obj)['tenant'])} — ${Priv.un((x['u'] as Obj)['name'])}', style: const TextStyle(fontWeight: FontWeight.bold)),
        Text('${(x['n'] as int) > 0 ? 'بيخلص بعد ${x['n']} يوم' : (x['n'] == 0 ? 'بيخلص النهارده' : 'خلص من ${-(x['n'] as int)} يوم')} • ${iso(x['e'] as DateTime)}', style: const TextStyle(fontSize: 12, color: kMuted)),
        Builder(builder: (_) { final u = x['u'] as Obj; final ins = objs(u['inst']).where((i) => !truthy(i['p']) && truthy(i['d'])).toList()..sort((a, b) => str(a['d']).compareTo(str(b['d']))); if (ins.isEmpty) return const SizedBox.shrink(); final i0 = ins.first;
          return Text('⚠️ دفعة الشركة الجاية ${money(n0(i0['a']))} يوم ${str(i0['d'])} — الاستديو هيقف لحد ما ييجي زبون جديد', style: const TextStyle(color: Color(0xFFB45309), fontSize: 12.5, fontWeight: FontWeight.w700)); }),
        Wrap(spacing: 6, children: [
          FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaseEdit(x['u'] as Obj, null, renew: x['L'] as Obj))), child: Text(Tr.t('🔄 تجديد'))),
          OutlinedButton(onPressed: () async { final u = x['u'] as Obj, L = x['L'] as Obj; L['rn'] = 'offer'; u['offer'] = iso(x['e'] as DateTime); await Store.I.save(log: '📢 الاستديو ${str(u['name'])} معروض للإيجار من ${u['offer']}'); if (context.mounted) toast(context, Tr.t('اتعلم إن الاستديو معروض للإيجار')); }, child: Text(Tr.t('📢 أعرض الاستديو'))),
          TextButton(onPressed: () => Store.I.snooze('${(x['u'] as Obj)['id']}_${x['k']}'), child: Text(Tr.t('بعدين'))),
        ]),
      ])),
    ])));
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final e = Engine(Store.I.S, WS: Ws.I.resolve());
    final cash = e.cashNow(); final rp = e.rcvP(); final f = e.fpos();
    final mine = Store.I.S['pmode'] == 'me';
    final w = Ws.I.resolve(); final g = objs(Store.I.S['groups']).where((x) => x['id'] == w).firstOrNull;
    final an = e.annW();
    var lp = 0.0, lf = 0.0; for (final u in e.SU()) { final o = e.occ(u); lp += o['lossPast'] as double; lf += o['lossFut'] as double; }
    final moneyW = <Widget>[
      SecHead(Tr.t('💰 فلوسك'), sub: Tr.t('النهارده')),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _Stat(Tr.t('💵 الرصيد النقدي'), cash, c: kOk, onTap: () => eqCash(context, e))),
        const SizedBox(width: 10),
        Expanded(child: _Stat(mine ? Tr.t('📈 ربحي حتى اليوم') : Tr.t('📈 صافي مكسب المجموعة'), rp['profit']!, c: const Color(0xFF2563EB), sub: 'على الإيجار المقبوض (${(rp['mo']! * 10).round() / 10} شهر)${rp['fLeft']! > 0 ? ' · فرش لسه بيرجع ${money(rp['fLeft']!)}' : ''}', onTap: () => eqProfit(context, e))),
      ]),
      const SizedBox(height: 12),
      WithdrawCard(e),
      StudioStepsCard(e),
      NewStudioCard(e),
    ];
    final rest = <Widget>[
      // 🎨 تجربة الأشكال: زرار سريع في أول الداشبورد
      Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: () => skinPicker(context), icon: const Icon(Icons.palette_outlined, size: 18), label: Text('🎨 الشكل: ${Skin.all.firstWhere((x) => x[0] == Skin.id)[1]} — غيّره'))),
      NtBar(e),
      // ───── 💰 فلوسك ─────
      // ───── 🏠 الاستديوهات ─────
      SecHead(Tr.t('🏠 الاستديوهات'), sub: '${e.SU().length} ${Tr.t('استديو')}'),
      StatusTiles(e),
      if (Skin.classic) _Renew(e),
      _Upcoming(e),
      const SizedBox(height: 10),
      Fold(Tr.t('📊 الأداء والتوقعات'), sub: '${Tr.t('الإشغال')} ${((an['occ'] as double) * 100).round()}% • ${Tr.t('الربح المتوقع')} ${_mf(an['p'] as double)}', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: BStat(Tr.t('🏠 نسبة الإشغال'), 0, c: const Color(0xFF2563EB), text: '${((an['occ'] as double) * 100).round()}%', onTap: () => kpis(e)[1].open(context))),
        const SizedBox(width: 10),
        Expanded(child: _Stat(Tr.t('🧾 الإيجار المقبوض'), rp['rev']!, c: kTeal)),
      ]),
      if (lp + lf >= 1) Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [
        if (lp >= 1) Expanded(child: _Stat(Tr.t('📉 خسارة أيام فاضية فاتت'), -lp)),
        if (lp >= 1 && lf >= 1) const SizedBox(width: 10),
        if (lf >= 1) Expanded(child: _Stat(Tr.t('⏳ أيام فاضية جاية'), -lf, sub: Tr.t('لو ما اتأجرتش'))),
      ])),
      const SizedBox(height: 10),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _Stat(Tr.t('🎯 الربح المتوقع على مدة العقود'), an['p'] as double, c: kOk, sub: Tr.t('بعد كل التكاليف والمصاريف'), onTap: () => eqProj(context, e))),
        const SizedBox(width: 10),
        Expanded(child: _Stat(Tr.t('🤝 فلوس الشراكة'), g == null ? 0 : e.gpMine(g), c: const Color(0xFF2563EB), sub: g == null ? null : (Priv.on ? '••••' : str(g['name'])), onTap: () => Shell.go(4))),
      ]),
      const SizedBox(height: 10),
      _Stat(Tr.t('🏦 صافي حقوقك'), f['eq']!, c: const Color(0xFF7C3AED), onTap: () => eqSheet(context, Tr.t('وضعي المالي اليوم'), [kvTable(fpRows(e)), eqMu('صافي رصيدك بيتغير بنفس مقدار ربحك المحاسبي، زائد أي فلوس تضيفها أو تسحبها.')], icon: '🏦')),
      const SizedBox(height: 14),
      PerUnitCard(e),
      ])),
      Fold(Tr.t('⚡ شاشات سريعة'), child: Column(children: [
      tRow([
        TCard('📅', '${Tr.t('الدفعات القادمة')}', sub: Tr.t('كل دفعة شركة هتتغطى منين'), c: kTerra, onTap: () => coverageSheet(context, e)),
        TCard('🧭', Tr.t('خطة السحب'), sub: Tr.t('تسحب إمتى وقد إيه'), c: kOk, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForecastPage()))),
      ]),
      tRow([
        TCard('📊', Tr.t('التحليل المالي'), sub: Tr.t('الإيراد والمصاريف والربح'), c: const Color(0xFF2563EB), onTap: () => analysisSheet(context, e)),
        TCard('🕘', Tr.t('آخر التعديلات'), sub: Tr.t('مين عدّل إيه'), c: const Color(0xFF7C3AED), onTap: () => lastEditsSheet(context)),
      ]),
      ])),
      Fold(Tr.t('🏦 المركز المالي'), sub: '${Tr.t('صافي حقوقك')} ${_mf(f['eq']!)}', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const CapitalCard(),
      BCard(c: const Color(0xFF7C3AED), title: Tr.t('📊 المركز المالي'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(Tr.t('اللي ليك'), style: TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
        for (final k in [['cash', Tr.t('الكاش')], ['rcv', Tr.t('إيجارات مستحقة لسه متحصلتش')], ['accU', Tr.t('إيجار مكتسب لسه مجاش ميعاده')], ['preCo', Tr.t('إيجار شركات مدفوع مقدم')], ['preI', Tr.t('نت/راوتر مدفوع مقدم')], ['fur', Tr.t('قيمة الأثاث المتبقية')], ['depP', Tr.t('تأمينات دفعتها')], ['gpm', Tr.t('فلوس الشراكة')]])
          if ((f[k[0]] ?? 0).abs() >= 1) _row(k[1], f[k[0]]!),
        const Divider(),
        Text(Tr.t('اللي عليك'), style: TextStyle(color: kRed, fontWeight: FontWeight.bold)),
        for (final k in [['due', Tr.t('دفعات شركات مستحقة')], ['accCo', Tr.t('إيجار شركات مستهلك ولسه مدفعتوش')], ['unr', Tr.t('إيجار مقبوض مقدم')], ['furPay', Tr.t('أثاث لسه متدفعش')], ['depH', Tr.t('تأمينات مستأجرين معاك')], ['ptn', Tr.t('نصيب الشركاء')]])
          if ((f[k[0]] ?? 0).abs() >= 1) _row(k[1], f[k[0]]!),
        const Divider(),
        _row(Tr.t('صافي حقوقك'), f['eq']!, bold: true),
      ])),
      ])),
      const SizedBox(height: 10),
      const MonBanner(),
      const SizedBox(height: 10),
      Text(Store.I.syncMsg.isEmpty ? '' : 'المزامنة: ${Store.I.syncMsg}', style: const TextStyle(color: kMuted, fontSize: 12), textAlign: TextAlign.center),
      if (lst(Store.I.S['units']).isEmpty) Padding(padding: EdgeInsets.all(30), child: Text(Tr.t('لسه مفيش بيانات — اسحب لتحت علشان تتزامن'), textAlign: TextAlign.center)),
    ];
    // 🎨 أول الشاشة حسب الشكل المختار
    if (Skin.id == 'ps') {
      return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 14), child: SkinHero(e)),
        Container(padding: const EdgeInsets.fromLTRB(10, 14, 14, 0), decoration: const BoxDecoration(color: kBg, borderRadius: BorderRadius.vertical(top: Radius.circular(26))), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const DupBar(), StudioStepsCard(e), _Renew(e), UnitProfitCard(e), MyStudiosCard(e), MoreDetails(children: [...moneyW, ...rest.skip(1)]), rest.first])),
      ]);
    }
    if (!Skin.classic) {
      // الأشكال الجديدة: الصفحة قصيرة — الأرقام فوق في الكارت، والباقي في «كل التفاصيل»
      return ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 96), children: [
        const DupBar(),
        SkinHero(e),
        const SizedBox(height: 10),
        StudioStepsCard(e),
        _Renew(e),
        UnitProfitCard(e),
        MyStudiosCard(e),
        MoreDetails(children: [...moneyW, ...rest.skip(1)]),
        rest.first,
      ]);
    }
    return ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 96), children: [
      const DupBar(),
      const HeroScene(),
      const SizedBox(height: 12),
      rest.first,
      ...moneyW,
      UnitProfitCard(e),
      MyStudiosCard(e),
      ...rest.skip(1),

    ]);
  }

  Widget _row(String l, double v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [Expanded(child: Text(l, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.normal))), ptxt(moneyRaw(v), style: TextStyle(fontWeight: FontWeight.bold, color: bold ? sign(v) : kInk))]),
      );
}

class _Stat extends StatelessWidget {
  final String l; final double v; final String? sub; final Color? c; final VoidCallback? onTap;
  const _Stat(this.l, this.v, {this.sub, this.c, this.onTap});
  @override
  Widget build(BuildContext context) => BStat(l, v, sub: sub, c: v < 0 ? kRed : c, onTap: onTap);
}

/// المتأخر والقادم خلال 30 يوم — دوس على الإيجار تسجّله اتدفع
class _Upcoming extends StatelessWidget {
  final Engine e;
  const _Upcoming(this.e);
  @override
  Widget build(BuildContext context) {
    final all = e.items().where((x) => ['rent', 'inst', 'exp', 'end', 'cend', 'debt', 'recv'].contains(x['ty'])).toList()
      ..sort((a, b) => str(a['d']).compareTo(str(b['d'])));
    final late = all.where((x) => (x['ty'] == 'rent' || x['ty'] == 'inst' || x['ty'] == 'debt') && Engine.dd(x['d']) < 0).toList();
    final soon = all.where((x) { final d = Engine.dd(x['d']); return d >= 0 && d <= 30; }).toList();
    if (late.isEmpty && soon.isEmpty) return const SizedBox();
    Widget row(Map<String, dynamic> x) {
      final d = Engine.dd(x['d']);
      final ic = {'rent': '💰', 'inst': '🏢', 'exp': '🧾', 'end': '📄', 'cend': '🏁', 'debt': '⬆️', 'recv': '⬇️'}[x['ty']] ?? '•';
      final when = d < 0 ? 'متأخر ${-d} يوم' : d == 0 ? Tr.t('النهارده') : d == 1 ? Tr.t('بكره') : 'بعد $d يوم';
      return InkWell(
        onTap: () async {
          final u = x['u'] == null ? null : Act.unit(str(x['u']));
          if (u == null) return;
          if (x['ty'] == 'rent') {
            final k = x['k'] as int, i = x['i'] as int; final L = objs(u['leases'])[k];
            if (!await lockOk(context, [str(x['d'])]) || !context.mounted) return;
            if (await confirmDlg(context, 'تأكيد استلام ${money(Engine.la(L, i))} من ${str(L['tenant'])} — ${str(u['name'])} (دفعة ${i + 1})؟')) { await Act.rentPaid(u, k, i); if (context.mounted) toast(context, Tr.t('✅ اتسجل')); }
          } else { Navigator.of(context).push(MaterialPageRoute(builder: (_) => UnitDetail(u))); }
        },
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [
          Text(ic), const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Priv.txt(str(x['label'])), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
            Text('${str(x['d'])} • $when', style: TextStyle(color: d < 0 ? kRed : kMuted, fontSize: 12)),
          ])),
          if ((x['amt'] as num) != 0) ptxt(moneyRaw(x['amt'] as num), style: TextStyle(fontWeight: FontWeight.w900, color: x['ty'] == 'rent' || x['ty'] == 'recv' ? kGreen : kRed)),
        ])),
      );
    }
    return BCard(c: const Color(0xFFEA580C), title: '📅 ${Tr.t('الدفعات القادمة')}', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (late.isNotEmpty) ...[Text('⚠️ متأخر (${late.length})', style: const TextStyle(fontWeight: FontWeight.w900, color: kRed, fontSize: 16)), for (final x in late.take(20)) row(x), const Divider()],
      Text('${Tr.t('الـ30 يوم الجايين')} (${soon.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kMuted)),
      if (soon.isEmpty) Text(Tr.t('مفيش حاجة'), style: TextStyle(color: kMuted)),
      for (final x in soon.take(30)) row(x),
      Text(Tr.t('دوس على الإيجار علشان تسجّل إنه اتدفع'), style: TextStyle(color: kMuted, fontSize: 11)),
    ]));
  }
}


String _mf(num v) => money(v);

/// 🏠 مكسب كل استديو لوحده (بطريقة «الفرش يرجع الأول») + صافي مكسب المجموعة
class UnitProfitCard extends StatelessWidget {
  final Engine e;
  const UnitProfitCard(this.e, {super.key});
  @override
  Widget build(BuildContext context) {
    final xs = e.rcvPUnits(); if (xs.isEmpty) return const SizedBox.shrink();
    final rp = e.rcvP();
    xs.sort((a, b) => (b['p'] as double).compareTo(a['p'] as double));
    var unitsSum = 0.0; for (final x in xs) { unitsSum += x['p'] as double; }
    final gx = unitsSum - rp['profit']!;
    Widget chip(String t, Color c) => Container(margin: const EdgeInsetsDirectional.only(start: 6), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(99)), child: Text(t, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w800)));
    final rows = <Widget>[];
    for (final x in xs) {
      final u = x['u'] as Map; final p = x['p'] as double, left = x['left'] as double, cover = x['cover'] as double, R = x['R'] as double;
      final st = R == 0 ? chip(Tr.t('لسه مقبضش'), kMuted) : p < 0 ? chip(Tr.t('خسران'), kRed) : (left > 0 && cover >= 0) ? chip(Tr.t('بيرجّع الفرش'), const Color(0xFFD97706)) : chip(Tr.t('كسبان'), kGreen);
      final sub = '${Tr.t('قبضت')} ${money(R)} · ${Tr.t('الشركة')} ${money(x['comp'] as double)}${(x['ex'] as double) != 0 ? ' · ${Tr.t('مصاريف')} ${money(x['ex'] as double)}' : ''}${left > 0 ? ' · ${Tr.t('فرش فاضل')} ${money(left)}' : ((x['fu'] as double) > 0 ? ' · ${Tr.t('الفرش رجع ✓')}' : '')}';
      rows.add(InkWell(onTap: () => eqProfit(context, e), child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDEFF4)))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Flexible(child: Text(Priv.un(str(u['name'])), overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kInk))),
            st, const Spacer(),
            ptxt(money(p), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: p < 0 ? kRed : (p == 0 ? kMuted : kGreen))),
          ]),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 11.5, color: kMuted)),
        ]),
      )));
    }
    if (gx.abs() >= 1) rows.add(Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [Expanded(child: Text(Tr.t('مصاريف عامة (مش على استديو)'), style: const TextStyle(fontSize: 12.5, color: kMuted))), ptxt(money(-gx), style: const TextStyle(fontWeight: FontWeight.w800, color: kRed))])));
    rows.add(Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [
      Expanded(child: Text(Store.I.S['pmode'] == 'me' ? Tr.t('صافي مكسبي') : Tr.t('صافي مكسب المجموعة'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kInk))),
      ptxt(money(rp['profit']!), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: rp['profit']! < 0 ? kRed : kGreen)),
    ])));
    return Fold(Tr.t('🏠 مكسب كل استديو'), sub: '${Store.I.S['pmode'] == 'me' ? Tr.t('صافي مكسبي') : Tr.t('صافي مكسب المجموعة')} ${money(rp['profit']!)}', open: true, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows));
  }
}

/// 🏠 استديوهاتي أنا: عدد الاستديوهات اللي أسامة داخل فيها ونصيبه منها — بيظهر في «كل المجموعات» بس، ومش بيظهر في نسخة حكيم
class MyStudiosCard extends StatelessWidget {
  final Engine e;
  const MyStudiosCard(this.e, {super.key});
  @override
  Widget build(BuildContext context) {
    // بيظهر في «كل المجموعات» بس — مش جوه أي جروب
    if (kHakim || e.WS != 'all') return const SizedBox.shrink();
    final gs = objs(Store.I.S['groups']); final us = e.units; if (us.isEmpty) return const SizedBox.shrink();
    String f1(double v) { final r = (v * 10).round() / 10; return r == r.roundToDouble() ? r.toInt().toString() : r.toString(); }
    final rows = <Widget>[]; var tot = 0, mine = 0.0, holdMine = 0.0, holdN = 0;
    final keys = <String>[...gs.map((g) => str(g['id'])), ''];
    for (final gid in keys) {
      final n = us.where((u) => str(u['g']) == gid).length;
      final holds = objs(Store.I.S['adj']).where((a) => str(a['k']) == 'hold' && str(a['g']) == gid).length;
      if (n == 0 && holds == 0) continue;
      final sh = e.shR(gid.isEmpty ? null : gid);
      final g = gs.where((x) => str(x['id']) == gid).firstOrNull;
      tot += n; mine += n * sh; holdN += holds; holdMine += holds * sh;
      rows.add(Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDEFF4)))),
        child: Row(children: [
          Text(g == null ? Tr.t('لوحدي') : str(g['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kInk)),
          const SizedBox(width: 6),
          Text('$n ${Tr.t('استديو')} × ${(sh * 100).round()}%', style: const TextStyle(fontSize: 12, color: kMuted)),
          const Spacer(),
          Text('${f1(n * sh)} ${Tr.t('استديو')}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF4F46E5))),
        ]),
      ));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Fold(Tr.t('🏠 استديوهاتي أنا'), sub: '${Tr.t('داخل في')} $tot ${Tr.t('استديو')} — ${Tr.t('نصيبي')} ${f1(mine)}', open: true, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ...rows,
      Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [
        Expanded(child: Text('${Tr.t('داخل في')} $tot ${Tr.t('استديو')} — ${Tr.t('نصيبي')}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kInk))),
        Text('${f1(mine)} ${Tr.t('استديو')}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Color(0xFF4F46E5))),
      ])),
      if (holdN > 0) Padding(padding: const EdgeInsets.only(top: 4), child: Text('+ $holdN ${Tr.t('استديو محجوز')} — ${Tr.t('لما يتفتحوا يبقى نصيبك')} ${f1(mine + holdMine)}', style: const TextStyle(fontSize: 11.5, color: kMuted))),
      const Padding(padding: EdgeInsets.only(top: 4), child: Text('🔒 بيظهر عندك بس', style: TextStyle(fontSize: 11, color: kMuted))),
    ]));
  }
}

