import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/actions.dart';
import '../core/js.dart';
import 'theme.dart';
import 'shell.dart';
import 'dialogs.dart';

class ExpensesPage extends StatelessWidget {
  const ExpensesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = Ws.I.resolve();
    final e = Engine(Store.I.S, WS: ws);
    final l = e.SE()..sort((a, b) => str(b['d']).compareTo(str(a['d'])));
    final total = l.fold(0.0, (s, x) => s + n0(x['a']) * (truthy(x['n']) ? n(x['n']) : 1));
    return Stack(children: [
      ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 90), children: [
        Surf(pad: const EdgeInsets.fromLTRB(14, 14, 14, 14), child: Row(children: [
          const IcoBox(emoji: '🧾', c: kRed, size: 44), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Tr.t('إجمالي المصاريف'), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700, fontSize: 13)),
            ptxt(moneyRaw(total), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24, height: 1.2, color: total > 0 ? deep(kRed) : kInk)),
          ])),
          Text('${l.length} ${Tr.t('مصروف')}', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ])),
        const SizedBox(height: 10),
        if (l.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(20, 50, 20, 20), child: Column(children: [
          const IcoBox(emoji: '🧾', c: kAc, size: 64),
          const SizedBox(height: 14),
          Text(Tr.t('مفيش مصاريف'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kInk)),
          const SizedBox(height: 4),
          Text(Tr.t('سجّل أي مصروف (صيانة، كهرباء، عمولة…) من زرار «مصروف» تحت'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 13, height: 1.5)),
        ])),
        for (final x in l) Card(child: ListTile(
          leading: const IcoBox(emoji: '🧾', c: kRed, size: 36),
          title: Text(str(x['w']).isEmpty ? Tr.t('مصروف') : str(x['w'])),
          subtitle: Text('${str(x['d'])}${truthy(x['u']) ? '  •  ${Priv.un(e.U(x['u'])?['name'])}' : ''}${n0(x['n']) > 1 ? '  •  يتكرر ${str(x['n'])} شهور' : ''}'),
          trailing: ptxt(moneyRaw(n0(x['a'])), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
          onTap: () => edit(context, x),
          onLongPress: () async {
            if (!await lockOk(context, [str(x['d'])]) || !context.mounted) return;
            if (await confirmDlg(context, 'مسح مصروف «${str(x['w'])}»؟ (هيروح لسلة المحذوفات 30 يوم)', ok: Tr.t('مسح'))) await Act.delExp(x, ws);
          },
        )),
        if (l.isNotEmpty) Padding(padding: EdgeInsets.all(8), child: Text(Tr.t('دوس على المصروف تعدّله — ودوس مطوّل تمسحه'), textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 12))),
      ]),
      PositionedDirectional(end: 16, bottom: 16, child: FloatingActionButton.extended(heroTag: 'ne', onPressed: () => edit(context, null), icon: const Icon(Icons.add), label: Text(Tr.t('مصروف')))),
    ]);
  }

  static Future<void> edit(BuildContext c, Obj? x, {String unitId = ''}) async {
    final o = await formDlg(c, x == null ? (unitId.isNotEmpty ? Tr.t('مصروف على الاستديو') : Tr.t('مصروف')) : Tr.t('تعديل مصروف'), [
      FieldSpec('w', Tr.t('البيان (صيانة، كهرباء، عمولة...)'), v: x?['w'] ?? ''),
      FieldSpec('a', Tr.t('المبلغ'), type: 'n', v: x == null ? '' : str(x['a'])),
      FieldSpec('d', Tr.t('التاريخ'), type: 'd', v: x?['d'] ?? Act.td()),
      FieldSpec('n', Tr.t('عدد مرات التكرار شهرياً (1 = مرة واحدة)'), type: 'n', v: x == null ? '1' : str(x['n'] ?? 1)),
    ]);
    if (o == null) return;
    final a = double.tryParse(o['a'] ?? '') ?? 0; final nn = int.tryParse(o['n'] ?? '') ?? 1;
    if (x == null) { await Act.addExp(w: o['w'] ?? '', a: a, d: o['d'] ?? Act.td(), nn: nn < 1 ? 1 : nn, unitId: unitId, ws: Ws.I.resolve()); }
    else {
      if (!c.mounted || !await lockOk(c, [str(x['d']), o['d'] ?? ''])) return;
      await Act.editExp(x, w: o['w'] ?? '', a: a, d: o['d'] ?? Act.td(), nn: nn < 1 ? 1 : nn);
    }
  }
}
